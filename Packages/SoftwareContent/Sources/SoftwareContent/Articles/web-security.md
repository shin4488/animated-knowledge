# Webアプリの攻撃と対策

代表的な攻撃がどの順序で成立し、コードと設定のどこで防げるかを扱います。SQLインジェクション、XSS、CSRF、SSRFの4つを順に見て、最後に、自分のコードを点検する方法をまとめます。

## 攻撃が成立する場所

対策がないと、利用者の情報が盗まれたり、本人の知らない操作が行われたりします。この記事で扱う4つの攻撃は、アプリが次のどちらかを信用したときに成立します。

- 入力：外から届いた値を、SQL、HTML、接続先のURLにそのまま使う
- 送り主：ログイン中のブラウザから届いた操作は、本人が行ったものだとみなす

![入力がSQL、HTML、接続先に渡る箇所と、別サイトがブラウザに送信させる箇所で攻撃が成立し、それぞれをアプリの出入り口で防ぐことを示した図](scene:ws-overview)

| 攻撃 | 信用してしまうもの | 主な防ぎ方 |
| --- | --- | --- |
| SQLインジェクション | SQLに入れた値 | プレースホルダー |
| XSS | HTMLに入れた値 | 出力するときのエスケープ |
| CSRF | ブラウザが自動で付けるCookie | `SameSite` とCSRFトークン |
| SSRF | 接続先のURL | 許可した接続先、IPアドレスの確認 |

> | 避ける | すること |
> | --- | --- |
> | 入力の画面のJavaScriptだけで、値を検査する | リクエストは画面を通さずに送れるため、サーバーで検査する |
> | `<` や `'` を入力から取り除いて、防いだことにする | 正しい入力まで変わり、漏れも残る。渡す先ごとの方法で防ぐ |

## SQLインジェクション

SQLの文字列に入力を連結すると、入力の一部がSQLとして実行されます。

![入力した引用符で値が終わり、続きがSQLの条件になって他人の注文も返ること、プレースホルダーでは値のまま扱われることを比べた図](scene:ws-sql-injection)

値は、SQLの文字列と分けて渡します。記号は、`?`、`%s`、`$1` など、ライブラリによって違います。

