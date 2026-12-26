# Cookie

サーバーが渡した値をブラウザが保存し、条件に合うリクエストに自動で付ける仕組みです。どのリクエストに付くか、保存されない条件、期限と消し方、第三者のCookieの扱い、ログインが切れるときの調べ方を扱います。

## ブラウザが行う2つの判断

ログインやカートのように、前の操作を引き継ぐ機能には、利用者を見分ける値がリクエストごとに要ります。Cookieを使うと、この値の保存と送信を、ブラウザに任せられます。

![Cookieがないとだれのカートか分からず、あるとブラウザが「保存するか」と「付けるか」の2つを判断して値を送り、条件に合わないと理由を知らせずに外すことを順に示した図](scene:cookie-judgments)

判断の条件は、サーバーが応答の `Set-Cookie` ヘッダーに、属性として書きます。リクエストの `Cookie` ヘッダーで返ってくるのは、名前と値だけです。

```text
Set-Cookie: session=k3v9; Path=/; Secure; HttpOnly; SameSite=Lax
Cookie: session=k3v9
```

| 属性 | 決めること |
| --- | --- |
| `Domain`、`Path`、`Secure`、`SameSite` | どのリクエストに付けるか |
| `HttpOnly` | JavaScriptに見せるか |
| `Max-Age`、`Expires` | いつまで残すか |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 利用者が、自分の権限や割引額を書き換える | Cookieは利用者の端末にあり、開発者ツールで変えられる | 推測できないIDだけを入れ、中身は[サーバー側のセッション](topic:auth)（IDごとの記録）に置く |

## 送り先を決める

付ける範囲は、ホスト（URLのサーバー名）を見る `Domain` と、`Path`、`Secure` で決めます。

![5つのURLについて、Domainを書かないと同じホストだけ、書くとexample.comとすべてのサブドメインに付き、Secureを書くとhttpには付かないことを、理由とともに示した図](scene:cookie-destination)

