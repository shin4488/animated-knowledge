# HTTP

ブラウザやアプリがサーバーとデータをやり取りするためのプロトコル。リクエストを送る前の準備から、メソッド、ステータスコード、Cookie、CORS、キャッシュ、バージョンごとの違い、障害の調べ方までを扱う。

## 通信が始まるまで

HTTPは、クライアントがリクエストを送り、サーバーがレスポンスを返すプロトコルである。クライアントはブラウザやスマートフォンのアプリなど、リクエストを送る側を指す。`https://` で始まるURLを開くと、リクエストを送る前に、[DNS](topic:dns)の名前解決、[TCP](topic:tcp)接続、[TLS](topic:tls)ハンドシェイクの3つの準備が行われる。

![ブラウザがDNSリゾルバーからIPアドレスを受け取り、WebサーバーとTCP接続、TLSハンドシェイクを行い、最後にHTTPリクエストを送ってレスポンスを受け取る図](scene:connection)

図の `time_connect` などの名前は、curlで計測できる項目である。値はすべて開始からの累計で、図の数値は例である。

TCPとTLSの準備にかかる時間は、サーバーまでの往復時間に比例する。サーバーの処理が速くても、離れた地域のサーバーに毎回新しく接続すると応答は遅くなる。

![新しい接続では準備を含めて250ミリ秒、接続を再利用すると130ミリ秒で終わることを、帯の長さで比べた図](scene:connection-reuse)

