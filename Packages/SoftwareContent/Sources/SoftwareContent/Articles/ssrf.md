# SSRF

URLを受け取る機能を使って、攻撃者が選んだ接続先へ、サーバーに接続させる攻撃です。正式には、サーバーサイドリクエストフォージェリと呼びます。狙われる接続先、URLの確認が破られる理由、確認の後で接続先が変わる場合、ネットワークでの制限、直したことの確かめ方までを扱います。

## 利用者の代わりに、サーバーが接続する

![URLを受け取ったアプリが画像を取りに行く機能に、攻撃者が管理画面のURLを渡すと、外からは接続できない社内の管理画面にアプリが代わりに接続し、その内容が攻撃者に返ることを示した図](scene:ssrf-flow)

| 機能 | 利用者が変えられるもの |
| --- | --- |
| 画像の取り込み、リンクのプレビュー | 取りに行くURL |
| Webhook（指定のURLへ送る通知）の登録 | 通知の送り先 |
| HTMLからのPDF作成 | HTMLに書かれた、画像やCSSのURL |
| 別のAPIの呼び出し | URLに連結した、IDやパス |

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | URLの入力欄がないのに、内部へ接続される | PDFを作るブラウザが、利用者の書いた `<img>` のURLを読み込む | HTMLを受け取らない。必要なら、ブラウザの通信先を制限する |
> | 自社のAPIの、別の機能を呼ばれる | `/users/` の後に入力を連結し、`../admin` を渡された | 数字だけなど、IDの形を確かめてから使う |

## 狙われる接続先

![アプリと同じサーバーの管理用のポート、内部のサーバー、クラウドのメタデータの3つに、アプリから接続できる理由と、メタデータの認証情報が漏れるとクラウドを操作されることを順に示した図](scene:ssrf-targets)

AWSの仮想サーバーEC2で動くアプリも、[認証情報](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/instance-metadata-security-credentials.html)をメタデータから取得します。

