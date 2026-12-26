# CSRF

別のサイトが、ログイン中のブラウザに、本人の知らないリクエストを送らせる攻撃です。正式には、クロスサイトリクエストフォージェリと呼びます。成立する条件、Cookieの設定で防げない場合、送り元の確かめ方、正しい操作が403になるときの調べ方を扱います。

## 本人の知らない操作

対策がないと、ログイン中の利用者が別のページを開いただけで、メールアドレスの変更、退会、購入などが行われます。

![ログイン中のブラウザで別サイトを開くと、フォームが自動で送信され、Cookieが付いてメールアドレスが変わることを順に示した図](scene:csrf-flow)

攻撃者は、Cookieの値も、アプリの応答も見ていません。それでも、操作は終わります。

### 成立する条件

![「Cookieだけで本人とみなす」「別サイトから送れる形で動く」「送り元を確かめない」の3つがそろうと成立し、それぞれを崩す方法があることを示した図](scene:csrf-conditions)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 攻撃者のアカウントで[ログインさせられ](https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html#possible-csrf-vulnerabilities-in-login-forms)、入力した住所やカードの番号が、攻撃者のアカウントに残る | ログイン画面には確認が要らないと考え、対策を外している | ログインのフォームにも、同じ確認を付ける |

## CORSでは防げない

[CORS](topic:cors)は、別のオリジン（URLのパスより前の部分）の応答を、JavaScriptに読ませるかどうかの仕組みです。リクエストが届くことは、必ずしも止めません。

![フォーム形式のPOSTは許可を確かめずに届いて変更が終わり、JSONのPOSTは先にOPTIONSで確かめて止まることを順に示した図](scene:csrf-cors)

許可を確かめずに送れるのは、フォームで送れる形式の[単純リクエスト](https://developer.mozilla.org/ja/docs/Web/HTTP/Guides/CORS#%E5%8D%98%E7%B4%94%E3%83%AA%E3%82%AF%E3%82%A8%E3%82%B9%E3%83%88)です。

### JSONのAPI

JSONのAPIでも、本文の型を示す `Content-Type` を見ないと、許可を確かめない形式のまま処理されます。

![JSONを受け取るAPIに、フォーム、text/plain、JSONの形式で別サイトから送ったとき、型を見ないアプリだけがtext/plainを処理することを表で示した図](scene:csrf-content-type)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | JSONのAPIなのに、攻撃される | `Content-Type` を見ずに、本文をJSONとして読んでいる | [`application/json` 以外を断る](https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html#disallowing-simple-content-types) |
> | 型を確かめているのに、攻撃される | 届いた `Origin`（送り元）をそのまま `Access-Control-Allow-Origin`（読み取りを許す相手）に返し、Cookieも許可している | 許可するオリジンを、一覧で決める |

## SameSiteで防げない場合

`SameSite` は、別サイトからの送信を制限する[Cookie](topic:cookie)の設定です。`Lax` なら、別サイトからのPOSTには付きません。それでも、次の3つの場合は、攻撃が成立します。

![GETで更新する処理、同じサイトのサブドメインからのPOST、SameSiteを書いていないCookieの3つで、Cookieが付いて攻撃が成立することを示した図](scene:csrf-same-site-gaps)

Webの安全対策を扱う団体OWASPも、`SameSite` は[ほかの対策に重ねるもの](https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html#limitations-of-samesite)としています。

> | 避ける | すること |
> | --- | --- |
> | 退会や削除を、GETのリンクで行う | POSTなどに変える |
> | `SameSite` を書かず、ブラウザの初期設定に任せる | `Lax` か `Strict` を、必ず書く |
> | 同じ会社のサブドメインからの操作は、安全だと考える | トークンかヘッダーで、送り元のオリジンを確かめる |
> | ほかのサイトに埋め込む画面のために、ログイン用Cookieの `SameSite` を `None` にする | 埋め込む画面だけが使う、別のCookieを発行する |

## トークンで確かめる

画面を読めた人だけが知る値を、更新のリクエストに入れさせます。

![フォームに入れたCSRFトークンが一致すれば受け付け、値を知らない別サイトからの送信は403で断ることを示した図](scene:csrf-token)

自分で作らず、フレームワークの機能を使います。JavaScriptから送る画面では、値をページから取り出して、ヘッダーに入れます。

| 値の比べ方 | 向く場面 |
| --- | --- |
| セッションに保存した値と比べる | サーバーにセッションがある |
| Cookieに入れた値と比べる | セッションがない。サブドメインにCookieを書き換えられても通らないよう、[ログインごとの値と結び付けて署名（書き換えを見つける値）を付ける](https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html#signed-double-submit-cookie-recommended) |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | トークンがあるのに、攻撃される | [XSS](topic:xss)（ページにスクリプトを入れる攻撃）で入り込んだスクリプトは、画面のトークンを読める | XSSを直す。トークンでは防げない |

## ヘッダーで確かめる

トークンの代わりに、ブラウザが付けるヘッダーで送り元を確かめる方法もあります。画面を変えずに、サーバー側の共通処理でまとめて入れられます。

![アプリの画面、サブドメイン、別サイト、古いブラウザからの更新で、Sec-Fetch-Siteの値と、受け付けるか断るかを示した図](scene:csrf-fetch-site)

PythonのFlaskで、更新の前に確かめる例です。どちらのヘッダーもないリクエストは断るため、Webhook（外部からの通知）のようにブラウザ以外が呼ぶURLは、別に扱います。

```python
APP_ORIGIN = "https://shop.example.com"

@app.before_request
def reject_cross_site():
    if request.method in ("GET", "HEAD", "OPTIONS"):
        return
    site = request.headers.get("Sec-Fetch-Site")
    if site == "same-origin":
        return
    origin = request.headers.get("Origin")
    if site is None and origin == APP_ORIGIN:
        return
    abort(403)
```

`Sec-Fetch-Site` は、[2023年3月に、主なブラウザがすべて対応しました](https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html#fetch-metadata-headers)。Goは1.25から、同じ考え方の確認を[標準ライブラリ](https://pkg.go.dev/net/http#CrossOriginProtection)に備えています。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 検証環境だけ、`Sec-Fetch-Site` が届かない | HTTPSと `localhost` の宛先にだけ付く | 検証環境もHTTPSにする |
> | `Origin: null` を許可したら、攻撃が通った | 別サイトからも、`null` にして送れる | `null` は断る |

## 確認が要らないAPI

CSRFは、ブラウザが自動で付ける値を使う攻撃です。自動で付かない値だけで本人を確かめるAPIには、送り元の確認が要りません。

![Cookieは別サイトのフォームにも自動で付き、Authorizationヘッダーのトークンは付かず、自分のJavaScriptだけが付けられることを、3つのリクエストで比べた図](scene:csrf-authorization)

| 本人を確かめる方法 | 自動で付くか | 送り元の確認 |
| --- | --- | --- |
| Cookie、Basic認証（名前とパスワードを送る方式） | 付く | 要る |
| `Authorization: Bearer` の[トークン](topic:auth) | 付かない | 要らない |
| Webhookの署名（送り主を確かめる値） | 付かない | 要らない |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | スマートフォンのアプリ向けに送り元の確認を外したAPIが、攻撃される | 同じAPIが、Cookieでもログインを確かめている | Cookieで届いたときは、送り元を確認する |

## 正しい操作が403になるとき

確認を入れると、本人の操作まで断ることがあります。画面を開いた後に、トークンが変わる例です。

![別のタブでログインし直すと有効なトークンが変わり、古いフォームからの送信が403になり、画面を開き直すと受け付けられることを、時間の帯で示した図](scene:csrf-stale-token)

> 権限がない403と区別するため、まずログで理由を見ます。RubyのRailsの初期設定では、トークンの不一致に[422](https://guides.rubyonrails.org/configuring.html#config-action-dispatch-rescue-responses)を返します。
>
> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | ログインした後に、戻るボタンで開いた画面から送ると失敗する | [ログインでトークンが変わる](https://docs.djangoproject.com/en/5.2/ref/csrf/#why-might-a-user-encounter-a-csrf-validation-failure-after-logging-in) | 開き直すことを案内する |
> | 特定の人だけ、何度送っても失敗する | Cookieが保存されず、毎回新しいセッションになる | リクエストに、Cookieが付いているかを見る |
> | [プロキシ](topic:proxy)（中継するサーバー）を置いた後、全員が失敗する | アプリが受け取るホスト名やスキーム（`https` など）が、`Origin` と違う | 公開しているオリジンを設定に書く。PythonのDjangoでは[`CSRF_TRUSTED_ORIGINS`](https://docs.djangoproject.com/en/5.2/ref/settings/#csrf-trusted-origins) |
> | 画面を、配信用のサーバー（[CDN](topic:cdn)）に置いた後、失敗する | ほかの人のトークンが入った画面を、配っている | トークンの入る画面は、共有のキャッシュに保存しない |

## 見つけて、直ったことを確かめる

探すのは、GETで更新する処理と、確認を外した処理の2つです。

![URLの一覧から、GETで更新する処理と、確認を外した処理を見つけ、署名を確かめるWebhookは外してよいことを示した図](scene:csrf-review)

確認を外した箇所は、検索で探せます（Django、Rails、JavaのSpring Securityの例）。

```bash
git grep -nE 'csrf_exempt|skip_forgery|verify_authenticity|csrf.*disable'
```

テストでは、ログインした状態で、別サイトからのリクエストを再現します。断られたことに加え、値が変わっていないことも確かめます。

```python
def test_rejects_cross_site():
    client = app.test_client()
    login(client)
    res = client.post("/email", data={"email": "new@example.com"},
                      headers={"Sec-Fetch-Site": "cross-site"})
    assert res.status_code == 403
    assert current_email() == "sakura@example.com"
```

> 攻撃されたおそれがあるときは、次の順に進めます。
>
> 1. 更新の処理に確認を入れ、同じ攻撃を止めます。
> 2. アクセスログで、更新のリクエストのうち、`Referer`（送り元のページ）が別サイトか空のものを探します。攻撃者は、[空にして送ることもできます](https://www.ipa.go.jp/security/vuln/websecurity/csrf.html)。
> 3. 見つかった利用者に、メールアドレスや送金先が本人の設定かを確かめ、違えば戻します。変えられたアドレスからは、パスワードを再設定されるおそれがあります。
>
> 本人が気付けるように、重要な変更をしたときは、[登録済みのメールアドレスに通知](https://www.ipa.go.jp/security/vuln/websecurity/csrf.html)します。メールアドレスの変更なら、変更前の宛先に送ります。