HTTP/1.1以降は、[接続を閉じずに次のリクエストでも使う](https://www.rfc-editor.org/rfc/rfc9112.html#section-9.3)のが標準の動作である。

> 応答が遅いときは、どの段階に時間がかかっているかを先に調べる。
>
> ```bash
> curl -s -o /dev/null -w '
> namelookup    %{time_namelookup}
> connect       %{time_connect}
> appconnect    %{time_appconnect}
> starttransfer %{time_starttransfer}
> total         %{time_total}
> ' https://example.com/
> ```
>
> | 差が大きい区間 | 疑う場所 |
> | --- | --- |
> | 0 → namelookup | DNSの設定、リゾルバーの応答 |
> | namelookup → connect | サーバーまでの距離、回線 |
> | connect → appconnect | サーバーまでの距離、TLSの設定 |
> | appconnect → starttransfer | アプリやデータベースの処理 |
> | starttransfer → total | レスポンスの大きさ、圧縮の有無 |
>
> サーバーから外部のAPIを呼ぶときも、HTTPクライアントをリクエストごとに作らず、使い回して接続を再利用する。Pythonのrequestsなら、[`Session`](https://requests.readthedocs.io/en/latest/user/advanced/#session-objects) を使う。

## メッセージの構造

リクエストとレスポンスは、どちらも開始行、ヘッダー、空行、ボディの順に並ぶ。

![注文を作成するPOSTリクエストと、201のレスポンスを、開始行、ヘッダー、空行、ボディに分けて示した図](scene:message)

図は[HTTP/1.1の形式](https://www.rfc-editor.org/rfc/rfc9112.html#section-2.1)である。HTTP/2とHTTP/3では同じ情報をバイナリ形式で送るが、メソッド、ステータスコード、ヘッダーの意味は変わらない。

> APIを設計するときは、値の種類で置く場所を決める。
>
> | 場所 | 入れる値 | 例 |
> | --- | --- | --- |
> | パス | 対象を特定するID | `/orders/1001` |
> | クエリ文字列 | 検索条件、ページ番号 | `?status=paid&page=2` |
> | ヘッダー | 認証情報、データの形式 | `Authorization` |
> | ボディ | 作成・更新するデータ | JSON |
>
> [URLはサーバーやプロキシのログに残る](https://www.rfc-editor.org/rfc/rfc9110.html#section-17.9)ため、パスワードやトークンをクエリ文字列に入れない。
>
> 実際に送受信した内容は `curl -v` で確認できる。`>` で始まる行がリクエスト、`<` で始まる行がレスポンスである。JSONを送ったのに400や415が返るときは、リクエストの `Content-Type` が `application/json` になっているかを見る。

## メソッドと再送

メソッドは、対象に対して何をするかを表す。同じリクエストを何度送っても、サーバーに与える効果が1回送ったときと同じになる性質を、[冪等（べきとう）](https://www.rfc-editor.org/rfc/rfc9110.html#section-9.2.2)と呼ぶ。

| メソッド | 用途 | 冪等 |
| --- | --- | --- |
| GET | 取得する | はい |
| POST | 作成する、処理を依頼する | いいえ |
| PUT | 全体を置き換える | はい |
| PATCH | 一部を更新する | 保証されない |
| DELETE | 削除する | はい |

タイムアウトしたとき、クライアントからは、処理が行われたかどうかが分からない。冪等でないPOSTをそのまま再送すると、処理が重複することがある。

![レスポンスが失われたPOSTを再送すると注文が2件になり、Idempotency-Keyを付けると1件のままになることを示した図](scene:retry)

> - GETで更新や削除をしない。検索エンジンのクローラーやブラウザの先読みが、[利用者の操作なしにGETを送る](https://www.rfc-editor.org/rfc/rfc9110.html#section-9.2.1)ことがある。
> - 注文や決済のAPIでは、図のようにキーで重複を防ぐ。[Stripe](https://docs.stripe.com/api/idempotent_requests)もこの方法を使う。サーバー側でキーの列に一意制約を付けると、同時に届いても二重に登録されない。
> - 外部のAPIを呼ぶときは、必ずタイムアウトを設定する。Pythonのrequestsは、[指定しないと応答を待ち続ける](https://requests.readthedocs.io/en/latest/user/quickstart/#timeouts)。
> - 再試行は回数に上限を付け、1秒、2秒、4秒のように間隔を延ばす。多数のクライアントが同時に再送しないよう、間隔にはランダムな時間を加える。[`Retry-After`](https://developer.mozilla.org/ja/docs/Web/HTTP/Reference/Headers/Retry-After) ヘッダーが返ったら、その時間だけ待つ。

## ステータスコード

ステータスコードは処理の結果を表す。先頭の数字が2なら成功、3なら移動やキャッシュの利用、4ならリクエスト側の問題、5ならサーバー側の問題である。

| コード | 意味 | 返る場面の例 |
| --- | --- | --- |
| 200 | 成功 | 一覧や詳細を取得した |
| 201 | 作成した | 注文を登録した |
| 301・302 | 別のURLへの移動 | 301は恒久的、302は一時的な移動 |
| 304 | 変更がない | 保存済みのキャッシュを使える |
| 400 | 形式の誤り | 必須の項目がない、JSONが壊れている |
| 401 | 認証が必要 | ログインしていない、トークンの期限切れ |
| 403 | 権限がない | 一般の利用者が管理者用のAPIを呼んだ |
| 404 | 対象がない | 削除済みの注文を開いた |
| 429 | 回数の上限を超えた | 短い時間にAPIを呼びすぎた |

本番環境では、アプリの手前に[リバースプロキシ](topic:reverse-proxy)や[ロードバランサー](topic:load-balancer)を置き、リクエストを中継させることが多い。この記事では、どちらも[プロキシ](topic:proxy)と呼ぶ。5xxは、アプリとプロキシのどちらが返したかで調べる場所が変わる。

![ブラウザ、プロキシ、アプリの間で、200、404、500、502、504がそれぞれどこで決まるかを順に示した図](scene:status-codes)

> | コード | 返した場所 | 最初に見るもの |
> | --- | --- | --- |
> | 500 | アプリ | アプリのエラーログ |
> | 502 | プロキシ | アプリのプロセスが動いているか、接続先のポートが合っているか |
> | 503 | どちらもある | 過負荷、メンテナンス、正常な転送先の有無 |
> | 504 | プロキシ | 時間のかかるSQLや外部API、プロキシのタイムアウト設定 |
>
> 表は一般的な構成での目安である。アプリのログに同じ時刻のリクエストがなければ、アプリに届く前に失敗している。
>
> nginxがアプリの応答を待つ時間は [`proxy_read_timeout`](https://nginx.org/en/docs/http/ngx_http_proxy_module.html#proxy_read_timeout) で決まり、初期値は60秒である。504が出たら、値を延ばす前に、処理を短くするか、非同期の処理に分けられないかを検討する。
>
> 301はブラウザに保存されることがあり、転送先を直しても古い転送先へ移動し続ける場合がある。恒久的な移動だと確定するまでは302を使う。

## ステートレスとCookie

HTTPは[ステートレス](https://www.rfc-editor.org/rfc/rfc9110.html#section-3.3)なプロトコルで、サーバーは各リクエストを単独で解釈する。前のリクエストでログインに成功していても、次のリクエストが同じ利用者からのものだとは分からない。そのため、利用者を識別する情報をリクエストごとに送る。Webサイトでは主にCookieを使い、APIでは `Authorization` ヘッダーにトークンを入れることが多い。

![ログイン後にSet-CookieでセッションIDを受け取り、次のリクエストでCookieとして送ると利用者を特定でき、Cookieがないと401になることを示した図](scene:cookie)

セッションの本体はサーバー側にあり、Cookieに入れるのはIDだけである。サーバーを複数台にするときは、セッションの保存場所が問題になる。

![セッションをサーバーAのメモリに置くとサーバーBで401になり、共有ストアに置くとどちらでも200になることを示した図](scene:session-store)

> ログイン用のCookieには、次の属性を付ける。
>
> ```text
> Set-Cookie: session_id=k3v9; Path=/; HttpOnly; Secure; SameSite=Lax
> ```
>
> | 属性 | 効果 |
> | --- | --- |
> | `HttpOnly` | JavaScriptから読めなくする |
> | `Secure` | HTTPSのときだけ送る |
> | `SameSite=Lax` | 別サイトから送信されたPOSTなどには付けない |
>
> ログインできないときは、開発者ツールのNetworkタブで、レスポンスに `Set-Cookie` があるか、次のリクエストに `Cookie` が付いているかを順に見る。
>
> 「ときどきログアウトされる」ときは、サーバーの台数を増やした時期や再起動の時刻と、セッションの保存場所を確認する。

## 別オリジンへのリクエスト（CORS）

[オリジン](https://developer.mozilla.org/ja/docs/Glossary/Origin)は、スキーム、ホスト、ポートの組である。`https://app.example.com` と `https://api.example.com` はホストが違うため、別のオリジンになる。ブラウザは、ページのJavaScriptが別オリジンのレスポンスを読むことを、サーバーの許可がない限り禁止する。サーバーがヘッダーで許可を伝える仕組みを[CORS](https://developer.mozilla.org/ja/docs/Web/HTTP/Guides/CORS)と呼ぶ。

![JSONのPOSTではブラウザが先にOPTIONSで許可を確認し、許可がなければPOSTを送らず、GETではサーバーが処理してもJavaScriptがレスポンスを読めないことを示した図](scene:cors)

> CORSを検査するのはブラウザである。curlでは成功するのにブラウザだけで失敗するときは、CORSを疑う。許可のヘッダーは、APIのサーバー側で設定する。
>
> ```bash
> curl -si -X OPTIONS https://api.example.com/orders \
>   -H 'Origin: https://app.example.com' \
>   -H 'Access-Control-Request-Method: POST' \
>   -H 'Access-Control-Request-Headers: content-type' \
>   | grep -iE '^(HTTP|access-control-)'
> ```
>
> - Cookieを送るリクエストでは、`Access-Control-Allow-Origin` に `*` を使えない。オリジンを具体的に指定し、`Access-Control-Allow-Credentials: true` も返す。
> - プロキシが返した502や504に許可のヘッダーがないと、ブラウザにはCORSのエラーとして表示される。CORSの設定を直す前に、Networkタブでステータスコードを見る。

## キャッシュ

キャッシュは、一度受け取ったレスポンスを保存して再利用する仕組みである。サーバーは `Cache-Control` ヘッダーで、保存してよいか、何秒間そのまま使ってよいかを指定する。`ETag` は、レスポンスの内容の版を識別する値である。

![CSSファイルを取得して保存し、30秒後は通信せずに使い、90秒後はETagで確認して304を受け取り、更新後は200で新しい内容を受け取る図](scene:cache)

期限内のキャッシュは、サーバー側のファイルを更新しても使われ続ける。そこで、CSSやJavaScriptのファイル名には、内容から計算したハッシュを入れる。

![app.jsの内容だけを変えると古いキャッシュが使われ、ファイル名にハッシュを入れてHTMLを毎回確認すると新しいファイルが取得されることを示した図](scene:cache-deploy)

> | 対象 | Cache-Controlの例 | 意味 |
> | --- | --- | --- |
> | 名前にハッシュを含むファイル | `max-age=31536000` | 1年間そのまま使う |
> | HTML | `no-cache` | 保存するが、使う前に毎回確認する |
> | 利用者ごとに違う内容 | `private` | ブラウザだけが保存する |
> | 残してはいけない内容 | `no-store` | どこにも保存しない |
>
> [CDN](topic:cdn)を使うと、ブラウザとCDNの両方にキャッシュがある。利用者ごとに違うレスポンスに [`private`](https://www.rfc-editor.org/rfc/rfc9111.html#section-5.2.2.7) か `no-store` を付けないと、CDNが保存し、別の利用者に表示する事故につながる。
>
> 「デプロイしたのに画面が変わらない」ときは、HTMLのヘッダーを確認する。`Age` があれば、CDNなど途中のキャッシュから返されている。
>
> ```bash
> curl -s -o /dev/null -D - https://example.com/ | grep -iE '^(cache-control|etag|age):'
> ```

## HTTP/1.1・HTTP/2・HTTP/3

バージョンの主な違いは、1つの接続で複数のファイルをどう運ぶかにある。HTTP/2では、レスポンスを[フレーム](https://www.rfc-editor.org/rfc/rfc9113.html#section-4)という単位に分け、1つの接続に混ぜて送る。

![CSS、JS、画像の3つを1つの接続で取得するとき、HTTP/1.1は順番に受信し、HTTP/2はフレームが混ざって届き早く終わることを比べた図](scene:multiplexing)

実際のブラウザは、HTTP/1.1では同じサーバーに複数の接続を開いて並行に取得する。それでも接続の数には上限があり、接続ごとにTCPとTLSの準備が必要になる。

HTTP/2にも、TCPに由来する制約が残る。TCPは届いたデータの順序を接続全体で守るため、パケットが1つ失われると、[同じ接続の後続のデータも待たされる](https://www.rfc-editor.org/rfc/rfc9114.html#section-1.1)。この現象をヘッドオブラインブロッキングと呼ぶ。

![JSのパケットが1つ失われたとき、HTTP/2ではCSSと画像も再送を待ち、HTTP/3ではJSだけが待つことを比べた図](scene:packet-loss)

HTTP/3は、TCPの代わりにUDPの上で動く[QUIC](topic:quic)を使う。QUICは[接続の準備とTLSの鍵の交換を同時に行う](https://www.rfc-editor.org/rfc/rfc9000.html#section-7)ため、最初のリクエストまでの往復も減る。

> どのバージョンで応答したかは、次のコマンドで確認できる。`2` と表示されればHTTP/2である。
>
> ```bash
> curl -s -o /dev/null -w '%{http_version}\n' https://example.com/
> ```
>
> - HTTP/2とHTTP/3は、プロキシやCDNの設定で有効にすることが多い。アプリのコードを変えずに済むか、先に確認する。
> - HTTP/3はUDPの443番ポートを使う。ファイアウォールで許可していないと、HTTP/2やHTTP/1.1で通信することになる。

## 障害を調べる順序

「画面が開かない」と連絡を受けたら、`curl -v` を実行し、通信がどこまで進んだかを見る。エラーの種類で、止まった場所が分かる。

![curlの通信が、名前解決、TCP接続、TLS、アプリの処理のどこで止まるかと、そのときに出るエラーを順に示した図](scene:troubleshooting)

| 症状 | 次に確認すること |
| --- | --- |
| `Could not resolve host` | ホスト名の誤り、DNSのレコード（`dig example.com +short`） |
| `Connection refused` | サーバーのプロセス、待ち受けているポート |
| 接続のタイムアウト | ファイアウォール、接続先のIPアドレス |
| `certificate has expired` | 証明書の期限、自動更新の処理 |
| 5xx | 「ステータスコード」の表 |
| 遅い | 「通信が始まるまで」の計測 |
| 特定の利用者だけで起きる | Cookie、セッションの保存場所、ブラウザのキャッシュ |
| ブラウザだけで起きる | CORS、ブラウザのキャッシュ |

名前解決、接続、TLSで失敗した場合、リクエストはアプリに届いていないため、アプリのログには何も残らない。
