# TLS

HTTPSの通信を暗号化し、接続先が本物かを確かめるプロトコルです。守られる範囲、ハンドシェイク、証明書の検証と更新、TLSを終端する場所、証明書のエラーの調べ方までを扱います。

## TLSが守るもの

TLSは、通信の内容を暗号化し、改ざんを検出し、接続先を確認します。[HTTP](topic:http)をTLSの上で送る方式が、HTTPSです。

![HTTPでは途中の機器が内容を読み書きでき、HTTPSでは内容を読めず、改ざんも検出されることを比べた図](scene:tls-protection)

HTTPSでも、すべての情報が隠れるわけではありません。

| 情報 | 途中の機器から |
| --- | --- |
| パス、クエリ文字列、ヘッダー、ボディ | 見えない |
| 接続先のIPアドレス、通信の量と時刻 | 見える |
| 接続先のホスト名 | 見えることが多い |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | HTTPSでも、URLのトークンが漏れる | サーバーのログやブラウザの履歴に残る | URLに、トークンやパスワードを入れない |
> | HTTPSへ移動させても、最初の1回はHTTPで送られる | 利用者が `http://` で開いた | [`Strict-Transport-Security`](https://developer.mozilla.org/ja/docs/Web/HTTP/Reference/Headers/Strict-Transport-Security) を返し、次回から最初にHTTPSで接続させる。期間中はHTTPに戻せないため、短い期間から始める |

## ハンドシェイク

接続の最初に、[暗号化に使う鍵](topic:symmetric-encryption)を決め、接続先を確認するやり取りを、ハンドシェイクと呼びます。サーバーは、証明書で自分の身元を示します。証明書は、ホスト名と[公開鍵](topic:public-key)の組に、認証局が署名したデータです。対になる秘密鍵は、サーバーだけが持ちます。

![ClientHelloとServerHelloで鍵の材料を交換して共通の鍵を計算し、証明書と署名を検証してから、HTTPリクエストを送る図](scene:tls-handshake)

証明書は公開された情報なので、第三者もコピーできます。サーバーが秘密鍵で作った署名を検証することで、証明書の本当の持ち主だと確認できます。図は[TLS 1.3の手順](https://www.rfc-editor.org/rfc/rfc8446.html#section-2)で、TLS 1.2では2往復かかります。

> 使われたバージョンは、次のコマンドで確かめます。
>
> ```bash
> curl -sv https://example.com/ -o /dev/null 2>&1 \
>   | grep 'SSL connection'
> ```
>
> | 避ける | すること |
> | --- | --- |
> | TLS 1.0と1.1を有効にしておく（[使用は禁止](https://www.rfc-editor.org/rfc/rfc8996.html)） | サーバーの設定で、1.2と1.3だけを有効にする |
> | 外部のAPIを呼ぶたびに、接続し直す | 接続を再利用し、ハンドシェイクの回数を減らす |
> | 秘密鍵を、リポジトリやチャットに置く | 読める人を絞った場所に置く。漏れたら、鍵と証明書を作り直し、古い証明書を失効させる |

## 証明書の検証

クライアントは、次の3つを確かめます。1つでも満たさないと、接続を中止します。

1. 接続先のホスト名が、証明書に書かれた名前と一致します。
2. 現在の時刻が、有効期間の中にあります。
3. 端末が信頼する認証局まで、署名をたどれます。

認証局は、ふだんの署名にルート証明書を使わず、間に中間証明書を挟みます。そのため、サーバーは自分の証明書と中間証明書の両方を送ります。

![サーバー証明書から中間証明書、端末に入っているルート証明書へ署名をたどり、中間証明書がないと検証に失敗することを示した図](scene:tls-chain)

> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | ブラウザでは開けるのに、curlや他社のサーバーからは失敗する | 中間証明書の設定漏れ。[足りない証明書を補うブラウザがある](https://wiki.mozilla.org/Security/CryptoEngineering/Intermediate_Preloading)ため、気付きにくい | サーバーに、中間証明書も設定する |
> | `a.b.example.com` だけ、名前が一致しない | `*.example.com` は、`www.example.com` のような1段だけに使える。`example.com` にも使えない | 必要な名前を、証明書に加える |
> | 偽のサーバーにつないでも、気付けない | curlの `-k` などで、検証を無効にしている | 本番環境では、検証を無効にしない |
>
> 次のコマンドで、証明書が1組しか表示されず、`unable to verify the first certificate` と出れば、中間証明書が足りません。`s:` は証明書の対象、`i:` は署名した認証局です。
>
> ```bash
> openssl s_client -connect example.com:443 \
>   -servername example.com </dev/null 2>/dev/null \
>   | grep -E 's:|i:|Verify return code'
> ```

## 証明書の更新

証明書には有効期間があります。[Let's Encrypt](https://letsencrypt.org/docs/faq/)の標準の証明書は90日で、60日ごとの更新が推奨されています。この有効期間は、2027年2月に64日、[2028年2月に45日へ短くなる予定](https://letsencrypt.org/2025/12/02/from-90-to-45)です。手作業では更新を忘れやすいため、自動化します。

![証明書のファイルを60日目に更新しても、サーバーに読み込ませないと、90日目に配信中の証明書が期限切れになることを示した図](scene:tls-renewal)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | ファイルを更新したのに、期限切れになる | サーバーに読み込ませていない | 更新の後の読み込みまで、自動で行う |
> | 動いていた自動更新が、失敗し始める | [認証局が管理者を確かめる方法](https://letsencrypt.org/docs/challenge-types/)に関わる設定を変えた。80番ポートを閉じた、プロキシの転送先や[DNS](topic:dns)事業者を変えた、APIキーが無効になった | 期限を、外から接続して監視する |
>
> 次のコマンドは、配信中の証明書の残りが14日（1,209,600秒）未満だと、失敗を返します。
>
> ```bash
> openssl s_client -connect example.com:443 \
>   -servername example.com </dev/null 2>/dev/null \
>   | openssl x509 -noout -enddate -checkend 1209600
> ```

## TLSを終端する場所

暗号化された通信を復号することを、TLSを終端すると呼びます。本番環境では、アプリの手前の[プロキシ](topic:proxy)で終端し、証明書の管理を1か所にまとめることが多いです。

![プロキシがHTTPSを復号してX-Forwarded-Protoを付けてアプリに中継すること、アプリがヘッダーを見ないとリダイレクトを繰り返すことを示した図](scene:tls-termination)

図の `Proto` は、`X-Forwarded-Proto` ヘッダーを略したものです。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 「リダイレクトが多すぎる」と表示される | アプリが、元の通信をHTTPだと判断している | プロキシで `X-Forwarded-Proto` を付け、アプリで参照する。Djangoの設定は [`SECURE_PROXY_SSL_HEADER`](https://docs.djangoproject.com/en/stable/ref/settings/#secure-proxy-ssl-header) |
> | HTTPの通信が、HTTPSとして扱われる | 利用者も、このヘッダーを自由に付けられる | プロキシで必ず上書きし、アプリへの接続をプロキシだけに限る |
> | プロキシとアプリの間で、内容を読まれる | この区間は、暗号化されていない | 内部ネットワークの外を通るときや、規則で必要なときは、この区間もTLSにする |

## 証明書のエラーを調べる

エラーの文から、3つの検証のどれに失敗したかが分かります。次はcurlの例です。

| エラーに含まれる文 | 原因 | 対処 |
| --- | --- | --- |
| `certificate has expired` | 有効期間が過ぎた | 更新し、サーバーに読み込ませる |
| `certificate is not yet valid` | 端末の時計がずれている | 時刻の同期を確かめる |
| `no alternative certificate subject name matches` | ホスト名が証明書にない | 証明書に名前を加えて発行し直す |
| `unable to get local issuer certificate` | 署名をたどれない | 中間証明書を設定する |

> `unable to get local issuer certificate` は、失敗する範囲で原因を分けます。
>
> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | 特定の端末やコンテナだけで失敗する | ルート証明書がない。社内の認証局を使っている、イメージが古い、`ca-certificates` パッケージがない | 端末やコンテナに、ルート証明書を入れる |
> | すべてのcurlで失敗する | 中間証明書の設定漏れ | サーバーに、中間証明書を設定する |
