# HTTP

ブラウザやアプリがサーバーとデータをやり取りする手順を決めたプロトコルです。通信の準備から、メソッド、ステータスコード、Cookie、別のホストやポートのAPIを使うための許可（CORS）、キャッシュ、バージョンごとの違い、障害の調べ方までを扱います。

## 通信が始まるまで

`https://` で始まるURLを開いてから、ページが返るまでの流れです。

![クライアントがDNSリゾルバーからIPアドレスを受け取り、サーバーとのTCP接続とTLSの準備を終えてから、HTTPリクエストを送ってレスポンスを受け取るまでを、開始からの時間とともに示し、1往復の時間はサーバーが遠いほど長いことを加えた図](scene:connection)

時間は例で、かっこ内は、リクエストを送るコマンドのcurlで計測できる項目です。3つの準備の仕組みは、[DNS](topic:dns)、[TCP](topic:tcp)、[TLS](topic:tls)の記事で扱います。

![新しい接続では準備の120ミリ秒を含めて250ミリ秒、閉じずに残した接続では130ミリ秒で終わることを、帯の長さで比べた図](scene:connection-reuse)

HTTP/1.1以降は、[接続を閉じずに次のリクエストでも使う](https://www.rfc-editor.org/rfc/rfc9112.html#section-9.3)のが標準の動作です。

> 応答が遅いときは、どの区間に時間がかかっているかを先に計ります。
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
> | 避ける | すること |
> | --- | --- |
> | 外部のAPIを呼ぶたびに、HTTPクライアントを作る | 1つを使い回し、接続を再利用する。PythonのHTTPライブラリrequestsなら [`Session`](https://requests.readthedocs.io/en/latest/user/advanced/#session-objects) を使う |

## メッセージの構造

![注文を作成するPOSTリクエストと、201のレスポンスを、1行目、ヘッダー、空行、ボディに分け、行ごとの意味を示した図](scene:message)

図は[HTTP/1.1の形式](https://www.rfc-editor.org/rfc/rfc9112.html#section-2.1)です。HTTP/2とHTTP/3は、同じ内容をバイナリ形式で送ります。

> APIを設計するときは、値の種類で置く場所を決めます。
>
> | 場所 | 入れる値 | 例 |
> | --- | --- | --- |
> | パス | 対象を特定するID | `/orders/1001` |
> | クエリ文字列 | 検索条件、ページ番号 | `?status=paid&page=2` |
> | ヘッダー | 認証情報、データの形式 | `Authorization` |
> | ボディ | 作成・更新するデータ | JSON |
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | URLに入れた認証用のトークンが漏れる | [URLはサーバーや中継サーバーのログに残る](https://www.rfc-editor.org/rfc/rfc9110.html#section-17.9) | パスワードやトークンは、ヘッダーかボディに入れる |
> | JSONを送ったのに、400や415のエラーが返る | `Content-Type` が違う | 通信の内容を表示する `curl -v` で、`>` で始まる行に `application/json` があるかを見る |

## メソッドと再送

同じリクエストを何度送っても、サーバーへの効果が1回送ったときと同じになる性質を、[冪等（べきとう）](https://www.rfc-editor.org/rfc/rfc9110.html#section-9.2.2)と呼びます。

| メソッド | 用途 | 冪等 |
| --- | --- | --- |
| GET | 取得する | はい |
| POST | 作成する、処理を依頼する | いいえ |
| PUT | 全体を置き換える | はい |
| PATCH | 一部を更新する | 保証されない |
| DELETE | 削除する | はい |

![レスポンスが失われたとき、冪等でないPOSTをそのまま再送すると注文が2件になり、Idempotency-Keyを付けると1件のままになることを示した図](scene:retry)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 注文や決済が、二重に登録される | 応答が届かず、POSTを再送した | 送る側が[UUID](topic:uuid)などで作ったキーを受け取り、キーの列に一意制約（重複を禁じる設定）を付ける。決済サービスの[Stripe](https://docs.stripe.com/api/idempotent_requests)も同じ方法 |
> | 操作していないのに、データが消える | [検索エンジンの巡回や、ブラウザの先読みがGETを送った](https://www.rfc-editor.org/rfc/rfc9110.html#section-9.2.1) | GETで更新や削除をしない |
> | 応答のないAPIを、待ち続ける | タイムアウトがない。Pythonのrequestsは[指定しないと待ち続ける](https://requests.readthedocs.io/en/latest/user/quickstart/#timeouts) | タイムアウトを必ず設定する |
> | 一斉の再試行で、相手がさらに遅くなる | 同じ間隔で、何度も再送した | 回数に上限を付け、1秒、2秒、4秒と延ばし、ランダムな時間を足す。[`Retry-After`](https://developer.mozilla.org/ja/docs/Web/HTTP/Reference/Headers/Retry-After) で時間が示されれば、それだけ待つ |

## ステータスコード

先頭の数字は、2が成功、3が移動やキャッシュの利用、4がリクエスト側の問題、5がサーバー側の問題を表します。

| コード | 意味 | 返る場面の例 |
| --- | --- | --- |
| 200 | 成功 | 一覧や詳細を取得した |
| 201 | 作成した | 注文を登録した |
| 301・302 | 別のURLへの移動 | 301は恒久的、302は一時的な移動 |
| 304 | 変更がない | 保存済みのキャッシュを使える |
| 400 | 形式の誤り | 必須の項目がない、JSONが壊れている |
| 401 | [認証](topic:auth)が必要 | ログインしていない、トークンの期限切れ |
| 403 | 権限がない | 一般の利用者が管理者用のAPIを呼んだ |
| 404 | 対象がない | 削除済みの注文を開いた |
| 429 | 回数の上限を超えた | 短い時間にAPIを呼びすぎた |

本番環境では、アプリの手前に、リクエストを中継する[プロキシ](topic:proxy)（ロードバランサーなど）を置くことが多いです。

![200、404、500はアプリが決めてプロキシが中継し、502と504はプロキシが決めるため、調べる場所が違うことを、コードごとに並べて比べた図](scene:status-codes)

> 一般的な構成では、コードごとに次の場所から調べます。
>
> | コード | 返した場所 | 最初に見るもの |
> | --- | --- | --- |
> | 500 | アプリ | アプリのエラーログ |
> | 502 | プロキシ | アプリのプロセスが動いているか、接続先のポートが合っているか |
> | 503 | どちらもある | 過負荷、メンテナンス、正常な転送先の有無 |
> | 504 | プロキシ | 時間のかかるSQLや外部API、プロキシのタイムアウト設定 |
>
> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | アプリのログに、同じ時刻のリクエストがない | アプリに届く前に失敗した | プロキシのログを見る |
> | 504が返る | プロキシに使うnginxは、アプリの応答を[60秒](https://nginx.org/en/docs/http/ngx_http_proxy_module.html#proxy_read_timeout)（初期値）で待つのをやめる | 時間を延ばす前に、処理を短くするか、後で実行する[非同期の処理](topic:message-queue)に分ける |
> | 転送先を直しても、古い転送先へ移動する | 301が、ブラウザに保存されている | 恒久的な移動だと確定するまで、302を使う |

## ステートレスとCookie

HTTPは[ステートレス](https://www.rfc-editor.org/rfc/rfc9110.html#section-3.3)で、サーバーは各リクエストを単独で解釈します。

![ログイン後にSet-CookieでセッションIDを受け取り、次のリクエストでCookieとして送ると利用者を特定でき、Cookieがないと、ログインの直後でも401になることを示した図](scene:cookie)

APIでは、[Cookie](topic:cookie)の代わりに、`Authorization` ヘッダーでトークンを送ることが多いです。

![ログインの記録をサーバーAのメモリに置くとサーバーBで401になり、共有ストアに置くとサーバーBでも利用者を特定できることを示した図](scene:session-store)

> ログイン用のCookieには、JavaScriptから読めなくする `HttpOnly`、HTTPSだけで送る `Secure`、別サイトからの送信を制限する `SameSite` を付けます。
>
> ```text
> Set-Cookie: session_id=k3v9; Path=/; HttpOnly; Secure; SameSite=Lax
> ```
>
> 詳しい働き、保存されない条件、ログインが切れるときの調べ方は、[Cookie](topic:cookie)の記事で扱っています。
>
> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | ときどきログアウトされる | セッションがサーバーごとのメモリにあり、台数の変更や再起動で失われる | 共有ストアに置く |

## 別オリジンへのリクエスト（CORS）

[オリジン](https://developer.mozilla.org/ja/docs/Glossary/Origin)は、スキーム（`https` の部分）、ホスト、ポートの組です。

![ホストが違うAPIへのJSONのPOSTでは、ブラウザが先にOPTIONSで許可を確認し、許可がなければPOSTを送らず、GETではAPIが処理を終えても、許可がないとJavaScriptが内容を読めないことを示した図](scene:cors)

サーバーがヘッダーで許可を伝える仕組みを、[CORS](https://developer.mozilla.org/ja/docs/Web/HTTP/Guides/CORS)と呼びます。先に確かめる条件、Cookieの設定、エラーごとの原因は、[CORS](topic:cors)の記事で扱っています。

> 許可ヘッダーが返るかは、次のコマンドで確かめます。
>
> ```bash
> curl -si -X OPTIONS https://api.example.com/orders \
>   -H 'Origin: https://app.example.com' \
>   -H 'Access-Control-Request-Method: POST' \
>   -H 'Access-Control-Request-Headers: content-type' \
>   | grep -iE '^(HTTP|access-control-)'
> ```

## キャッシュ

![CSSファイルを取得して保存し、30秒後は通信せずに使い、90秒後はETagで確認して304を受け取り、更新後は200で新しい内容を受け取る図](scene:cache)

期限を長くしたまま、更新をすぐに反映するには、ファイル名を変えます。

![app.jsの内容だけを変えると古いキャッシュが使われ、ファイル名にハッシュを入れてHTMLを毎回確認すると新しいファイルが取得されることを示した図](scene:cache-deploy)

> | 対象 | Cache-Controlの例 | 意味 |
> | --- | --- | --- |
> | 名前にハッシュを含むファイル | `max-age=31536000` | 1年間そのまま使う |
> | HTML | `no-cache` | 保存するが、使う前に毎回確認する |
> | 利用者ごとに違う内容 | `private` | ブラウザだけが保存する |
> | 残してはいけない内容 | `no-store` | どこにも保存しない |
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | デプロイしたのに、画面が変わらない | 期限内の古いキャッシュを使っている | ファイル名にハッシュを入れ、HTMLは `no-cache` にする |
> | 別の利用者の情報が表示される | 配信を代行する[CDN](topic:cdn)が、利用者ごとのレスポンスを保存した | [`private`](https://www.rfc-editor.org/rfc/rfc9111.html#section-5.2.2.7) か `no-store` を付ける |
>
> 次のコマンドで `Age` が表示されれば、CDNなど途中のキャッシュから返されています。
>
> ```bash
> curl -s -o /dev/null -D - https://example.com/ | grep -iE '^(cache-control|etag|age):'
> ```

## HTTP/1.1・HTTP/2・HTTP/3

HTTP/2は、レスポンスを[フレーム](https://www.rfc-editor.org/rfc/rfc9113.html#section-4)という小さな単位に分けて運びます。

![CSS、JS、画像の3つを1つの接続で取得するとき、HTTP/1.1は前の受信が終わるまで次を送れず、HTTP/2は同時に送ってフレームが混ざって届き、早く終わることを比べた図](scene:multiplexing)

実際のブラウザは、HTTP/1.1では接続を複数開いて並行に取得しますが、数に上限があり、接続ごとに準備が必要です。

![JSのデータが1つ失われたとき、HTTP/2では届いたCSSと画像も再送を待ち、HTTP/3ではJSだけが待つことを比べた図](scene:packet-loss)

[失われたデータの後ろが待たされること](https://www.rfc-editor.org/rfc/rfc9114.html#section-1.1)を、ヘッドオブラインブロッキングと呼びます。HTTP/3が使う[QUIC](topic:quic)は、再送をしないUDPの上で再送や順序を管理し、[接続とTLSの準備を同時に行う](https://www.rfc-editor.org/rfc/rfc9000.html#section-7)ため、準備の往復も減ります。

> どのバージョンで応答したかを、次のコマンドで確かめます。`2` ならHTTP/2です。
>
> ```bash
> curl -s -o /dev/null -w '%{http_version}\n' https://example.com/
> ```
>
> | 場面 | すること |
> | --- | --- |
> | HTTP/2やHTTP/3を有効にしたい | アプリのコードより先に、プロキシやCDNの設定を見る |
> | HTTP/3で接続できない | 通信を制限するファイアウォールで、UDPの443番ポートを許可する |

## 障害を調べる順序

「画面が開かない」と連絡を受けたら、`curl -v` を実行し、どこで止まったかを見ます。

![curlの通信を、名前解決、TCP接続、TLS、HTTPの順に並べ、それぞれで止まったときに出るエラーとその意味、1〜3番目で止まるとアプリのログに残らないことを示した図](scene:troubleshooting)

| 症状 | 次に確認すること |
| --- | --- |
| `Could not resolve host` | ホスト名の誤り、DNSの登録内容（`dig example.com +short` で調べる） |
| `Connection refused` | サーバーのプロセス、待ち受けているポート |
| 接続のタイムアウト | ファイアウォール、接続先のIPアドレス |
| `certificate has expired` | 証明書の期限、自動更新の処理 |
| 5xx | 「ステータスコード」の表 |
| 遅い | 「通信が始まるまで」の計測 |
| 特定の利用者だけで起きる | Cookie、セッションの保存場所、ブラウザのキャッシュ |
| ブラウザだけで起きる | CORS、ブラウザのキャッシュ |