応答が利用者に見えない機能でも、[内部のサーバーの有無を調べる](https://docs.gitlab.com/development/secure_coding_guidelines/#server-side-request-forgery-ssrf)ことには使えます。

> | 避ける | すること |
> | --- | --- |
> | 「社内からしか届かない」ことを理由に、管理画面のログインを省く | 内部のサーバーにも、[認証](topic:auth)を付ける |
> | サーバーに、管理者の権限を割り当てる | 漏れたときに備え、使う操作だけを許可する |

## 受け取る範囲を狭める

確認の方法を考える前に、本当に自由なURLが必要かを決めます。

![接続先を数か所から選ぶだけなら番号で受け取り、サイトが決まっているならURLのホスト名を一覧と比べ、どのサイトのURLも受け取るならIPアドレスを確かめてネットワークでも制限することを、3段で示した図](scene:ssrf-choice)

### 許可したホスト名と比べる

![URLが許可した文字で始まっていても、@の前はユーザー名で、ホスト名は/の手前まで続くため、攻撃者のサイトに接続することと、取り出したホスト名の全体を一覧と比べれば断れることを示した図](scene:ssrf-host)

Webの安全対策を扱う団体[OWASP](https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html)も、一部分ではなく、全体の一致で比べることを勧めています。次の `urlsplit` は、URLを部分に分ける関数です。

```python
ALLOWED = {"img.example.com"}

u = urlsplit(url)
ok = (u.scheme == "https"
      and u.hostname in ALLOWED
      and u.port in (None, 443))
```

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 確認を通ったURLで、別のホストにつながる | 確認と接続で使うライブラリが違い、[URLの読み取り方も違う](https://cheatsheetseries.owasp.org/cheatsheets/Server_Side_Request_Forgery_Prevention_Cheat_Sheet.html) | 元の文字列を渡さず、一覧にあるホスト名からURLを組み立て直す |

## 文字列では判断できない

どのサイトも指定できる機能では、内部の接続先を断ります。

![10.0.3.8は文字の確認で断れるが、同じIPを表す整数と、社内のIPを登録したドメイン名は確認を通って社内に接続することと、IPに変換した後で確かめればどれも断れることを示した図](scene:ssrf-notation)

URLの仕様も、IPアドレスで制限するなら、文字列ではなく[数値に変えて比べる](https://www.rfc-editor.org/rfc/rfc3986.html#section-7.4)よう求めています。

断る範囲は、自分のサーバー、社内、メタデータのほかにも[多くあります](https://www.iana.org/assignments/iana-ipv4-special-registry/iana-ipv4-special-registry.xhtml)。自分で並べず、ライブラリの判定を使います。Pythonでは、外部のアドレスかを示す [`is_global`](https://docs.python.org/3/library/ipaddress.html#ipaddress.IPv4Address.is_global) が真のものだけを許可します。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 社内のIPアドレスは断れたのに、メタデータに届く | 社内で使う範囲だけを断っている。Goの判定関数 `IsPrivate` も、127.0.0.1と、メタデータの169.254.169.254では偽になる | 断るものではなく、外部として許可するものを判定する |
> | 外部ではないIPアドレスが、確認を通る | `is_global` は、一斉送信用のマルチキャスト（224.0.0.1など）でも真になる | `is_multicast` も確かめる |

## 確認した後で、接続先が変わる

![1回目の問い合わせで外部のIPを確かめた後、接続のための2回目で内部のIPが返り、内部のサーバーにつながることと、DNSに聞くのを1回だけにして確かめたIPに接続する方法を、順に示した図](scene:ssrf-rebinding)

DNSの応答には、保存してよい時間（TTL）があります。攻撃者が[自分のDNS](topic:dns)でこれを短くすると、アプリが続けて2回名前を調べたときの応答を変えられます。この攻撃を、DNSリバインディングと呼びます。

![外部のサーバーが内部のURLへの302を返し、自動で移動するライブラリが確かめずに内部へ接続することと、自動の移動を止めて移動先も確かめる方法を示した図](scene:ssrf-redirect)

302のような応答で別のURLへ移動させることを、リダイレクトと呼びます。Pythonの `urllib` と `requests`、Node.jsの `fetch` は、初期設定でリダイレクト先へ自動で進みます。

### 確認の順番

![スキームとポート、名前解決、IPの範囲、接続、応答の順に確かめ、ふつうの画像のURLは最後まで通り、file、内部のIP、内部への302が、それぞれどこで止まるかを示した図](scene:ssrf-checks)

次は、図の2（`getaddrinfo`）から4（`create_connection`）を行う関数です。スキーム（`https` など）とポート、応答は、呼び出す側で確かめます。

```python
import ipaddress, socket, ssl

def open_checked(host):
    found = socket.getaddrinfo(
        host, 443, socket.AF_INET, socket.SOCK_STREAM)
    ip = ipaddress.ip_address(found[0][4][0])
    if not ip.is_global or ip.is_multicast:
        raise ValueError("許可しない接続先")

    raw = socket.create_connection(
        (str(ip), 443), timeout=5)
    context = ssl.create_default_context()
    return context.wrap_socket(
        raw, server_hostname=host)
```

返った接続を、HTTP用の `http.client` の `HTTPSConnection` の `sock` に入れて使うと、名前は調べ直されません。

IPアドレスに接続しても、`server_hostname` に元のホスト名を渡せば、本物のサーバーかを、[証明書](topic:tls)で確かめられます。

IPv4だけを使うのは、IPv6には、内部のIPv4アドレスを含む書き方があるためです。Python 3.13で試すと、10.0.3.8を含む `64:ff9b::a00:308` でも、`is_global` は真でした。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | Node.jsの、名前を調べる `lookup` で確かめているのに、`127.0.0.1` に接続する | URLのホスト名がIPアドレスだと、`lookup` は呼ばれない | ホスト名がIPアドレスのときは、その値を先に確かめる |
> | 接続に失敗した後、別のIPアドレスでつながる | 1つのホスト名に複数のIPアドレスがあり、2つ目を確かめていない | 接続する直前に、毎回確かめる。Goでは、[`net.Dialer` の `Control`](https://pkg.go.dev/net#Dialer) で行える |

## ネットワークでも止める

コードの確認には、漏れが残ることがあります。クラウドの自分専用のネットワーク（[VPC](topic:vpc)）や、それを区切ったサブネットでも、内部への通信を止めます。

![アプリが直接取りに行くと、確認の漏れで内部のサーバーのすべてに接続され、取得の処理を別のサブネットに分けて内部への通信を止めると、漏れがあっても届かないことを比べた図](scene:ssrf-network)

### メタデータを守る

![IMDSv1ではGETだけで認証情報が盗まれ、IMDSv2だけを許可するとトークンのないGETが401で断られ、URLしか変えられない攻撃ではトークンを受け取るPUTを送れないことを示した図](scene:ssrf-metadata)

設定は、EC2の[メタデータのオプション](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/configuring-IMDS-existing-instances.html)で変えます。Google CloudとAzureも、専用のヘッダー（[`Metadata-Flavor`](https://cloud.google.com/compute/docs/metadata/querying-metadata)、[`Metadata`](https://learn.microsoft.com/en-us/azure/virtual-machines/instance-metadata-service)）がないリクエストには答えません。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | セキュリティグループ（機器ごとの通信の許可）で禁止したのに、メタデータに届く | [メタデータへの通信は、制限の対象外](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-security-groups.html) | IMDSv2だけを許可する。使わないなら、メタデータを無効にする |
> | IMDSv2だけにすると、動かなくなる処理がある | IMDSv1を使う、AWSの古いライブラリが残っている | 監視サービスCloudWatchで、トークンなしの回数（[`MetadataNoToken`](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/instance-metadata-transition-to-version-2.html)）が0になってから切り替える |

## 応答をそのまま返さない

![エラーの文をそのまま出すと、閉じたポートとSSHのポートを攻撃者が見分けられることと、画面の文を1つにそろえて理由をログに残す方法、画像として読み込めたものだけを変換して返す方法を示した図](scene:ssrf-response)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 取り込んだHTMLの中のスクリプトが動く | 届いた内容を、自分のサイトの応答として返している（[XSS](topic:xss)） | 画像なら、画像として読み込めたものだけを変換して返す |
> | 1件の取得が、いつまでも終わらない | 上のコードの `timeout` は、1回の読み取りを待つ時間。少しずつ届く間は切れない | 全体の時間にも上限を付ける |
> | 社内のAPIのキーが、外部に送られる | 認証のヘッダーを付ける共通の処理で、利用者のURLに接続した | 利用者のURLには、認証情報を付けない処理を使う |

## 見つけて、確かめる

> 1. 外へ接続する処理を検索し、URL、ホスト名、パスに、入力や保存した値が入っていないかを追います。
> 2. PDFの作成や画像の変換など、中で通信するライブラリも確かめます。
> 3. 接続の処理を1つの関数にまとめ、次のテストを追加します。
>
> ```bash
> git grep -nE "requests\.|urlopen|httpx|fetch\(|axios|http\.Get"
> ```
>
> `create_connection` は、接続しようとしたIPアドレスを配列 `connected` に記録し、`Connected` 例外を投げる関数に置き換えています。名前を調べる関数は、テスト用ライブラリpytestの `monkeypatch` で、渡した値を順に返す `answers` に置き換えます。
>
> ```python
> def test_内部を指す名前には接続しない(
>         connected, monkeypatch):
>     monkeypatch.setattr(
>         socket, "getaddrinfo", answers("10.0.3.8"))
>     with pytest.raises(ValueError):
>         open_checked("img.example.com")
>     assert connected == []
>
> def test_確かめたIPに接続する(connected, monkeypatch):
>     monkeypatch.setattr(
>         socket, "getaddrinfo",
>         answers("20.0.0.10", "10.0.3.8"))
>     with pytest.raises(Connected):
>         open_checked("img.example.com")
>     assert connected == ["20.0.0.10"]
> ```

確認と接続で2回名前を調べるコードでは、2つ目のテストが失敗します。

### 攻撃されたおそれがあるとき

> 1. 該当する機能を止めます。サーバーの電源を切るなど、[記録を消す操作はしません](https://www.ipa.go.jp/security/sme/f55m8k0000001wpz-att/outline_guidance_incident.pdf)。
> 2. アプリのログと、通信のログ（VPCフローログなど）を、別の場所に保存します。[VPCフローログには、メタデータへの通信が残らない](https://docs.aws.amazon.com/vpc/latest/userguide/flow-logs-limitations.html)ため、記録がなくても、届いていないとは言えません。
> 3. メタデータに届いたおそれがあれば、サーバーに割り当てた権限（ロール）の[発行済みの認証情報を無効にします](https://docs.aws.amazon.com/IAM/latest/UserGuide/id_roles_use_revoke-sessions.html)。同じロールを使う、ほかの処理も止まります。
> 4. AWSの操作記録（CloudTrail）で、そのロールが行った操作を調べます。保管サービスS3のファイルの読み取りなどは、[初期設定では記録されません](https://docs.aws.amazon.com/awscloudtrail/latest/userguide/logging-data-events-with-cloudtrail.html)。
> 5. 接続されたおそれのある、内部のサーバーのパスワードやAPIキーを変えます。
