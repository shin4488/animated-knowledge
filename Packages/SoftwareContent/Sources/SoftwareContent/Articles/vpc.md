# VPCの経路と通信の許可

VPCは、AWSの中に作る自分専用のネットワークです。サーバーやデータベースを置く場所、通信の経路、許可の決め方、設備の障害への備えと、「つながらない」の調べ方までを扱います。

## VPCが解決すること

![すべての機器に外から通信が届く構成では、第三者がデータベースに接続を試せて、パスワードの推測や不具合を狙う攻撃が届き、VPCの中を外と直接つながる範囲とつながらない範囲に分けると、外から届くのがロードバランサーだけになることを比べた図](scene:vpc-overview)

VPCで決めることは、3つに分かれます。

| 決めること | 使うもの |
| --- | --- |
| 置く場所 | サブネット |
| 通る経路 | ルートテーブル（宛先ごとの送り先の表）、ゲートウェイ（外との出入口） |
| 通してよい相手 | セキュリティグループ（機器ごとの許可）、ネットワークACL（サブネットごとの許可） |

> | 避ける | すること |
> | --- | --- |
> | 手元のPCから使うために、データベースを外に公開する | [中継用のサーバー（踏み台）やVPN（暗号化した通信路）](https://docs.aws.amazon.com/vpc/latest/userguide/infrastructure-security.html)を通して接続する |

## アドレスの範囲を分ける

![範囲をCIDRという書き方で表すと、10.0.0.0/16は先頭の16ビット、/24は先頭の24ビットが同じ範囲で、VPCの範囲を重ならない/24のサブネットに切り分け、256個のうちAWSが予約している5個を除いた251個を機器に使えることを示した図](scene:vpc-cidr)

範囲は、VPCを作るときに決めます。書き方は、[CIDRの仕様](https://www.rfc-editor.org/rfc/rfc4632.html#section-3.1)にあります。

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 別のVPCと接続できない | [範囲が重なっている](https://docs.aws.amazon.com/vpc/latest/peering/invalid-peering-configurations.html) | 作る前に、会社の中で使っている範囲の一覧と照らし合わせる |
> | サーバーを増やせない | サブネットのアドレスを使い切った。最小の/28で使えるのは[11個](https://docs.aws.amazon.com/vpc/latest/userguide/subnet-sizing.html) | 増える台数を見込んで決める。VPCの範囲は、[後から大きさを変えられず](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-cidr-blocks.html)、追加だけできる |
>
> 2つの範囲が重なるかは、Pythonで確かめられます。`True` なら重なっています。
>
> ```bash
> python3 -c "
> from ipaddress import ip_network as n
> print(n('10.0.0.0/16').overlaps(n('10.0.128.0/20')))"
> ```

## 経路を決める

![宛先10.0.20.5は2つの行に当てはまり、書いた順番ではなく範囲の狭い行が選ばれること、外の宛先は0.0.0.0/0の行でNATゲートウェイに送られること、その行がなければ外に出られないこと、インターネットゲートウェイへの経路があるサブネットだけがパブリックサブネットになることを示した図](scene:vpc-route-table)

詳しくは、AWSの文書の[行の選び方](https://docs.aws.amazon.com/vpc/latest/userguide/route-tables-priority.html)と[サブネットの種類](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Internet_Gateway.html)にあります。

> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | 新しいサブネットだけ、外と通信できない | ルートテーブルを割り当てていないため、VPCに初めからある[メインルートテーブル](https://docs.aws.amazon.com/vpc/latest/userguide/subnet-route-tables.html)が使われている | 目的に合うルートテーブルを割り当てる |
> | VPC同士を接続したのに、通信できない | 経路が、片方のVPCにしかない | [両方のルートテーブル](https://docs.aws.amazon.com/vpc/latest/peering/vpc-peering-routing.html)に、相手の範囲を書く |

## インターネットにつなぐ

### 外からも届くようにする

![外とつなぐには、サブネットの経路と、インターネットで使えるパブリックIPアドレスの両方が要ることと、インターネットゲートウェイが、サーバーのプライベートIPアドレスとパブリックIPアドレスを書き換えて、中からの通信も外からの通信も通すことを示した図](scene:vpc-internet-gateway)

### 中から外へだけ出る

![プライベートサブネットのアプリがNATゲートウェイを通って外部のAPIを呼び、送信元と宛先が書き換えられて返事も戻り、外から始めた接続は届かないことを示した図](scene:vpc-nat)

| 比べる点 | インターネットゲートウェイ | NATゲートウェイ |
| --- | --- | --- |
| 外から始める接続 | 届く | 届かない |
| 機器のパブリックIPアドレス | 必要 | 不要 |

### 機器ごとに置く場所を決める

置く場所は、外からの接続を受けるか、外へ出るかで決めます。経路は、[必要なものだけ](https://docs.aws.amazon.com/vpc/latest/userguide/infrastructure-security.html)を書きます。

| 機器 | サブネット | VPCの外への経路 |
| --- | --- | --- |
| ロードバランサー | パブリック | インターネットゲートウェイ |
| アプリ、定期実行の処理 | プライベート | NATゲートウェイ |
| データベース | プライベート | なし |

> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | パブリックサブネットに置いたのに、外と通信できない | 機器に、[パブリックIPアドレス](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Internet_Gateway.html)がない | 割り当てる。外から呼ばれないなら、プライベートサブネットに移し、NATゲートウェイを使う |
> | NATゲートウェイを作ったのに、外に出られない | NATゲートウェイを、プライベートサブネットに置いている | [パブリックサブネット](https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateway-troubleshooting.html)に置き、アプリ側の経路をNATゲートウェイに向ける |
> | NATゲートウェイの料金が増える | 通るデータの量でも課金される。ファイルを保管するS3との通信も通っている | S3へ直接つなぐ[ゲートウェイエンドポイント](https://docs.aws.amazon.com/vpc/latest/privatelink/gateway-endpoints.html)を作り、NATゲートウェイを通さない |

## 通信を許可する

![ロードバランサー、アプリ、データベースにセキュリティグループを付け、データベースはアプリのグループを付けた機器からだけ受け付け、ロードバランサーからの接続は、経路があっても通さないことを示した図](scene:vpc-security-group)

作ったばかりのセキュリティグループは、[受信をすべて断り、送信をすべて許可](https://docs.aws.amazon.com/vpc/latest/userguide/security-group-rules.html)します。

### 返事の扱いの違い

![セキュリティグループは覚えた通信の返事を自動で通し、ネットワークACLは返事の許可がないと捨てるため、返事が使うポートの範囲も許可することを示した図](scene:vpc-return-traffic)

| 比べる点 | セキュリティグループ | ネットワークACL |
| --- | --- | --- |
| 付ける相手 | 機器 | サブネット。[出入りする通信だけ](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-network-acls.html)を調べる |
| 書けること | 許可だけ | 許可と拒否 |
| 判定 | すべての行を合わせる | 番号の小さい順で、最初に当てはまる行 |
| 返事 | 自動で通る | 別に許可する |

AWSは、[セキュリティグループを主に、ACLを補助に](https://docs.aws.amazon.com/vpc/latest/userguide/infrastructure-security.html)使うよう勧めています。初めからあるACLは、すべての通信を許可します。

> | 起きること | 原因 | 直し方 |
> | --- | --- | --- |
> | ACLを作り直したら、すべての接続がタイムアウトする | 返事の宛先になる[一時的なポート](https://docs.aws.amazon.com/vpc/latest/userguide/custom-network-acl.html#nacl-ephemeral-ports)を許可していない | 返事が出るサブネットでは送信、入るサブネットでは受信に、1024〜65535番の許可を足す |
> | 同じグループを付けた機器どうしで、通信できない | 同じグループというだけでは、[許可にならない](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/security-group-rules-reference.html) | 送信元にそのグループ自身を指定した許可を足す |
> | アプリを作り直すと、データベースにつながらない | 送信元を、作り直すと変わるIPアドレスで書いている | アプリのセキュリティグループを、送信元に指定する |
> | 許可を消したのに、続いている接続が切れない | [覚えている通信](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/security-group-connection-tracking.html)は、終わるまで通る | すぐに止めるときは、ACLで拒否する |

## 設備の障害に備える

![独立した設備の単位であるゾーンを2つ使い、同じ構成を置くと、片方が止まっても続けられ、NATゲートウェイが片方だけだと外部のAPIを呼べなくなり、ゾーンごとに置くと影響を受けないことを示した図](scene:vpc-multi-az)

> | 起きること | 原因 | 防ぎ方 |
> | --- | --- | --- |
> | 1つのゾーンの障害で、全体が止まる | データベースかNATゲートウェイが、1つのゾーンにしかない | 通り道にある機器を書き出し、[ゾーンごとに置く](https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateway-basics.html)。NATゲートウェイは、複数のゾーンに自動で広がる[リージョン（ゾーンをまとめた地域）単位のもの](https://docs.aws.amazon.com/vpc/latest/userguide/nat-gateways-regional.html)も選べる |
> | ロードバランサーを作るときに、2つ目のサブネットを求められる | HTTP用のApplication Load Balancerには、[2つ以上のゾーンのサブネット](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/application-load-balancers.html#subnets-load-balancer)が要る | サブネットは、初めから役割ごとに2つのゾーンに作る |

## つながらないときに調べる

![Connection refusedなら宛先のプログラムとポートを、タイムアウトなら途中の経路と許可を調べること、アプリからデータベースまでに、セキュリティグループ、ルートテーブル、ネットワークACLの設定を通り、返事も経路とACLを通り、どこで止まってもアプリはタイムアウトになることを示した図](scene:vpc-checkpoints)

エラーの違いは[TCP](topic:tcp)で扱います。[タイムアウトの調べ方](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/TroubleshootingInstancesConnecting.html#TroubleshootingInstancesConnectionTimeout)は、AWSの文書にもあります。

> 1. 接続する側のサーバーで、ホスト名から得たIPアドレスが正しいかを確かめます（[DNS](topic:dns)）。
> 2. 宛先のセキュリティグループに受信の許可が、接続する側に送信の許可があるかを見ます。
> 3. 両方のサブネットのルートテーブルに、相手への経路があるかを見ます。
> 4. ネットワークACLが、行きと返事の両方を許可しているかを見ます。
> 5. まだ分からなければ、[Reachability Analyzer](https://docs.aws.amazon.com/vpc/latest/reachability/what-is-reachability-analyzer.html)で、止めている設定を探します。実際の通信は送らず、設定だけを調べます。
>
> | 避ける | すること |
> | --- | --- |
> | `ping` に返事がないので、つながらないと判断する。`ping` には、[別の許可](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/TroubleshootingInstancesConnecting.html#troubleshoot-instance-ping)が要る | 使うポートに、`nc -vz ホスト ポート` で接続を試す |
> | つながるまで、すべての送信元に許可を広げる | 止まっている設定を特定し、必要な送信元とポートだけを足す |

### 記録から調べる

VPCフローログ（通信の記録）は、先に有効にしておきます。

![フローログの1件を、記録した機器、送信元と宛先、ポート、量と時刻、結果に分け、172.31.9.69から172.31.9.12の3389番への通信が拒否されたことを読み取る図](scene:vpc-flow-log)

図は、1行で書かれる[AWSの文書の例](https://docs.aws.amazon.com/vpc/latest/userguide/flow-logs-records-examples.html)を、項目に分けたものです。AWSのDNSサーバーへの問い合わせなど、[記録されない通信](https://docs.aws.amazon.com/vpc/latest/userguide/flow-logs-limitations.html)もあります。

> | 宛先の機器の記録 | 分かること |
> | --- | --- |
> | 受信がREJECT | 受信の許可がない。セキュリティグループとACLを見る |
> | 受信がACCEPT、返事がREJECT | ACLが、返事を許可していない |
> | 受信も返事もACCEPT | この機器の許可では止まっていない。アプリや、返事の経路を見る |
> | 記録がない | 手前で止まっている可能性がある。送信側の許可と経路を見る |
