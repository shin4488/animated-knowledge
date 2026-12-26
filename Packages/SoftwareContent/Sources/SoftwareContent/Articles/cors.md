# CORS

ブラウザは、別のオリジン（URLのパスより前の部分）の応答をJavaScriptに読ませません。CORSは、サーバーがその読み取りを許可する仕組みです。何が止まるのか、許可の伝え方、安全な設定、エラーの文から原因を探す方法までを扱います。

## なぜブラウザが止めるのか

ページのスクリプトは、利用者の端末で動きます。利用者のログインを示すCookieを使った通信も、社内のネットワークへの接続もできます。

![悪意のあるページのスクリプトがショップの注文を取得し、読めれば攻撃者に送られること、ブラウザが応答を渡さなければ防げることを順に示した図](scene:cors-why)

この制限を、[同一オリジンポリシー](https://developer.mozilla.org/en-US/docs/Web/Security/Defenses/Same-origin_policy)と呼びます。図は、ショップの[Cookie](topic:cookie)が、別のサイトからも送られる設定（`SameSite=None`）の場合です。

制限は、別のホストに置いた自分のAPIにもかかります。許可したページにだけ応答を読ませる仕組みが、CORS（Cross-Origin Resource Sharing）です。

## 何が止まり、何が止まらないか

オリジンは、スキーム（`https` など）、ホスト（サーバー名）、ポートの組です。

![app.example.comのページと比べて、パスだけの違いは同じオリジン、スキーム、ホスト、ポートの違いは別のオリジンになることを示した図](scene:cors-origin)

### 止まるのは、応答を読むこと

![別のオリジンの画像やスクリプト、iframeは使えて、フォームとfetchは届くが、中身は許可がないと読めないことを表で示した図](scene:cors-embeds)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 画面ではエラーなのに、注文が登録されている | リクエストは届き、処理も終わっていた | エラーを見てすぐに再送せず、サーバーのログで確かめる |
> | 表示できる画像を、canvas（描画用の要素）で加工すると `SecurityError` になる | 画素を読むにも、許可が要る | 画像のサーバーが許可のヘッダーを返し、`<img>` に、許可を求める `crossorigin` を付ける |

## 許可の伝え方

![リクエストのOriginと、レスポンスのAccess-Control-Allow-Originを比べ、読めるヘッダーの名前も返すことを示した図](scene:cors-headers)

初めから読めるヘッダーは、[`Content-Type` や `Cache-Control` など7つ](https://developer.mozilla.org/en-US/docs/Glossary/CORS-safelisted_response_header)です。許可する値は、応答の中身で選びます。

| `Access-Control-Allow-Origin` | 向く応答 |
| --- | --- |
| 付けない | ほかのサイトに読ませないもの |
| `*` | だれに読まれてもよい、公開のデータやフォント |
| 特定のオリジン | 利用者ごとに違うもの |

書けるオリジンは[1つだけ](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Access-Control-Allow-Origin)です。複数を許可するときは、一覧と比べ、一致したものを返します。`Vary: Origin` は、応答をオリジンごとに分けて保存させる指定です。

```js
const allowed = new Set([
  "https://app.example.com",
]);

function cors(req, res) {
  res.setHeader("Vary", "Origin");
  const origin = req.headers.origin;
  if (allowed.has(origin)) {
    res.setHeader("Access-Control-Allow-Origin", origin);
  }
}
```

## 先に確認するリクエスト

内容によっては、ブラウザが先に `OPTIONS` というリクエストで許可を確かめてから、本体を送ります。この確認を、プリフライトと呼びます。

![GETとフォーム形式のPOSTはそのまま送り、JSONのPOST、Authorizationの付いたGET、PUTとDELETEは先にOPTIONSを送ることを表で示した図](scene:cors-preflight)

フォーム形式は、`Content-Type` が `application/x-www-form-urlencoded`、`multipart/form-data`、`text/plain` の[どれか](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CORS#simple_requests)です。サーバーは、`OPTIONS` に、許可するメソッドとヘッダーの名前を返します。

```text
HTTP/1.1 204 No Content
Vary: Origin
Access-Control-Allow-Origin: https://app.example.com
Access-Control-Allow-Methods: PUT, DELETE
Access-Control-Allow-Headers: Content-Type, Authorization
Access-Control-Max-Age: 600
```

### 確認の回数を減らす

![応答に100ミリ秒かかるAPIへ3回送ると、毎回確認すれば約600ミリ秒、結果を保存すれば約400ミリ秒かかることを帯の長さで比べた図](scene:cors-max-age)

保存する時間は、指定しないと[5秒](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Access-Control-Max-Age)です。長く指定しても、Chromeは2時間、Firefoxは24時間までです。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `OPTIONS` が401になり、本体が送られない | 確認には、[Cookieも `Authorization` も付かない](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CORS#preflight_requests_and_credentials) | CORSの処理を、認証より前に置く |
> | 結果を保存しても、`OPTIONS` が減らない | URLごとに保存するため、`/orders/1` と `/orders/2` は別になる | 一覧でまとめて取得するか、同じオリジンに置く |

## Cookieを送るとき

![何も指定しないとCookieが付かず401になり、includeを指定しても許可が*では読めず、オリジンとAllow-Credentialsがそろうと読めることを示した図](scene:cors-credentials)

図の `Allow-` は、`Access-Control-Allow-` の略です。ヘッダーがそろっていても、Cookie自体が送られないことがあります。

| ページとAPI | Cookieに要る属性 |
| --- | --- |
| `app.example.com` と `api.example.com` | `SameSite=Lax`（別サイトからは原則付けない）でも付く |
| `app.example.com` と `api.example.net` | `SameSite=None; Secure`（HTTPS限定）。[別のサイトのCookieを拒否するブラウザ](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CORS#third-party_cookies)では付かない |

## 広く許可しすぎない

`*` とCookieは併用できません。この制限を避けようとして、危険な条件を書くことがあります。

![届いたOriginをそのまま返す条件と、末尾だけを比べる条件では別のサイトも許可され、全体の一致なら自分のアプリだけを許可することを比べた図](scene:cors-origin-match)

> | 避ける | すること |
> | --- | --- |
> | 直接開いたファイルのオリジン（`null`）を、試すために許可する（悪意のあるページも、[オリジンを `null` にできる](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Access-Control-Allow-Origin#null)） | `null` は許可せず、開発用のサーバーから開く |
> | すべてのサブドメインを許可する（1つに[XSS](topic:xss)でスクリプトを入れられると、APIも読まれる） | 使うオリジンだけを、一覧に書く |
> | 開発用の `localhost` を、本番でも許可する | 環境ごとに、一覧を分ける |

## 応答がキャッシュされるとき

オリジンごとに許可の値を変えると、CDN（応答を保存する中継サーバー）などが、別のページ用の応答を返すことがあります。

![CDNが「appを許可」の応答を保存してwwwのページに返すとエラーになり、Vary: Originを付けると分けて保存することを示した図](scene:cors-vary)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `<img>` で表示した画像を、後から `fetch` すると失敗する | ブラウザが、許可のない応答を保存していた | 許可しないときも、[`Vary: Origin`](https://fetch.spec.whatwg.org/#cors-protocol-and-http-caches) を付ける |
> | [CDN](topic:cdn)を通すと、許可のヘッダーが消える | `Origin` が、元のサーバーに届いていない | CDNの設定で転送する（例：AWSの[CloudFront](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/header-caching.html#header-caching-web-cors)） |

## APIを守る仕組みではない

CORSは、ブラウザの制限をゆるめる仕組みです。許可しなくても、プリフライトの要らないリクエストは、そのまま届きます。

![別のサイトのfetch、フォーム、curlのどれからもAPIに届いて処理されるため、APIの側で確かめる必要があることを順に示した図](scene:cors-not-defense)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 許可したページ以外からも、APIを呼ばれる | `Origin` は、ブラウザの外では自由に書ける | [認証と認可](topic:auth)で、利用者を確かめる |
> | 別のサイトから、更新の操作を送られる | フォーム形式のPOSTは、確認なしで届く | この攻撃（[CSRF](topic:csrf)）の対策をする |

## 同じオリジンに置く

画面とAPIを同じオリジンで配れば、CORSの設定は要りません。

![別のポートのAPIは読めず、開発用のサーバーや本番のプロキシに中継させると、同じオリジンだけで完結することを示した図](scene:cors-same-origin)

開発用のサーバーの中継は、開発ツールのViteなら [`server.proxy`](https://vite.dev/config/server-options#server-proxy) で設定します。本番のWebサーバーがnginxなら、次のように書きます。

```nginx
location /api/ {
  proxy_pass http://api:8080/;
}
```

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 開発中は動き、本番だけで失敗する | 開発用の中継は、本番にはない | 本番の[プロキシ](topic:proxy)にも中継を書くか、APIで許可する |
> | `mode: "no-cors"` でエラーは消えたが、中身が空になる | [応答を読まないと宣言する設定](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CORS/Errors#use_no-cors_mode_for_opaque_responses)で、許可を得る設定ではない | 指定を消し、APIの側で許可する |

## エラーの文から原因を探す

Chromeでは、JavaScriptに届くのは `Failed to fetch` だけです。理由は、開発者ツールのコンソールに出ます。先に「ネットワーク」タブで、どこまで進んだかを見ます。`OPTIONS` がなければ、図の3から始めます。

![OPTIONSのステータス、OPTIONSの許可、本体のステータス、本体の許可の順に確かめ、止まった場所で調べるものが変わることを示した図](scene:cors-troubleshooting)

次は、Chrome 159のコンソールに出た文です。

| エラーに含まれる文 | 原因 |
| --- | --- |
| `No 'Access-Control-Allow-Origin' header is present` | 許可していない。または、エラー時の応答に許可のヘッダーがない |
| `is not equal to the supplied origin` | 値が違う。末尾の `/` があるだけでも、一致しない |
| `contains multiple values` | アプリとプロキシの両方が付けている |
| `must not be the wildcard '*'` | Cookieを送るのに、`*` を返している |
| `is not allowed by Access-Control-Allow-Headers` | 送るヘッダーの名前を、許可していない |
| `It does not have HTTP ok status` | `OPTIONS` が、401や404になった |
| `Redirect is not allowed for a preflight request` | `OPTIONS` が、別のURLへ移動させられた |
| `Permission was denied for this request` | 公開のサイトから `localhost` を呼んだ。Chrome 142から、[利用者の許可](https://developer.chrome.com/blog/local-network-access)が要る |

> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | 成功は読めるのに、失敗だけがCORSのエラーになる | nginxの `add_header` は、[400番台と500番台には付かない](https://nginx.org/en/docs/http/ngx_http_headers_module.html#add_header) | 末尾に `always` を付ける |
> | しばらく放置すると、`redirected from` を含むエラーになる | ログインが切れ、APIがログイン画面へ移動させた | APIは、移動させずに401を返す |
