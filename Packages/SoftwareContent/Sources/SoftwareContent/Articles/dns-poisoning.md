# DNSキャッシュポイズニング

DNSの偽の答えを保存させ、利用者を偽のサーバーへ接続させる攻撃です。偽の答えが受け入れられる条件、防ぎ方、似た障害との見分け方までを扱います。

## 偽の答えが保存される

![リゾルバーが権威サーバーの答えを待つ間に、攻撃者が偽のIPアドレスを送って保存させ、後から届いた本物が捨てられ、保存の期限が切れるまで、同じリゾルバーを使う利用者が偽のサーバーに接続する図](scene:dns-poisoning-flow)

リゾルバーが答えを調べる流れは、[DNS](topic:dns)で扱います。

## 受け入れられる条件

![DNSの多くは相手を確かめる手順のないUDPで送るため、リゾルバーがサーバーのIP、質問の名前、ポート、IDの4つを比べ、攻撃者は前の2つを調べて書けるが、毎回変わるポートとIDは推測するしかなく、外れると捨てられ、4つとも当たると保存されることを示した図](scene:dns-poisoning-match)

図の4つは主なもので、すべての項目は[RFC 5452](https://www.rfc-editor.org/rfc/rfc5452.html#section-9.1)にあります。

## 推測を難しくする

![1秒に7,000通を送る試算で、ポートがいつも同じだと65,536通りで約7秒、毎回変えると約42億通りで約116時間かかり、当たる可能性は0にならないことを比べた図](scene:dns-poisoning-guess)

時間は、[RFC 5452](https://www.rfc-editor.org/rfc/rfc5452.html#section-8.1)の試算です。

### 何度でも試す方法

![同じ名前では、外れると本物が保存されて期限まで試せないが、a1、a2と違う名前を聞けば続けて試せること、当たると偽の権威サーバーが保存され、wwwの答えまで偽物になることを、順に示した図](scene:dns-poisoning-retry)

名前を変えて試す[方法](https://developers.google.com/speed/public-dns/docs/security#cache_poisoning_attacks)が2008年に公表され、多くのリゾルバーが、[ポートを毎回変える](https://www.jpcert.or.jp/at/2008/at080014.html)ように直されました。

> 自社でリゾルバーを動かしている場合に、確かめることです。
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | ポートとIDが予測される | ソフトウェアが古い。2025年にも、BIND（広く使われるDNSサーバー）で、[値を予測できる問題](https://kb.isc.org/docs/cve-2025-40780)が直された | 修正版に更新する。更新を続けられないなら、クラウドのリゾルバーを使う |
> | 更新しても、ポートが変わらない | 設定の[`query-source port 53`](https://www.jpcert.or.jp/at/2008/at080014.html)か、途中のNAT（アドレスを書き換える機器）が、ポートを固定している | 設定を消し、NATを通らない場所に置く |
> | 社外の人が、問い合わせを何度でも送れる | 誰からの問い合わせにも答える設定になっている | 社内のネットワークからの問い合わせだけに答える |

## 署名で確かめる

![答えに署名を付けるDNSSECで、権威サーバーの答えは署名が正しいので保存し、攻撃者の答えは正しい署名がないので、ポートとIDが当たっても捨てることを示した図](scene:dns-poisoning-signature)

署名の仕組みは、[公開鍵暗号](topic:public-key)で扱います。

![署名を確かめる鍵も偽物かもしれないため、リゾルバーが持つルートの鍵から、com、example.comの順にDS（1つ下の鍵から計算した値）で鍵を確かめ、最後にIPアドレスの署名を確かめること、DSの登録がないとそこで途切れ、偽物でも気付けないことを示した図](scene:dns-poisoning-chain)

> DNSに問い合わせるコマンドの `dig` で、`flags` に `ad` があれば、リゾルバーが署名を確かめています。次は、リゾルバーに `1.1.1.1` を使った例です。
>
> ```text
> $ dig @1.1.1.1 example.com | grep ";; flags"
> ;; flags: qr rd ra ad; QUERY: 1, ANSWER: 2, ...
> ```
>
> `dnssec-failed.org` は、わざと署名を壊してある確認用のドメインです。署名を確かめるリゾルバーは、IPアドレスを返さず、`SERVFAIL`（失敗）を返します。
>
> ```text
> $ dig @1.1.1.1 dnssec-failed.org | grep status:
> ;; ->>HEADER<<- opcode: QUERY, status: SERVFAIL, ...
> ```
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 署名を有効にしたのに、`ad` が付かない | 1つ上のドメインに、DSを登録していない | DNS事業者の画面に出るDSの値を、ドメインを買った事業者の画面で[登録する](https://developers.cloudflare.com/dns/dnssec/) |
> | DNS事業者を変えると、`SERVFAIL` になる | [前の事業者の鍵を指すDS](https://developers.cloudflare.com/dns/dnssec/troubleshooting/)が残っている | 先にDSを消し、保存の期限が過ぎてから事業者を[変える](https://developers.cloudflare.com/dns/dnssec/)。最後に、新しいDSを登録する |
> | AWSのサーバーから調べると、いつも `ad` が付かない | VPC（AWSの中に作るネットワーク）のリゾルバーは、署名を確かめても[`ad` を付けない](https://docs.aws.amazon.com/Route53/latest/DeveloperGuide/resolver-dnssec-validation.html) | Route 53（AWSのDNSサービス）の画面で、VPCのDNSSEC検証が有効かを見る |

### DNSSECで守れない区間

DNSSECは、登録そのものの書き換えを防げません。リゾルバーから端末までと、接続先のサーバーは、別の仕組みで守ります。

| 仕組み | 確かめること | 守る区間 |
| --- | --- | --- |
| DNSSEC | 権威サーバーが出した値のままか | 権威サーバーからリゾルバー |
| DoH・DoT（暗号化したDNS） | 途中で書き換えられていないか | リゾルバーから端末 |
| HTTPS | 接続先が、そのホスト名の持ち主か | 端末からサーバー |

## 偽のサーバーへの接続を止める

DNSの答えが偽物だった場合に備え、すべての通信をHTTPSにします。

![利用者のリゾルバーは自社で決められないが、HTTPSでは証明書が違うためブラウザが警告を出し、HTTPでは偽のページが表示され、HSTSを覚えたブラウザはhttpのURLもHTTPSで開き、警告を無視できないことを示した図](scene:dns-poisoning-https)

証明書を確かめる仕組みは、[TLS](topic:tls)で扱います。

> `curl`（HTTPで通信するコマンド）の `--resolve` は、接続先のIPアドレスを指定します。別のサーバーの `8.8.8.8` を指定すると、証明書のホスト名が違うため、接続が止まります。
>
> ```text
> $ curl --resolve www.example.com:443:8.8.8.8 \
>     https://www.example.com/
> curl: (60) SSL: no alternative certificate subject
> name matches target host name 'www.example.com'
> ```
>
> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | アプリが、偽のサーバーにもパスワードを送る | 証明書のエラーを消すために、確認を無効にしている。Pythonの `verify=False`、curlの `-k` など | 無効にせず、エラーの原因を直す |
> | HTTPSのサイトなのに、偽のページが出る | 初めて開くときに `http://` を使い、HTTPSへ移る前に偽のサーバーにつながった | HSTS（`Strict-Transport-Security` ヘッダー）を設定する。初回から守るには、ブラウザに最初から登録する[プリロード](https://developer.mozilla.org/en-US/docs/Web/HTTP/Reference/Headers/Strict-Transport-Security#preloading_strict_transport_security)も使う |

## 似た障害と見分ける

![権威サーバーとリゾルバーの値を比べ、リゾルバーだけが前の値なら古いキャッシュ、リゾルバーだけが覚えのない値ならポイズニング、権威サーバーの値も違うなら登録の書き換えを疑うことを示した図](scene:dns-poisoning-diagnosis)

> ```bash
> dig @1.1.1.1 +trace +nodnssec example.com | tail -5
> dig example.com +short
> ```
>
> 1行目は、`1.1.1.1` からルートの一覧を受け取り、そこから順に権威サーバーに聞いて、今の登録値を表示します。2行目は、いつも使うリゾルバーの答えです。1行目も、権威サーバーのIPアドレスは端末のリゾルバーで調べるため、別の回線につないで、もう一度比べます。
>
> | 避ける | すること |
> | --- | --- |
> | 値が違うことだけで、攻撃だと判断する | [CDN](topic:cdn)は場所によって、社内のリゾルバーは設定によって、違うIPアドレスを返す。そのIPアドレスに `--resolve` で接続し、証明書のエラーが出ないかを見る |

### 偽の答えが保存されたおそれがあるとき

> 1. `dig` の結果を、時刻と使ったリゾルバーの名前と一緒に残します。
> 2. リゾルバーのキャッシュを消します。権威サーバーごと書き換えられることがあるため、ホスト名だけでなく、ドメイン全体を消します。BINDは `rndc flushtree example.com`、同じ用途のUnboundは `unbound-control flush_zone example.com` です。
> 3. 公開のリゾルバーは、[Google](https://developers.google.com/speed/public-dns/cache)と[Cloudflare](https://one.one.one.one/purge-cache/)の画面から、`example.com`、`www.example.com` の順に消します。Cloudflareはレコードの種類ごとに消すため、IPアドレスのA、AAAAと、権威サーバーのNSを、それぞれ消します。
> 4. 偽のサーバーに送られたおそれのあるパスワードを変え、ログイン中のセッションを無効にします。
> 5. リゾルバーのソフトウェアと設定を、「推測を難しくする」の「実務で使う」で確かめます。
