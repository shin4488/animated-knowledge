# 公開鍵暗号と電子署名

公開してよい鍵と、手元に残す鍵を組にして使う方式です。暗号化と、作った人を確かめる署名の違い、鍵を安全に決める方法、署名で分かること、方式の選び方、鍵のファイル、SSH（サーバーを操作する通信）とコミットの署名、量子コンピューターへの備え、検証に失敗したときの調べ方までを扱います。

## 2つの鍵を使う理由

[共通鍵暗号](topic:symmetric-encryption)では、鍵の渡し方が問題になります。

![鍵が1つの場合は、先に渡す共通鍵をコピーした第三者にも読まれ、鍵が2つの場合は、公開鍵だけを送って秘密鍵を手元に残すため、第三者には読めないことを順に示した図](scene:pk-why)

| 鍵 | 渡してよい相手 | なくしたとき |
| --- | --- | --- |
| 公開鍵 | だれでも | 秘密鍵から作り直せる |
| 秘密鍵 | 渡さない | 作り直せない。新しい組を作り、公開鍵を配り直す |

## 暗号化と署名

![公開鍵で暗号化して秘密鍵で復号する使い方、秘密鍵で署名して公開鍵で検証する使い方、秘密鍵で隠そうとすると公開鍵を持つ全員に読まれることを比べた図](scene:pk-two-uses)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 隠したつもりの値を、だれでも読める | 「署名は、秘密鍵で暗号化すること」と考え、内容を隠すために署名を使った | 隠すなら暗号化、確かめるなら署名の関数を使う。Ed25519のように、署名しかできない方式もある |
> | 片方の用途の弱点から、もう片方も破られる | 1つの鍵を、暗号化と署名の両方に使った | [1つの鍵は、1つの目的だけ](https://csrc.nist.gov/pubs/sp/800/57/pt1/r5/final)に使う |

### 大きなデータは、共通鍵と組み合わせる

![公開鍵だけでは5MBのファイルを暗号化できず、ファイルを共通鍵で、共通鍵を公開鍵で暗号化して送り、受け取った人が秘密鍵で共通鍵を取り出してファイルを戻すことを順に示した図](scene:pk-hybrid)

図の190バイトは、乱数を混ぜるOAEPという方式とSHA-256（内容から32バイトの値を作るハッシュ関数）を使う場合の上限です。古い暗号化の方式（PKCS#1 v1.5）は、[互換のため](https://www.rfc-editor.org/rfc/rfc8017.html#section-7)だけに残されています。

## 鍵交換で、同じ鍵を作る

HTTPSで使う[TLS](topic:tls)や、SSHが、接続を始めるときに使います。

![公開する数5と23、秘密の数6と15から、8と19を計算して送り合い、2人とも同じ値2を計算し、鍵を作る関数で共通の鍵にすること、第三者には計算できないことを順に示した図](scene:pk-key-exchange)

実際には、32バイトの鍵を使う[X25519](https://www.rfc-editor.org/rfc/rfc7748.html)などの方式を、ライブラリで使います。

### 相手が本物かは、別に確かめる

![途中にいる攻撃者が両方の数をすり替えて別々の鍵を共有し、データを読んでから渡すこと、前もって手に入れた公開鍵で相手の署名を確かめると、すり替えに気付けることを順に示した図](scene:pk-mitm)

公開鍵が本物かを確かめる方法は、場面で決まります。

| 場面 | 公開鍵が本物かを確かめる方法 |
| --- | --- |
| Webサイト | [認証局が署名した証明書](topic:tls)（認証局は、証明書の発行機関） |
| SSH | 初めて接続するときに、管理者から聞いた値と比べる |
| 外部のサービス | 公式の文書や管理画面から、HTTPSで取る |

> | 避ける | すること |
> | --- | --- |
> | データに付いてきた公開鍵で、検証する | 前もって手に入れた公開鍵を使う。データ、署名、公開鍵を、まとめて差し替えられるため |

## 電子署名

![内容と秘密鍵から署名を作り、公開鍵で検証すると成功し、金額を変えたときと別の人の公開鍵を使ったときは失敗することを順に示した図](scene:pk-sign)

```js
import { generateKeyPairSync, sign, verify } from "node:crypto";

const { publicKey, privateKey } = generateKeyPairSync("ec", {
  namedCurve: "P-384",
});
const body = Buffer.from('{"id":7,"amount":100}');

const signature = sign("sha384", body, privateKey);
const ok = verify("sha384", body, publicKey, signature); // true
```

書き換えは、HMAC（共通の鍵を使うハッシュ）でも見つけられます。

| 比べる点 | HMAC | 電子署名 |
| --- | --- | --- |
| 確かめる側が持つ鍵 | 作る側と同じ鍵 | 公開鍵 |
| 確かめる側が、偽物を作れるか | 作れる | 作れない |
| 向く場面 | 1対1、社内 | 確かめる相手が多い、第三者にも示す |

電子署名は、ログインの結果を渡す[JWT](topic:jwt)や、パスワードに代わる[パスキー](topic:passkey)でも使います。

### 署名だけでは分からないこと

![第三者が署名付きの入金の通知をもう一度送ると、2回目とは分からずに検証に成功して残高が増え、番号と時刻も確かめると防げることを順に示した図](scene:pk-replay)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 検証に失敗したデータを、処理してしまう | Node.jsの [`verify`](https://nodejs.org/api/crypto.html#cryptoverifyalgorithm-data-key-signature-callback) は、例外を投げずに `false` を返す | 戻り値を見て、`false` なら処理を止める |
> | 別の環境や、別の用途の署名が通る | 同じ鍵を、使い回している | 環境ごとに鍵を分け、宛先と用途を、署名する内容に入れる |

## 方式と鍵の長さ

![公開鍵と署名の大きさを棒の長さで比べて、強さのビット数を添え、RSAは強くするほど長く、楕円曲線を使うP-256とP-384は短く、量子コンピューターに備えたML-DSA-65は大きいことを示した図](scene:pk-sizes)

| 方式 | [強さの目安](https://csrc.nist.gov/pubs/sp/800/57/pt1/r5/final) | 選ぶ場面 |
| --- | --- | --- |
| ECDSA（P-384） | 192ビット | 新しく作る署名の鍵。SSH（[GitHubの手順](https://docs.github.com/en/authentication/connecting-to-github-with-ssh/generating-a-new-ssh-key-and-adding-it-to-the-ssh-agent)）、コミット |
| RSA-3072以上 | 128ビット以上 | P-384に対応していない環境 |
| Ed25519、ECDSA（P-256） | 128ビット | 既存の鍵。新しくは選ばない（理由は「量子コンピューターへの備え」の表） |
| RSA-2048 | 112ビット | 同上 |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 署名から、秘密鍵を計算される | ECDSAは、署名のたびに乱数を使う。[わずかな偏り](https://www.rfc-editor.org/rfc/rfc6979.html#section-1)も攻撃に使われる | 自作せず、ライブラリを使う |

## 鍵のファイルを見分ける

ライブラリによって読める形式が違うため、ファイルの先頭の行で見分けます。

| 先頭の行に含まれる文字 | 中身 |
| --- | --- |
| `BEGIN PRIVATE KEY` | 秘密鍵。多くのライブラリが読める |
| `BEGIN RSA PRIVATE KEY` | 秘密鍵。RSA専用の古い形式 |
| `BEGIN OPENSSH PRIVATE KEY` | 秘密鍵。SSH用 |
| `BEGIN PUBLIC KEY` | 公開鍵 |
| `BEGIN CERTIFICATE` | 証明書。公開鍵と名前に、認証局が署名したもの |
| `ecdsa-sha2-nistp384 AAAA…`、`ssh-ed25519 AAAA…` | SSH用の公開鍵 |

> 秘密鍵のファイルから、公開鍵を取り出せます。手元の公開鍵と同じなら、正しい組です。
>
> ```bash
> openssl pkey -in key.pem -pubout
> ssh-keygen -y -f ~/.ssh/id_ecdsa
> ```
>
> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | Node.jsで `DECODER routines::unsupported` になる | SSH用の形式や、秘密鍵の代わりに公開鍵を渡した。または、環境変数に入れたときに、改行が `\n` の2文字になった | 先頭の行と、改行を確かめる |
> | SSHで `Permissions 0644 … are too open` になる | ほかの利用者も、秘密鍵を読める | `chmod 600` で、自分だけが読めるようにする |
> | 秘密鍵を、リポジトリに入れてしまった | 履歴に残り、消しても取り出せる | 鍵を作り直し、登録先から古い公開鍵を外す |

## SSHとコミットの署名

![PCがknown_hostsの記録と署名でサーバーを確かめ、サーバーがauthorized_keysの登録と、別の接続では使えない署名で利用者を確かめること、サーバーの公開鍵が記録と違うと接続を止めることを順に示した図](scene:pk-ssh)

図の「この接続だけの値」は、[SSHの仕様](https://www.rfc-editor.org/rfc/rfc4252.html#section-7)で決められています。[Git](topic:git)のコミットも、SSHの鍵で署名できます。

![作者の名前だけでは別の人が花子に見せかけたコミットを見分けられず、前もって登録した花子の公開鍵で署名を確かめると、花子が作ったかどうか分かることを順に示した図](scene:pk-commit)

```bash
git config gpg.format ssh
git config user.signingkey ~/.ssh/id_ecdsa.pub
git commit -S -m "料金の計算を直す"
git verify-commit HEAD
```

> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | `REMOTE HOST IDENTIFICATION HAS CHANGED` と出る | サーバーを作り直したか、別のサーバーにつながっている | 新しい公開鍵を管理者に確かめてから、[`ssh-keygen -R`](https://man.openbsd.org/ssh-keygen.1) で古い記録を消す |
> | `verify-commit` が `allowedSignersFile` のエラーになる | 信頼する人の公開鍵の一覧がない | [`gpg.ssh.allowedSignersFile`](https://git-scm.com/docs/git-config) に、メールアドレスと公開鍵を書いたファイルを指定する |

## 量子コンピューターへの備え

RSAと楕円曲線を破れる大きさの量子コンピューターは、2026年12月の時点では[まだありません](https://www.openssh.com/pq.html)。

![大きな量子コンピューターができると公開鍵から秘密鍵を計算でき、今日の通信は、記録されると秘密にしたい期間の途中で読まれるため、鍵交換を量子コンピューターに備えた方式へ早く替え、ログインの署名は、偽造できるようになる前に替えればよいことを、帯の長さで比べた図](scene:pk-harvest)

| 項目 | 2026年12月時点の状況 |
| --- | --- |
| 新しい標準 | NIST（米国の標準化機関）が2024年8月に、鍵交換の[ML-KEM](https://csrc.nist.gov/pubs/fips/203/final)と、署名の[ML-DSA](https://csrc.nist.gov/pubs/fips/204/final)を公開 |
| 今の方式の期限 | NISTは、RSAと楕円曲線を、[2030年より後は非推奨、2035年より後は使用禁止](https://csrc.nist.gov/pubs/ir/8547/final)とする計画。12月3日に、解析の技術と量子コンピューターの進歩を理由に、[期限を早めると予告した](https://www.nist.gov/pqc/nist-statement-implications-recent-research-cryptographic-security) |
| 256ビットの楕円曲線 | 今のコンピューターでの解析が大きく進んだとして、Firefoxの開発元は[P-256、Curve25519（X25519とEd25519の曲線）、RSA-2048を弱い方式](https://blog.mozilla.org/en/mozilla/post-quantum-transition/)に挙げ、P-384には差し迫った危険はないと見ている。Chromeは2027年3月15日から、[P-256の鍵を使う認証局を信頼しない](https://blog.google/security/keeping-https-connections-safe-in-chrome/)予定 |
| 日本の政府機関 | 原則、[2035年までの移行を目指す](https://www.cyber.go.jp/pdf/press/20251120_PQC_chukantorimatome.pdf) |
| TLS | X25519とML-KEMを組み合わせる方式が[標準になった](https://www.rfc-editor.org/rfc/rfc10024.html)。TLSのライブラリの[OpenSSL 3.5](https://github.com/openssl/openssl/blob/openssl-3.5/NEWS.md)から、既定で提案する |
| SSH | [OpenSSH 10.0](https://www.openssh.com/txt/release-10.0)から、ML-KEMを組み合わせた鍵交換が既定 |

AESなどの共通鍵暗号は影響が小さく、NISTは、[移行は必要ないと見ています](https://csrc.nist.gov/pubs/ir/8547/final)。

> OpenSSL 3.5以降で次のように接続し、`X25519MLKEM768` と出れば、鍵交換は移行できています。
>
> ```bash
> openssl s_client -connect example.com:443 \
>   </dev/null 2>/dev/null | grep 'TLS1.3 group'
> ```
>
> | 避ける | すること |
> | --- | --- |
> | P-256の認証局が発行した証明書を、使い続ける | 2027年3月15日より前に、証明書を発行し直してもらう |
> | 新しい方式を、自分で実装する | OS、TLSのライブラリ、プロキシ（中継サーバー）を更新し、対応したバージョンを使う |
> | 方式の名前と鍵の長さを、コードの各所に書く | 設定にまとめ、データに方式と鍵のバージョンを付けて、後から替えられるようにする |

## 検証に失敗したとき

![届いたJSONを読み込んで文字列に戻すと空白が消えて検証に失敗し、届いたまま検証すると成功することを順に示した図](scene:pk-raw-body)

Node.jsでは `false`、Pythonのライブラリcryptographyでは `InvalidSignature` としか分からないため、次の順に確かめます。

| 確かめるもの | よくある違い |
| --- | --- |
| 内容 | 末尾の改行、改行コード、文字コード、JSONの空白 |
| 署名 | 署名を文字で表したBase64を、バイト列に戻さずに渡している |
| 方式の設定 | ハッシュ関数の違い。RSAの署名の方式（PSSとPKCS#1 v1.5）の違い |
| ECDSAの形式 | DER（長さの情報が付く形式。P-256で70バイト前後）と、64バイトの形式の違い |
| 公開鍵 | 別の環境の鍵、入れ替える前の鍵 |

> 1. 作る側と確かめる側で、内容の長さとSHA-256を出して比べます。
> 2. 長さが同じなら、署名の長さを見ます。Ed25519は64バイト、RSA-2048は256バイトです。
> 3. 固定の内容、署名、公開鍵をテストに置き、確かめる側だけで成功するかを見ます。
>
> | 避ける | すること |
> | --- | --- |
> | 原因が分からないので、検証を外して動かす | 検証に失敗したデータは断り、長さとハッシュだけをログに残す |
> | Node.jsで、ほかの環境が作った64バイトのECDSAの署名を、そのまま検証する | [`dsaEncoding: 'ieee-p1363'`](https://nodejs.org/api/crypto.html#cryptoverifyalgorithm-data-key-signature-callback) で、その形式を指定する |