```python
db.execute(
    "SELECT id, item FROM orders"
    " WHERE user_id = ? AND item = ?",
    (user_id, item),
)
```

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | O'Reillyのような名前の検索で、SQLのエラーが出る | 入力を連結している。攻撃も成立する | エラーを隠さず、プレースホルダーに直す |
> | プレースホルダーにした並び順の列が、効かない | 渡せるのは値だけで、[列名やASC・DESCは渡せない](https://cheatsheetseries.owasp.org/cheatsheets/SQL_Injection_Prevention_Cheat_Sheet.html) | 許可した列名の一覧から、コードで選ぶ |
> | ORMを使っているのに、攻撃される | SQLを直接書く機能に、入力を連結した | その機能でも、値は引数で渡す |
> | 1か所の漏れで、全部の表を読まれる | アプリが、管理者の権限で接続している | アプリ用のユーザーに、必要な表と操作だけを許可する |

## XSS

HTMLに入力を混ぜると、入力がスクリプトとして、ほかの利用者のブラウザで動きます。

![攻撃者が投稿した文字列が保存され、閲覧者のブラウザでスクリプトとして動き、閲覧者のCookieで操作を送ることを順に示した図](scene:ws-xss-flow)

ログイン用のCookieに `HttpOnly` を付けると、値を読まれることは防げます。それでも、動いたスクリプトから操作を送ると、Cookieは自動で付きます。

保存しない値でも起きます。検索の言葉をURLから取り出し、そのまま画面に出すと、攻撃者が作ったリンクを開いた人のブラウザで動きます。

### 出力するときに、文字として扱う

HTMLで意味を持つ記号を、文字を表す書き方に変えて出力します。この変換を、エスケープと呼びます。

![入力したタグをそのまま返すと要素になってonerrorが動き、エスケープすると文字として表示されることを比べた図](scene:ws-xss-escape)

多くのテンプレートやフレームワークは、エスケープを自動で行います。問題は、それを外した箇所と、エスケープでは防げない箇所で起きます。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 自動のエスケープがあるのに、動く | [`innerHTML`、`dangerouslySetInnerHTML`](https://cheatsheetseries.owasp.org/cheatsheets/Cross_Site_Scripting_Prevention_Cheat_Sheet.html)、`v-html` で、外している | 文字は `textContent` で入れる。HTMLを許すなら、[DOMPurify](https://github.com/cure53/DOMPurify)で危険な要素を除く |
> | リンクを押すと、動く | `href` に、`javascript:` で始まるURLが入った | `http:` と `https:` で始まるものだけを許可する |
> | 投稿したSVGやHTMLのファイルを開くと、動く | 利用者のファイルを、アプリと同じドメインで配信している | 別のドメインから配信する |

### 漏れに備える

エスケープの漏れが1か所でもあると、XSSは成立します。[CSP（Content Security Policy）](https://developer.mozilla.org/en-US/docs/Web/HTTP/Guides/CSP)は、許可していないスクリプトをブラウザに止めさせる、2つ目の対策です。

![CSPがないとすべてのスクリプトが動き、CSPがあると、正しいnonceの付いたスクリプトだけが動くことを比べた図](scene:ws-csp)

> 次のヘッダーを返します。`r4nd` は、レスポンスごとに作るランダムな値に置き換えます。
>
> ```text
> Content-Security-Policy: script-src 'nonce-r4nd'; object-src 'none'; base-uri 'none'
> ```
>
> 1. `Content-Security-Policy-Report-Only` という名前で返します。止めずに、違反だけがブラウザのコンソールに出ます。
> 2. 違反したスクリプトのうち、自分のアプリのものに `nonce` を付けます。HTMLに書いた `onclick` は、JavaScriptの `addEventListener` に移します。
> 3. 違反がなくなったら、`Content-Security-Policy` に変えます。

## CSRF

ブラウザは、送り先のCookieを自動で付けます。これを使い、本人の知らないうちに操作を送らせる攻撃です。

![ログイン中のブラウザで別サイトを開くと、フォームが自動で送信され、Cookieが付いてメールアドレスが変わることを順に示した図](scene:ws-csrf-flow)

[CORS](topic:http)では防げません。CORSが止めるのは応答を読むことで、フォームからの送信は、そのまま届きます。

### Cookieを付けさせない

`SameSite` は、別のサイトから送るリクエストに、Cookieを付けるかどうかを決める属性です。

![SameSiteがNone、Lax、Strictのとき、別サイトのPOST、別サイトのリンク、サブドメインのPOSTにCookieが付くかを表で示した図](scene:ws-same-site)

図は、Chrome 159で確かめた結果です。`SameSite` を書かないと、[Laxとして扱うブラウザと、そうでないブラウザ](https://developer.mozilla.org/ja/docs/Web/HTTP/Reference/Headers/Set-Cookie#samesitesamesite-value)があるため、必ず書きます。

### 送り元を確かめる

`SameSite` だけに頼らず、アプリ側でも[送り元を確かめます](https://cheatsheetseries.owasp.org/cheatsheets/Cross-Site_Request_Forgery_Prevention_Cheat_Sheet.html)。

![フォームに入れたCSRFトークンが一致すれば受け付け、値を知らない別サイトからの送信は403で断ることを示した図](scene:ws-csrf-token)

CSRFトークンの代わりに、ブラウザが付ける[`Sec-Fetch-Site`](https://developer.mozilla.org/ja/docs/Web/HTTP/Reference/Headers/Sec-Fetch-Site) を見る方法もあります。更新のリクエストは、値が `same-origin` のときだけ受け付けます。ヘッダーを送らないブラウザのために、`Origin` の確認も用意します。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | リンクを開いただけで、退会や削除が行われる | GETで更新している | 更新は、POSTなどにする。DjangoのCSRF対策も、[GETは確かめない](https://docs.djangoproject.com/en/5.2/ref/csrf/) |
> | 正しい操作が、403になる | トークンを画面に入れ忘れたか、ログインし直して古くなった | フレームワークの機能でフォームに入れ、画面を開き直させる |
> | スマートフォンのアプリから呼ぶAPIが、403になる | Cookieを使わないAPIにも、確認をかけている | [トークンをヘッダーで送るAPI](topic:auth)だけを、確認から外す。ブラウザが自動で付けないため、CSRFは起きない |

## SSRF

入力されたURLにアプリが接続する機能は、外から内部のネットワークへ接続する経路になります。画像の取り込み、リンク先の要約、Webhookなどが当たります。

![外からは接続できない内部の管理画面に、URLを受け取ったアプリが代わりに接続し、応答が利用者に渡ることを示した図](scene:ws-ssrf-flow)

クラウドでは、`169.254.169.254` も狙われます。AWSのサーバーでは、割り当てた権限の[一時的な認証情報](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/instance-metadata-security-credentials.html)を返すアドレスです。

### 接続する前に確かめる

入力されたURLの文字列だけでなく、実際に接続するIPアドレスと、移動先まで確かめます。

![許可した名前との比較、IPアドレスの確認、確かめたIPへの接続、移動先の確認を順に行うことを示した図](scene:ws-ssrf-check)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `127.0.0.1` を断っているのに、接続される | `http://2130706433/` のように、同じIPを別の形で書ける | 文字列ではなく、変換した後のIPアドレスで確かめる |
> | 最初のURLは確かめたのに、内部へ接続する | HTTPクライアントが、302の移動先へ自動で進む | [自動の移動を無効にする](https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html) |
> | 確認に漏れがあり、クラウドの認証情報を取られる | 接続先を、コードだけで防いでいる | 外向きの通信をネットワークでも制限する。AWSでは[IMDSv2](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/configuring-instance-metadata-service.html)だけを許可する |

## コードを点検する

CSRFを除く3つは、同じ見方で探せます。外から届いた値が、どこへ渡るかを追います。

![フォームの入力がSQL、HTML、接続先に渡る箇所を見つけ、それぞれに合う方法で直したコードを並べた図](scene:ws-review)

ほかの渡し先でも、考え方は変わりません。

| 渡し先 | 起きること | 防ぎ方 |
| --- | --- | --- |
| ファイルのパス | `../` で、別のファイルを読まれる | 入力をパスに使わず、IDからパスを決める |
| OSのコマンド | 別のコマンドを実行される | シェルを通さず、引数を配列で渡す |
| 移動先のURL | 偽のサイトへ誘導される | 自分のサイトの中のパスだけを許可する |

> 見落としやすい箇所は、検索で探します。1つ目はエスケープを外す書き方、2つ目は `execute` に渡すSQLへの連結です。CSRFは、GETで更新する処理と、確認を外したAPIを、URLの一覧から探します。
>
> ```bash
> git grep -nE 'innerHTML|InnerHTML|v-html|\| *safe'
> git grep -nE "execute\((f[\"']|.*[\"'] *\+)"
> ```
>
> | 避ける | すること |
> | --- | --- |
> | 直した箇所を、画面だけで確かめる | `'` や `<b>` を入力し、そのままの文字で表示・検索されることを、自動テストに残す |
> | 本番や他社のサイトで、攻撃を試す | 手元か、許可された検証環境で試す |
