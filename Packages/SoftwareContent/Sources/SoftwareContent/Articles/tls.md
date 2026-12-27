# TLS

HTTPSの通信を暗号化し、接続先が本物かを確かめるプロトコルです。守られる範囲、接続の最初のやり取り、証明書の検証と更新、暗号化を解く場所、証明書のエラーの調べ方までを扱います。

## TLSが守るもの

[HTTP](topic:http)の通信をTLSで守る方式が、HTTPSです。

![HTTPでは途中の機器が内容を読み書きでき、HTTPSでは内容を読めず、改ざんも検出されることを比べた図](scene:tls-protection)

HTTPSでも、隠れない情報があります。

| 情報 | 途中の機器から |
| --- | --- |
| パス、クエリ文字列、ヘッダー、ボディ | 見えない |
| 接続先のIPアドレス、通信の量と時刻 | 見える |
| 接続先のホスト名 | 見えることが多い |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | HTTPSでも、URLの認証用トークンが漏れる | サーバーのログやブラウザの履歴に残る | URLに、トークンやパスワードを入れない |
> | HTTPSへ移動させても、最初の1回はHTTPで送られる | 利用者が `http://` で開いた | [`Strict-Transport-Security`](https://developer.mozilla.org/ja/docs/Web/HTTP/Reference/Headers/Strict-Transport-Security) ヘッダー（HSTS）を返し、次回から最初にHTTPSで接続させる。期間中はHTTPに戻せないため、短い期間から始める |

## ハンドシェイク

リクエストを送る前に行う、TLSの準備です。

![ClientHelloとServerHelloで鍵の材料を交換してそれぞれが共通の鍵を作り、証明書と署名を検証してから、HTTPリクエストを送ることを順に示した図](scene:tls-handshake)

図は[TLS 1.3の手順](https://www.rfc-editor.org/rfc/rfc8446.html#section-2)で、TLS 1.2では2往復かかります。鍵と署名の仕組みは、[共通鍵暗号](topic:symmetric-encryption)と[公開鍵暗号](topic:public-key)で扱います。

> 使われたバージョンは、リクエストを送る `curl` で確かめます。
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

![クライアントが、サーバー証明書の名前と期限を確かめ、中間証明書、端末に入っているルート証明書へ署名をたどること、中間証明書が送られてこないと、たどれずに接続を中止することを順に示した図](scene:tls-chain)

> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | ブラウザでは開けるのに、curlや他社のサーバーからは失敗する | 中間証明書の設定漏れ。[足りない証明書を補うブラウザがある](https://wiki.mozilla.org/Security/CryptoEngineering/Intermediate_Preloading)ため、気付きにくい | サーバーに、中間証明書も設定する |
> | `a.b.example.com` だけ、名前が一致しない | `*.example.com` は、`www.example.com` のような1段だけに使える。`example.com` にも使えない | 必要な名前を、証明書に加える |
> | 偽のサーバーにつないでも、気付けない | curlの `-k` などで、検証を無効にしている | 本番環境では、検証を無効にしない |
>
> TLSの接続を試す次のコマンドで、証明書が1組しか表示されず、`unable to verify the first certificate` と出れば、中間証明書が足りません。`s:` は証明書の対象、`i:` は署名した認証局です。macOSに初めから入っている `openssl` と `curl` は、足りない証明書を補って成功するため、Linuxのサーバーやコンテナで試します。
>
> ```bash
> openssl s_client -connect example.com:443 \
>   -servername example.com </dev/null 2>/dev/null \
>   | grep -E 's:|i:|Verify return code'
> ```

## 証明書の更新

無料の認証局[Let's Encrypt](https://letsencrypt.org/docs/faq/)の標準の証明書は90日で切れ、60日ごとの更新が推奨されています。期間は[2027年2月に64日、2028年2月に45日へ短くなる予定](https://letsencrypt.org/2025/12/02/from-90-to-45)のため、更新は自動化します。

![証明書のファイルを60日目に更新しても、サーバーに読み込ませないと1枚目を使い続け、90日目に期限が切れて接続できなくなることを、読み込ませた場合と比べた図](scene:tls-renewal)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | ファイルを更新したのに、期限切れになる | サーバーに読み込ませていない | 更新の後の読み込みまで、自動で行う |
> | 動いていた自動更新が、失敗し始める | [認証局が管理者を確かめる方法](https://letsencrypt.org/docs/challenge-types/)に関わる設定を変えた。80番ポートを閉じた、通信を中継するプロキシの転送先や、ホスト名を管理する[DNS](topic:dns)事業者を変えた、APIキーが無効になった | 期限を、外から接続して監視する |
>
> 次のコマンドは、配信中の証明書の残りが14日（1,209,600秒）未満だと、失敗を返します。
>
> ```bash
> openssl s_client -connect example.com:443 \
>   -servername example.com </dev/null 2>/dev/null \
>   | openssl x509 -noout -enddate -checkend 1209600
> ```

## TLSを終端する場所

暗号化を解くことを、終端と呼びます。アプリの手前の[プロキシ](topic:proxy)で終端すると、証明書を1か所で管理できます。

![プロキシがHTTPSを復号してX-Forwarded-Protoを付けてアプリに中継すること、アプリがヘッダーを見ないとリダイレクトを繰り返すことを示した図](scene:tls-termination)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 「リダイレクトが多すぎる」と表示される | アプリが、元の通信をHTTPだと判断している | プロキシで `X-Forwarded-Proto` を付け、アプリで参照する。Python用フレームワークDjangoの設定は [`SECURE_PROXY_SSL_HEADER`](https://docs.djangoproject.com/en/stable/ref/settings/#secure-proxy-ssl-header) |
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
> | 特定の端末やコンテナだけで失敗する | ルート証明書がない。社内の認証局を使っている、イメージが古い、ルート証明書をまとめた `ca-certificates` パッケージがない | 端末やコンテナに、ルート証明書を入れる |
> | Linuxのcurlなら、どこから試しても失敗する | 中間証明書の設定漏れ | サーバーに、中間証明書を設定する |
