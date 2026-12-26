# XSS

ほかの利用者のブラウザで、攻撃者が用意したスクリプトを動かす攻撃です。正式な名前は、クロスサイトスクリプティングです。入り込む経路、値を置く場所ごとの対策、動くスクリプトを制限する設定の入れ方、見つけ方と確かめ方までを扱います。

## 何が起きるのか

利用者が入力した文字列を、そのままHTMLに混ぜると、入力の一部がスクリプトとして動きます。

![攻撃者が投稿したタグがそのまま保存され、閲覧者のブラウザでonerrorのスクリプトとして動き、Cookieの付いたリクエストと画面の内容を送ることを順に示した図](scene:xss-flow)

スクリプトは、[アプリのコードと同じこと](https://developer.mozilla.org/en-US/docs/Web/Security/Attacks/XSS)ができます。ログイン用の[Cookie](topic:cookie)に、値を読ませない `HttpOnly` を付けて防げるのは、その一部だけです。

| スクリプトがすること | `HttpOnly` があると |
| --- | --- |
| Cookieの値を読む | できない |
| Cookieの付いたリクエストを送る | できる |
| 画面の内容や `localStorage`（ブラウザの保存場所）を読む | できる |
| 偽の入力欄を表示する | できる |

> | 避ける | すること |
> | --- | --- |
> | [CSRFトークン](topic:csrf)（アプリの画面だけが送れる値）があるので、リクエストは送れないと考える | 同じページのスクリプトは、トークンも読める。動かさないことで防ぐ |

## 入り込む3つの経路

値がどこを通って画面に届くかで、[3つに分けて呼びます](https://owasp.org/www-community/Types_of_Cross-Site_Scripting)。

![保存型は保存した値、反射型はURLの値がサーバーの返すHTMLに混ざり、DOM型はサーバーに届かない値がinnerHTMLで混ざることと、どの型もHTMLに入れるところで防ぐことを順に示した図](scene:xss-kinds)

保存した値を、JavaScriptが `innerHTML` に入れて動くこともあり、分類は重なります。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | サーバーのログに、攻撃の値がない | URLの `#` から後ろは、[サーバーに送られない](https://developer.mozilla.org/en-US/docs/Web/URI/Reference/Fragment) | ブラウザのコードで、`location`（開いているURL）の使い道を調べる |
> | 入力画面で検査したのに、スクリプトが動く | CSVの取り込みや、外部のAPIからも値が入る | 入力の検査に頼らず、画面に入れるところで防ぐ |

## 出力するときに、文字として扱う

HTMLで意味を持つ記号を、文字を表す書き方に変えて出力します。この変換が、エスケープです。

![入力したタグをそのまま返すとタグとして読まれてonerrorが動き、記号を変えて返すと文字のまま画面に出ることを比べた図](scene:xss-escape)

多くのテンプレートやフレームワークは、エスケープを自動で行います。次の書き方では、外れます。

| 使うもの | エスケープが外れる書き方 |
| --- | --- |
| React | [`dangerouslySetInnerHTML`](https://react.dev/reference/react-dom/components/common#dangerously-setting-the-inner-html) |
| Vue | [`v-html`](https://vuejs.org/guide/best-practices/security.html#html-injection) |
| Django | [`safe`](https://docs.djangoproject.com/en/5.2/ref/templates/builtins/#safe) |
| Rails | [`html_safe`](https://guides.rubyonrails.org/active_support_core_extensions.html#safe-strings)、`raw` |
| JavaScript | [`innerHTML`](https://developer.mozilla.org/en-US/docs/Web/API/Element/innerHTML)。文字は `textContent` で入れる |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `<script>` で試して動かなかったのに、攻撃される | `innerHTML` で入れた `<script>` は[動かない](https://developer.mozilla.org/en-US/docs/Web/API/Element/innerHTML#security_considerations)が、`onerror` などは動く | 動くかではなく、タグが文字のまま表示されるかで確かめる |
> | 画面に `A &amp; B` と出る | 保存するときと出力するときに、2回変換した | 入力のまま保存し、出力するときに1回だけ変換する |

## 値を置く場所で、対策が変わる

エスケープが効くかどうかは、[値を置く場所](https://cheatsheetseries.owasp.org/cheatsheets/Cross_Site_Scripting_Prevention_Cheat_Sheet.html#output-encoding)で決まります。

![タグの間と引用符のある属性はエスケープで防げ、引用符のない属性、リンクのURL、scriptの中は防げない理由と、加える対策を表で示した図](scene:xss-places)

### 属性は、引用符で囲む

テンプレートでは、`value={{ name }}` ではなく、`value="{{ name }}"` と書きます。

![引用符のない属性では空白の後ろがonfocus属性になって動き、引用符で囲むと、入力に引用符があっても全体が値になることを比べた図](scene:xss-attribute)

### リンクは、URLのスキームを確かめる

スキームは、URLの先頭の `https:` などです。XSSは、プロフィールの欄など、利用者がリンク先を決められる箇所でも起きます。

![javascriptで始まるURLはエスケープしても変わらず、押すと動くことと、先頭のスキームを確かめてhttpとhttpsだけをリンクにすることを比べた図](scene:xss-url)

```js
const site = "https://app.example.com";

function safeUrl(value) {
  try {
    const url = new URL(value, site);
    const ok = ["http:", "https:"].includes(url.protocol);
    return ok ? url.href : null;
  } catch {
    return null;
  }
}
```

React 19は、[`javascript:` のURLを止めます](https://react.dev/blog/2024/04/25/react-19-upgrade-guide#other-breaking-changes)。Vueは止めないため、[サーバーで、保存する前に確かめる](https://vuejs.org/guide/best-practices/security.html#url-injection)よう案内しています。

### スクリプトには、JSONで渡す

サーバーで読んだデータを、`<script>` の中に書いて、画面のコードに渡すことがあります。

![名前に含まれるscriptの終了タグでスクリプトが終わり、後ろのタグが動くことと、小なり記号を変えて入れると文字列のまま読めることを比べた図](scene:xss-script)

```js
const json = JSON.stringify(user)
  .replace(/</g, "\\u003c");
```

ライブラリの[Reduxの文書](https://redux.js.org/usage/server-rendering#security-considerations)にある書き方です。Djangoなら、[`json_script`](https://docs.djangoproject.com/en/5.2/ref/templates/builtins/#json-script) が同じ変換をします。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `onclick="show('値')"` で、エスケープしたのにスクリプトが動く | ブラウザは、変換した記号を[元に戻してから、スクリプトとして読む](https://cheatsheetseries.owasp.org/cheatsheets/Cross_Site_Scripting_Prevention_Cheat_Sheet.html#output-encoding-for-html-attribute-contexts) | 値は `data-` で始まる属性に置き、`addEventListener` の中で読む |

## HTMLやファイルを受け取る

太字やリンクを使える投稿欄では、エスケープするとタグがそのまま見えます。代わりに、許可したものだけを残します（サニタイズ）。

![許可の一覧にある太字とリンクは残し、一覧にないjavascriptのURL、onerror、scriptを除くことと、除くものを一覧にすると書き漏らしたonfocusが動くことを示した図](scene:xss-sanitize)

自分で置換を書かず、[DOMPurify](https://github.com/cure53/DOMPurify)などのライブラリを使います。ブラウザの [`setHTML()`](https://developer.mozilla.org/en-US/docs/Web/API/Element/setHTML) でもできますが、対応していないブラウザがあります。

### ファイルは、別のドメインに置く

画像や添付ファイルに、スクリプトが含まれることがあります。

![SVGのURLを直接開くとスクリプトが動き、アプリと同じドメインなら注文の画面を読め、別のドメインなら読めないことを比べた図](scene:xss-upload)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 危険な要素を除いたのに、スクリプトが動く | 除いた後で、[文字列を書き換えた](https://github.com/cure53/DOMPurify#is-there-any-foot-gun-potential) | 画面に入れる直前に除き、その後は変えない |
> | 種類を示す `Content-Type` のないファイルが、HTMLとして動く | `Content-Type` がなく、ブラウザが中身から判断した | `Content-Type` を必ず返し、判断を止める `X-Content-Type-Options: nosniff` を付ける |
> | 別のドメインに移すと、だれでも開ける | アプリで行っていたログインの確認が、別のドメインにはない | アプリから返し、`Content-Disposition: attachment`（ダウンロードさせる）と `Content-Security-Policy: sandbox`（スクリプトを止める）を[付ける](https://web.dev/articles/securely-hosting-user-data) |

## 漏れに備えるCSP

エスケープの漏れが1か所でもあると、XSSは成立します。[CSP（Content Security Policy）](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CSP)は、許可していないスクリプトをブラウザに止めさせる、2つ目の対策です。

![CSPがないとすべてのスクリプトが動き、CSPがあるとnonceの値が同じスクリプトだけが動くことと、値が応答ごとに変わるため前の値では動かないことを示した図](scene:xss-csp)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | CSPがあるのに、`onerror` が動く | `'unsafe-inline'` で、HTMLに書いたスクリプトをすべて許可した | `nonce` で、1つずつ許可する |
> | CSPがあるのに、値がスクリプトになる | `nonce` を付けた `<script>` の中に、[値を直接書いている](https://web.dev/articles/strict-csp#limitations) | JSONで渡す |
> | `nonce` が、いつも同じ値になる | HTMLを配信用のサーバー（[CDN](topic:cdn)）に保存している | 保存するページでは、スクリプトの内容から計算した[ハッシュ](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CSP#hashes)で許可する |
> | 許可したスクリプトが読み込む、別のスクリプトが止まる | 許可は、引き継がれない | [`'strict-dynamic'`](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CSP#the_strict-dynamic_keyword) を足す |

### 既存のアプリに入れる

いきなり止めると、アプリ自身のスクリプトも止まります。先に、報告だけを集めます。

![報告だけのCSPで違反を集め、自分のonclickを直し、残ったonerrorを調べてから、止めるCSPに変えることを順に示した図](scene:xss-csp-rollout)

> 次のヘッダーを返します（値は1行で書きます）。`r4nd` は、レスポンスごとに作るランダムな値です。`object-src` はプラグイン、`base-uri` は相対URLの基準の変更を止めます。報告先は、`Reporting-Endpoints` で名前を付け、`report-to` で指定します。対応していない[古いブラウザ](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Content-Security-Policy/report-to#browser_compatibility)のために、`report-uri` も書きます。`report-sample` は、違反したコードの先頭も報告に入れます。
>
> ```text
> Reporting-Endpoints: csp="https://app.example.com/csp"
> Content-Security-Policy-Report-Only:
>   script-src 'nonce-r4nd' 'report-sample';
>   object-src 'none'; base-uri 'none';
>   report-uri /csp; report-to csp
> ```
>
> 1. 届いた報告の `effectiveDirective`（違反したルール）を見て、下の表のとおりに直します。報告はだれでも送れるため、[外から届く値](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Content-Security-Policy/report-uri#violation_report_syntax)として扱います。
> 2. 自分のコードによる違反報告がなくなった画面から、ヘッダー名を `Content-Security-Policy` に変えます。
> 3. さらに厳しくするときは、[2つのヘッダーを同時に返し](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CSP#testing_your_policy)、新しいほうを報告だけにします。

| 報告の内容 | すること |
| --- | --- |
| `script-src-attr` | `onclick` などを、`addEventListener` に移す |
| `script-src-elem` | 自分の `<script>` に、`nonce` を付ける |
| `chrome-extension:` などのURL | 利用者の[拡張機能](https://dropbox.tech/security/on-csp-reporting-and-filtering)なので、除いて数える |
| 見覚えのないもの | XSSの漏れを疑い、そのページを調べる |

## 見つけて、直したことを確かめる

入力の側から探すと、経路が多く、漏れが出ます。画面に入れる箇所から探します。

![innerHTMLを検索で見つけ、入れた値を逆にたどってURLの値に行き着き、textContentに直してタグが文字のまま表示されることをテストで確かめる図](scene:xss-trace)

> エスケープを外す書き方と、引用符のない属性を検索します。
>
> ```bash
> git grep -nEi 'innerhtml|v-html|\| *safe|html_safe|= *raw[ (]'
> git grep -nE '=(\{\{|<%=)' -- '*.html' '*.erb'
> ```
>
> ブラウザで動くコードは、CSPでも探せます。[`require-trusted-types-for 'script'`](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Content-Security-Policy/require-trusted-types-for) を `Content-Security-Policy-Report-Only` で返すと、`innerHTML` に文字列を入れた箇所が、報告に出ます。
>
> 直した箇所は、自動テストに残します。`postReview` と `getPage` は、自分のアプリに合わせて用意します。
>
> ```js
> test("タグを文字のまま返す", async () => {
>   await postReview("<b>x</b>");
>   const html = await getPage("/items/7");
>   assert(html.includes("&lt;b&gt;x&lt;/b&gt;"));
>   assert(!html.includes("<b>x</b>"));
> });
> ```

JavaScriptで画面を作っているなら、ブラウザを動かすテストで確かめます。入れる値は、場所ごとに変えます。

| 場所 | 入れる値 | 直っているとき |
| --- | --- | --- |
| 本文 | `<b>x</b>` | タグが、文字のまま出る |
| 属性 | `"x y` | 欄に `"x y` と出る |
| リンク | `javascript:` | リンクにならない |
| スクリプトの中 | `</script>` | 後ろの画面が崩れない |

### 攻撃されたおそれがあるとき

> 1. その機能を止めます。投稿とログは、[消さずに残します](https://www.ipa.go.jp/security/guide/sme/ug65p90000019cbk-att/sme_guideline_v4.0_app_incidenttebiki.pdf)。
> 2. ページを開いた人のログインを、サーバーで無効にします。スクリプトが、ログインを示す値（セッションIDなど）を読んだおそれがあるためです。
> 3. その人たちのアカウントで、メールアドレスの変更や送金など、本人の知らない操作がないかを調べます。
> 4. 個人データが漏れたおそれがあれば、[個人情報保護委員会への報告](https://www.ppc.go.jp/personalinfo/legal/leakAction/)が必要かを確かめます。