`Path=/admin` なら、`/admin` と `/admin/users` に付き、`/administrator` には付きません。書かないと、[受け取ったURLの階層](https://www.rfc-editor.org/rfc/rfc6265.html#section-4.1.2.4)になります。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | ログインした直後のページ以外では、ログインしていない | `/auth/callback` で `Path` を書かずに発行し、`/auth` の下にだけ付いている | `Path=/` を書く |
> | 手元で2つのアプリを動かすと、片方のログインが切れる | [ポートを区別しない](https://www.rfc-editor.org/rfc/rfc6265.html#section-8.5)ため、`localhost:3000` と `localhost:8080` が、同じ名前のCookieを上書きし合う | アプリごとに、名前を変える |

## サイトとオリジンの違い

次に扱う `SameSite` は、「サイト」が同じかどうかで動きが決まります。応答の読み取りを許可する[CORS](topic:cors)で使う「オリジン」より、広い範囲です。

![オリジンはスキーム、ホスト、ポート、サイトはスキームと登録できるドメインを見ることと、shop.example.comと5つのURLが、オリジンとサイトのそれぞれで同じかどうかを示した図](scene:cookie-site-origin)

登録できるドメインの区切りは、[公開された一覧](https://publicsuffix.org/)で決まります。`github.io` も一覧にあるため、`alice.github.io` と `bob.github.io` は、別のサイトです。

httpとhttpsを別のサイトとして扱うかは、ブラウザによって違います。FirefoxとSafariは、[初期設定では区別しません](https://developer.mozilla.org/ja/docs/Web/HTTP/Reference/Headers/Set-Cookie#%E3%83%96%E3%83%A9%E3%82%A6%E3%82%B6%E3%83%BC%E3%81%AE%E4%BA%92%E6%8F%9B%E6%80%A7)。

## 別のサイトからのリクエスト

`SameSite` は、別のサイトのページから始まったリクエストに、Cookieを付けるかどうかを決めます。

![別サイトのリンク、別サイトからのPOST、画面を移らない画像やfetch、同じサイトからの通信に、None、Lax、Strictのそれぞれが付くかを順に示した表](scene:cookie-same-site)

ログイン用のCookieは、`Lax` から始めます。書かないと、Chromeは `Lax` として扱い、保存してから2分間は[別サイトからのPOSTにも付けます](https://developer.mozilla.org/ja/docs/Web/HTTP/Reference/Headers/Set-Cookie#samesitesamesite-value)。FirefoxとSafariは、`Lax` として扱いません。動きをそろえるため、必ず書きます。`fetch` は、同じサイトでもオリジンが違えば、`credentials: "include"` を指定しないとCookieを付けません（[CORS](topic:cors)）。

### 外部のサイトから戻るとき

![決済サイトからPOSTで戻るとLaxのCookieが付かず、303で注文のページへ移動させるとGETになって付くことを順に示した図](scene:cookie-return)

支払いの結果は、戻ってきたリクエストを信用せず、決済サイトのAPIで確かめます。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | メールのリンクから開くと、ログインしていない。サイトの中で移動すると、直る | `Strict` は、別サイトのリンクからの最初の表示に付かない | `Lax` にする。更新の操作は、別のサイトから操作させる攻撃（[CSRF](topic:csrf)）の対策でも守る |

## 保存されない条件

図は、Chrome 159で確かめた結果です。

![SameSite=NoneでSecureがないもの、隣のホストやcomを指定したもの、4096バイトを超えるもの、httpで返したSecureのCookieが捨てられることを、保存されるものと比べた図](scene:cookie-rejection)

1つのサイトの個数にも、上限があります。200個を順に保存すると、先に保存した31個が消えました。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 本番だけ、`Set-Cookie` が返らない | 通信を中継する[プロキシ](topic:proxy)がHTTPSの暗号を解き、アプリはHTTPだと判断し、`Secure` のCookieを出さない | プロキシを信頼する設定にする。Node.jsのExpressでは[`trust proxy`](https://expressjs.com/en/resources/middleware/session/) |
> | 手元で、古いSafariだけログインできない | `http://localhost` で `Secure` のCookieを使えるのは、[Safari 27から](https://developer.apple.com/documentation/safari-release-notes/safari-27-release-notes) | Safariを更新するか、手元もHTTPSにする |
> | `fetch` でログインしても、保存されない | 別のオリジンのAPIなのに、Cookieを使う指定（`credentials`）がない | `credentials: 'include'` を付ける |
> | 400か431で、どのページも開けない | 増えたCookieが、サーバーの上限を超えた。Webサーバーのnginxの初期値は、[1行8KB](https://nginx.org/en/docs/http/ngx_http_core_module.html#large_client_header_buffers) | 値はIDだけにし、使わないCookieを消す |

## 書き換えと盗み見を防ぐ

`HttpOnly` を付けると、JavaScriptからは読むことも、書き換えることもできません。ページにスクリプトを入れる攻撃（[XSS](topic:xss)）を受けても、値を盗まれずに済みます。

サブドメインからの書き換えは、名前の先頭（プレフィックス）で防ぎます。

![乗っ取られたサブドメインが同じ名前のCookieを作ると両方が届いて区別できず、名前を__Host-で始めると、Domainを付けたCookieをブラウザが断ることを示した図](scene:cookie-prefix)

| 名前の先頭 | 保存される条件 |
| --- | --- |
| `__Secure-` | HTTPSで、`Secure` がある |
| `__Host-` | さらに、`Path=/` があり、`Domain` がない |

## 期限と消し方

`Max-Age` も `Expires` も書かないと、ブラウザを閉じたときに消えます。ただし、[前回のタブを復元する設定](https://developer.mozilla.org/ja/docs/Web/HTTP/Reference/Headers/Set-Cookie#expiresdate)では残ります。Chromeでは、[400日](https://developer.chrome.com/blog/cookie-max-age-expires)より長い期限を書いても、400日になります。

図の「サーバー」は、サーバー側のセッションの期限です。

![サーバー側の期限だけを操作のたびに延ばすと、サーバーに記録が残っていても、30分でCookieが消えてログインが切れ、延ばすたびにSet-Cookieを返すと切れないことを、帯の長さで比べた図](scene:cookie-expiry)

### 消す指示をそろえる

![保存されているCookieとMax-Age=0の消す指示を比べ、DomainかPathが違うと元のCookieが残り、名前・Domain・Pathの3つが同じだと消えることを示した図](scene:cookie-deletion)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | `Domain` を変えた後、一部の人だけ古い値になる | 別のCookieとして保存され、古いものと両方が届く | 古い条件のCookieを消す指示も返すか、名前を変える |
> | `__Host-` のCookieが消えない | 消す指示に、`Secure` がない | 発行と同じ属性を付け、期限だけを変える |
> | Safariだけ、久しぶりに開くとログインが切れている | JavaScriptで作ったCookieは、[操作のない日が7日続くと消える](https://webkit.org/tracking-prevention/) | サーバーが `Set-Cookie` で発行する |

## 第三者のCookie

アドレスバーのサイトとは別の、埋め込まれたサイトのCookieを、第三者（サードパーティー）のCookieと呼びます。

![2つのサイトに埋め込んだ地図のCookieを、Chromeは共有し、Safariは保存も送信もせず、FirefoxとPartitionedは開いているサイトごとに分けることを比べた図](scene:cookie-third-party)

2026年12月に、公式の文書で確かめた初期設定です。図と表は、`SameSite=None; Secure` を付けて発行したCookieの場合です。

| ブラウザ | 第三者のCookie |
| --- | --- |
| Chrome | [付く](https://developer.mozilla.org/en-US/docs/Web/Privacy/Guides/Third-party_cookies)。シークレットモードでは付かない |
| Safari | [付かない](https://webkit.org/tracking-prevention/) |
| Firefox | [サイトごとに分かれる](https://developer.mozilla.org/en-US/docs/Web/Privacy/Guides/State_Partitioning) |

Chromeも廃止を予定していましたが、2025年4月に、[今の方式を続ける](https://privacysandbox.google.com/blog/privacy-sandbox-next-steps)と発表しました。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 埋め込んだ画面だけ、ログインできない | 第三者のCookieとして扱われ、付かなかった | サイトごとに別でよければ、`SameSite=None; Secure; Partitioned` で発行する。Safariは[26.2から](https://developer.apple.com/documentation/safari-release-notes/safari-26_2-release-notes)対応している |

## localStorageとの使い分け

ブラウザに値を置く場所には、localStorageもあります。セッションIDは、`HttpOnly` を付けたCookieに置きます。

| 比べる点 | Cookie | localStorage |
| --- | --- | --- |
| サーバーへの送信 | 自動 | JavaScriptで付ける |
| 使える範囲 | 属性で決めた送り先 | 同じオリジン |
| JavaScriptからの読み取り | `HttpOnly` で禁止できる | 必ずできる |
| 大きさ | 1つ4096バイト | [オリジンごとに5MiB](https://developer.mozilla.org/en-US/docs/Web/API/Storage_API/Storage_quotas_and_eviction_criteria) |
| 向く値 | セッションID | 表示の設定、下書き |

## ログインが切れるときの調べ方

どこまで届いたかを順に確かめると、調べる場所を絞れます。

![応答にSet-Cookieがあるか、保存されているか、次のリクエストに付いているか、サーバーが受け付けるかを順に確かめ、いいえになった場所ごとに調べるものを示した図](scene:cookie-troubleshooting)

> Chromeの開発者ツールでは、次の順に見ます。
>
> 1. Networkの「Preserve log」（移動後も記録を残す設定）をオンにして、ログインし直します。
> 2. ログインの応答を選び、Headersで `Set-Cookie` を、[Cookiesタブ](https://developer.chrome.com/docs/devtools/network/reference#show-blocked-cookies)で断られた理由を見ます。
> 3. Applicationの「Cookies」で、`Domain`、`Path`、期限を見ます。
> 4. 次のリクエストを選び、Headersで `Cookie` に値があるかを見ます。
>
> | 症状 | 最初に疑うもの |
> | --- | --- |
> | 外部のサイトから戻ると切れる | `SameSite` |
> | 決まった時間で切れる | Cookieの期限の延ばし忘れ |
> | ログアウトしても残る | 消す指示の `Domain` と `Path` |
> | 台数を増やした後、ときどき切れる | サーバーごとのメモリにあるセッション |
