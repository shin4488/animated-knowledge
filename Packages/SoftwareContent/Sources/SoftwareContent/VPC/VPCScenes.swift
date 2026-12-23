import KnowledgeUI
import SwiftUI

/// VPC の記事に差し込むアニメーション。動作は AWS の公式文書に基づく。IP アドレスは、説明のための例
enum VPCScenes {
    static let all: [KnowledgeScene] = [
        overview.scene(id: "vpc-overview"),
        cidr.scene(id: "vpc-cidr"),
        routeTable.scene(id: "vpc-route-table"),
        internetGateway.scene(id: "vpc-internet-gateway"),
        nat.scene(id: "vpc-nat"),
        securityGroup.scene(id: "vpc-security-group"),
        returnTraffic.scene(id: "vpc-return-traffic"),
        multiAZ.scene(id: "vpc-multi-az"),
        checkpoints.scene(id: "vpc-checkpoints"),
        flowLog.scene(id: "vpc-flow-log"),
    ]

    private static let overview = RegionDiagram(
        regions: [
            .init(title: "VPC", x: 0, width: 1, y: 40, height: 232, steps: 1 ... 3),
            .init(title: "パブリックサブネット", x: 0.03, width: 0.94, y: 62, height: 60, steps: 1 ... 3),
            .init(title: "プライベートサブネット", x: 0.03, width: 0.94, y: 132, height: 60, steps: 1 ... 3),
            .init(title: "プライベートサブネット", x: 0.03, width: 0.94, y: 202, height: 60, steps: 1 ... 3),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "user", text: "利用者", x: 0.36, width: 0.28, y: 0),
                .init(id: "stranger", text: "第三者", x: 0.72, width: 0.28, y: 0),
                .init(id: "balancer", text: "", x: 0.3, width: 0.4, y: 88),
                .init(id: "app", text: "アプリ", x: 0.36, width: 0.28, y: 158),
                .init(id: "database", text: "データベース", x: 0.6, width: 0.34, y: 228),
            ],
            steps: [
                .init(caption: "アプリもデータベースも、インターネットから直接届く場所に置きました。第三者が、データベースへの接続を試せます。", events: [
                    .link(from: "user", to: "app", .request),
                    .link(from: "app", to: "database", .request),
                    .link(from: "stranger", to: "database", .failure),
                    .mark(["database"], .failure),
                ]),
                .init(caption: "VPCは、AWSの中に作る、自分専用のネットワークです。サブネットという範囲に分け、機器を置く場所を決めます。", events: [
                    .text("balancer", "ロードバランサー"),
                    .mark(["balancer"], .request),
                    .mark(["app", "database"], .request),
                ], startsNewPage: true),
                .init(caption: "外から届くのは、ロードバランサーだけにします。アプリとデータベースは、VPCの中からだけ呼べます。", events: [
                    .link(from: "user", to: "balancer", .request),
                    .link(from: "balancer", to: "app", .request),
                    .link(from: "app", to: "database", .request),
                ]),
                .init(caption: "第三者がデータベースに接続しようとしても、外から届く経路がないため、始められません。", events: [
                    .link(from: "stranger", to: "database", .failure, isBlocked: true),
                    .mark(["database"], .response),
                ]),
            ]
        )
    )

    private static let cidr: BlockDiagram = {
        let subnets = [("10.0.0.0/24", "ロードバランサー"), ("10.0.10.0/24", "アプリ"), ("10.0.20.0/24", "データベース")]
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "VPC全体 10.0.0.0/16", x: 0, width: 1, y: 0, style: .label),
            ] + ["10", "0", "0〜255", "0〜255"].enumerated().map { index, text in
                .init(id: "part\(index)", text: text, x: Double(index) * 0.26, width: 0.22, y: 28)
            } + [
                .init(id: "fixed", text: "同じ部分 16ビット", x: 0, width: 0.48, y: 56, style: .label),
                .init(id: "free", text: "自由な部分", x: 0.52, width: 0.48, y: 56, style: .label),
                .init(id: "subnetTitle", text: "", x: 0, width: 1, y: 100, style: .label),
            ] + subnets.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 126 + CGFloat(index) * 32
                return [
                    .init(id: "range\(index)", text: "", x: 0, width: 0.46, y: y),
                    .init(id: "use\(index)", text: "", x: 0.5, width: 0.5, y: y, style: .label),
                ]
            },
            steps: [
                .init(caption: "10.0.0.0/16は、先頭の16ビット、つまり「10.0」が同じアドレスの集まりです。65,536個のアドレスがあります。", events: [
                    .mark(["part0", "part1", "fixed"], .request),
                    .mark(["part2", "part3", "free"], .response),
                ]),
                .init(caption: "/24では、先頭の24ビットが同じになります。数字が大きいほど範囲は狭く、/24は256個です。", events: [
                    .text("title", "サブネット 10.0.10.0/24"),
                    .text("part2", "10"), .mark(["part2"], .request),
                    .text("fixed", "同じ部分 24ビット"),
                    .mark(["free"], .response),
                ]),
                .init(caption: "VPCの範囲を、重ならないように切り分けてサブネットにします。役割ごとに分けると、経路と許可を別々に決められます。", events:
                    [.text("subnetTitle", "VPCの中のサブネット")] + subnets.indices.flatMap { index -> [BlockDiagram.Event] in
                        [.text("range\(index)", subnets[index].0), .text("use\(index)", subnets[index].1), .mark(["range\(index)"], .request)]
                    }, secondsPerEvent: 0.35),
                .init(caption: "各サブネットの先頭4個と最後の1個は、AWSが使います。/24で機器に割り当てられるのは、251個です。", events: [
                    .text("subnetTitle", "使えるのは 256 − 5 = 251個"),
                    .mark(["subnetTitle"], .note),
                ]),
            ]
        )
    }()

    private static let routeTable: BlockDiagram = {
        let rows = [("10.0.0.0/16", "VPCの中"), ("172.31.0.0/16", "別のVPC"), ("0.0.0.0/0", "NATゲートウェイ")]
        func range(_ index: Int) -> String { "range\(index)" }
        func target(_ index: Int) -> String { "target\(index)" }
        return BlockDiagram(
            blocks: [
                .init(id: "packet", text: "", x: 0.02, width: 0.44, y: 0),
                .init(id: "result", text: "", x: 0.5, width: 0.5, y: 0, style: .label),
                .init(id: "rangeName", text: "宛先の範囲", x: 0, width: 0.48, y: 56, style: .label),
                .init(id: "targetName", text: "送り先", x: 0.54, width: 0.46, y: 56, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 84 + CGFloat(index) * 34
                return [
                    .init(id: range(index), text: rows[index].0, x: 0, width: 0.48, y: y),
                    .init(id: target(index), text: rows[index].1, x: 0.54, width: 0.46, y: y),
                ]
            },
            steps: [
                .init(caption: "ルートテーブルは、宛先の範囲と送り先を並べた表です。サブネットから出る通信は、この表で送り先が決まります。", events:
                    rows.indices.map { .mark([range($0), target($0)], .request) }),
                .init(caption: "10.0.20.5は、1行目と3行目の両方に当てはまります。範囲がより狭い1行目が選ばれ、VPCの中に届きます。", events: [
                    .text("packet", "10.0.20.5"), .mark(["packet"], .request),
                    .mark([range(0)], .note), .mark([range(2)], .note),
                    .mark([range(0), target(0)], .response),
                    .text("result", "狭いほうを選ぶ"), .mark(["result"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.6),
                .init(caption: "203.0.113.9は、すべてのアドレスを表す3行目だけに当てはまります。NATゲートウェイに送られます。", events: [
                    .text("packet", "203.0.113.9"), .mark(["packet"], .request),
                    .mark([range(2), target(2)], .response),
                    .text("result", "3行目だけが一致"), .mark(["result"], .response),
                ], startsNewPage: true),
                .init(caption: "3行目がなければ、当てはまる行がなく、どこにも送れません。このサブネットからは、インターネットに出られません。", events: [
                    .text("packet", "203.0.113.9"), .mark(["packet"], .request),
                    .text(range(2), ""), .text(target(2), ""),
                    .text("result", "送り先がない"), .mark(["packet", "result"], .failure),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let internetGateway = SequenceDiagram(
        participants: ["サーバー\n10.0.0.8", "インターネット\nゲートウェイ", "外部のPC"],
        steps: [
            .init(caption: "サーバーが持つのは、VPCの中だけで使えるプライベートIPアドレスです。外とつなぐには、パブリックIPアドレスも割り当てます。", events: [
                .note(at: 1, "10.0.0.8 = 203.0.113.8"),
            ]),
            .init(caption: "外へ出るとき、インターネットゲートウェイが、送信元をパブリックIPアドレスに書き換えます。", events: [
                .message(from: 0, to: 1, "送信元", detail: "10.0.0.8", tone: .request),
                .message(from: 1, to: 2, "送信元", detail: "203.0.113.8", tone: .request),
            ]),
            .init(caption: "外から始めた通信は、宛先が書き換えられて届きます。外からも届くため、受け付ける通信を絞る必要があります。", events: [
                .message(from: 2, to: 1, "宛先", detail: "203.0.113.8", tone: .note),
                .message(from: 1, to: 0, "宛先", detail: "10.0.0.8", tone: .note),
            ]),
        ]
    )

    private static let nat = RegionDiagram(
        regions: [
            .init(title: "VPC", x: 0, width: 1, y: 40, height: 214),
            .init(title: "パブリックサブネット", x: 0.03, width: 0.94, y: 104, height: 62),
            .init(title: "プライベートサブネット", x: 0.03, width: 0.94, y: 180, height: 62),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "outside", text: "外部のAPI", x: 0.31, width: 0.38, y: 0),
                .init(id: "gateway", text: "インターネットゲートウェイ", x: 0.2, width: 0.6, y: 56),
                .init(id: "nat", text: "NATゲートウェイ", x: 0.29, width: 0.42, y: 132),
                .init(id: "app", text: "アプリ", x: 0.31, width: 0.38, y: 208),
            ],
            steps: [
                .init(caption: "プライベートサブネットのアプリが外部のAPIを呼ぶときは、パブリックサブネットに置いたNATゲートウェイを通します。", events: [
                    .link(from: "app", to: "nat", .request),
                    .mark(["nat"], .note),
                    .link(from: "nat", to: "gateway", .request),
                    .link(from: "gateway", to: "outside", .request),
                ]),
                .init(caption: "NATゲートウェイは、送信元を自分のアドレスに書き換えて送ります。返事が来ると、宛先をアプリのアドレスに戻して届けます。", events: [
                    .link(from: "outside", to: "gateway", .response),
                    .link(from: "gateway", to: "nat", .response),
                    .mark(["nat"], .note),
                    .link(from: "nat", to: "app", .response),
                ], startsNewPage: true),
                .init(caption: "NATゲートウェイは、外から始めた接続を通しません。アプリは外へ出られ、外からは入れない状態になります。", events: [
                    .text("outside", "第三者"),
                    .link(from: "outside", to: "gateway", .failure),
                    .link(from: "gateway", to: "nat", .failure, isBlocked: true),
                    .mark(["app"], .response),
                ], startsNewPage: true),
            ]
        )
    )

    private static let securityGroup = RegionDiagram(
        regions: [
            .init(title: "SG-LB", x: 0, width: 0.3, y: 0, height: 178),
            .init(title: "SG-アプリ", x: 0.35, width: 0.3, y: 0, height: 178),
            .init(title: "SG-DB", x: 0.7, width: 0.3, y: 0, height: 178),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "balancer", text: "LB", x: 0.05, width: 0.2, y: 55),
                .init(id: "app1", text: "アプリ1", x: 0.39, width: 0.22, y: 26),
                .init(id: "app2", text: "", x: 0.39, width: 0.22, y: 84),
                .init(id: "database", text: "DB", x: 0.75, width: 0.2, y: 55),
                .init(id: "databaseBorder", text: "", x: 0.64, width: 0.02, y: 55),
                .init(id: "balancerPort", text: "443番", x: 0, width: 0.3, y: 122, style: .label),
                .init(id: "appPort", text: "8080番", x: 0.35, width: 0.3, y: 122, style: .label),
                .init(id: "databasePort", text: "5432番", x: 0.7, width: 0.3, y: 122, style: .label),
                .init(id: "balancerSource", text: "すべてから", x: 0, width: 0.3, y: 146, style: .label),
                .init(id: "appSource", text: "SG-LBから", x: 0.35, width: 0.3, y: 146, style: .label),
                .init(id: "databaseSource", text: "SG-アプリから", x: 0.7, width: 0.3, y: 146, style: .label),
            ],
            steps: [
                .init(caption: "セキュリティグループ（SG）は、機器に付ける許可の一覧です。受け付けるポートと送信元を書き、ほかは通しません。", events: [
                    .mark(["balancerPort", "balancerSource"], .request),
                    .mark(["appPort", "appSource"], .request),
                    .mark(["databasePort", "databaseSource"], .request),
                ]),
                .init(caption: "送信元には、別のSGを指定できます。DBは「SG-アプリ」を付けた機器からだけ、5432番で受け付けます。", events: [
                    .link(from: "balancer", to: "app1", .request),
                    .link(from: "app1", to: "database", .request),
                    .mark(["database"], .response),
                ]),
                .init(caption: "アプリを増やしたときは、同じSGを付けます。IPアドレスが違っても、DB側の設定を変えずにつながります。", events: [
                    .text("app2", "アプリ2"), .mark(["app2"], .note),
                    .link(from: "balancer", to: "app2", .request),
                    .link(from: "app2", to: "database", .request),
                ]),
                .init(caption: "ロードバランサー（LB）からDBへ直接つなごうとしても、許可に書かれていないため、通りません。", events: [
                    .text("app2", "アプリ2"),
                    .link(from: "balancer", to: "databaseBorder", .request),
                    .link(from: "databaseBorder", to: "database", .failure, isBlocked: true),
                    .mark(["databaseSource"], .failure),
                ], startsNewPage: true),
            ]
        )
    )

    private static let returnTraffic = SequenceDiagram(
        participants: ["アプリ\n40000番", "許可の確認", "データベース\n5432番"],
        steps: [
            .init(caption: "セキュリティグループは、許可した通信を覚えています。返事のための許可を書かなくても、自動で通ります。", events: [
                .marker("セキュリティグループ"),
                .message(from: 0, to: 2, "5432番へ", tone: .request),
                .note(at: 1, "通信を覚える", tone: .response),
                .message(from: 2, to: 0, "40000番へ返事", tone: .response),
            ]),
            .init(caption: "ネットワークACLは覚えません。返事も新しい通信として調べるため、許可がないと捨てられ、アプリはタイムアウトします。", events: [
                .marker("ネットワークACL"),
                .message(from: 0, to: 2, "5432番へ", tone: .request),
                .message(from: 2, to: 0, "40000番へ返事", tone: .response, isLost: true),
                .note(at: 0, "timed out", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "返事の宛先は、接続した側が一時的に選んだポートです。その範囲への通信も許可すると、返事が届きます。", events: [
                .note(at: 1, "1024〜65535番を許可"),
                .message(from: 2, to: 0, "40000番へ返事", tone: .response),
            ]),
        ]
    )

    private static let multiAZ: RegionDiagram = {
        func zone(_ title: String, x: Double, tones: [Int: DiagramTone] = [:]) -> [RegionDiagram.Region] {
            [
                .init(title: title, x: x, width: 0.47, y: 38, height: 182, tones: tones),
                .init(title: "パブリック", x: x + 0.02, width: 0.43, y: 62, height: 64),
                .init(title: "プライベート", x: x + 0.02, width: 0.43, y: 142, height: 68, isTitleAtBottom: true),
            ]
        }
        return RegionDiagram(
            regions: zone("ゾーンA", x: 0, tones: [1: .failure, 2: .failure]) + zone("ゾーンC", x: 0.53),
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "outside", text: "利用者", x: 0.35, width: 0.3, y: 0),
                    .init(id: "balancerA", text: "LB", x: 0.04, width: 0.16, y: 92),
                    .init(id: "natA", text: "NAT", x: 0.25, width: 0.18, y: 92),
                    .init(id: "natC", text: "", x: 0.57, width: 0.18, y: 92),
                    .init(id: "balancerC", text: "LB", x: 0.8, width: 0.16, y: 92),
                    .init(id: "appA", text: "アプリ", x: 0.1, width: 0.27, y: 154),
                    .init(id: "appC", text: "アプリ", x: 0.63, width: 0.27, y: 154),
                ],
                steps: [
                    .init(caption: "アベイラビリティーゾーンは、互いに切り離された設備です。サブネットは、必ず1つのゾーンに属します。", events: [
                        .link(from: "outside", to: "balancerA", .request), .link(from: "balancerA", to: "appA", .request),
                        .link(from: "outside", to: "balancerC", .request), .link(from: "balancerC", to: "appC", .request),
                    ]),
                    .init(caption: "2つのゾーンに同じ役割の機器を置くと、ゾーンAが止まっても、ゾーンCで受け付けを続けられます。", events: [
                        .mark(["balancerA", "natA", "appA"], .failure),
                        .link(from: "outside", to: "balancerC", .request), .link(from: "balancerC", to: "appC", .request),
                        .mark(["balancerC", "appC"], .response),
                    ], startsNewPage: true),
                    .init(caption: "NATゲートウェイがゾーンAにしかないと、ゾーンCのアプリも外部のAPIを呼べなくなります。", events: [
                        .mark(["balancerA", "natA", "appA"], .failure),
                        .link(from: "appC", to: "natA", .failure, isBlocked: true),
                        .mark(["appC"], .failure),
                    ], startsNewPage: true),
                    .init(caption: "NATゲートウェイもゾーンごとに置き、同じゾーンのものを通すと、もう片方のゾーンの影響を受けません。", events: [
                        .text("natC", "NAT"), .mark(["natA", "natC"], .response),
                        .link(from: "appA", to: "natA", .request),
                        .link(from: "appC", to: "natC", .request),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let checkpoints = BlockDiagram(
        blocks: [
            .init(id: "app", text: "アプリ", x: 0.3, width: 0.4, y: 0),
            .init(id: "appGroup", text: "アプリのSG", x: 0, width: 0.44, y: 50),
            .init(id: "route", text: "ルートテーブル", x: 0, width: 0.44, y: 96),
            .init(id: "acl", text: "ネットワークACL", x: 0, width: 0.44, y: 142),
            .init(id: "databaseGroup", text: "データベースのSG", x: 0, width: 0.44, y: 188),
            .init(id: "database", text: "データベース", x: 0.3, width: 0.4, y: 238),
            .init(id: "returnACL", text: "ネットワークACL", x: 0.56, width: 0.44, y: 142),
            .init(id: "returnRoute", text: "ルートテーブル", x: 0.56, width: 0.44, y: 96),
        ],
        steps: [
            .init(caption: "行きの通信は、送信の許可、経路、サブネットの出入りの許可、受信の許可が、すべてそろうと届きます。", events: [
                .link(from: "app", to: "appGroup", .request),
                .link(from: "appGroup", to: "route", .request),
                .link(from: "route", to: "acl", .request),
                .link(from: "acl", to: "databaseGroup", .request),
                .link(from: "databaseGroup", to: "database", .request),
            ], secondsPerEvent: 0.6),
            .init(caption: "返事も、経路とACLを通ります。セキュリティグループ（SG）は、許可した通信の返事なら通します。", events: [
                .link(from: "database", to: "returnACL", .response),
                .link(from: "returnACL", to: "returnRoute", .response),
                .link(from: "returnRoute", to: "app", .response),
            ]),
            .init(caption: "どこで止まっても、アプリには返事が来ず、タイムアウトします。1つずつ確かめて、止まっている設定を探します。", events: [
                .link(from: "app", to: "appGroup", .request),
                .link(from: "appGroup", to: "route", .request),
                .link(from: "route", to: "acl", .request),
                .link(from: "acl", to: "databaseGroup", .failure, isBlocked: true),
                .mark(["databaseGroup"], .failure),
                .text("app", "timed out"), .mark(["app"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.5),
        ]
    )

    private static let flowLog = MessageDiagram(
        messages: [
            .init(title: "フローログの1件（項目ごとに改行）", parts: [
                .init(name: "記録した機器", lines: ["2 123456789010", "eni-1235b8ca123456789"], color: .gray),
                .init(name: "送信元と宛先", lines: ["172.31.9.69", "172.31.9.12"], color: .blue),
                .init(name: "ポートとプロトコル", lines: ["49761 3389 6"], color: .purple),
                .init(name: "量と時刻", lines: ["20 4249", "1418530010 1418530070"], color: .gray),
                .init(name: "結果", lines: ["REJECT OK"], color: .red),
            ]),
        ],
        steps: [
            .init(caption: "フローログは、機器のネットワークインターフェイスを通った通信の記録です。3行目が送信元、4行目が宛先のIPアドレスです。", message: 0, parts: [0, 1]),
            .init(caption: "送信元のポート49761から、宛先のポート3389への通信です。6はTCPを表します。続きは、パケットの数、バイト数、時刻です。", message: 0, parts: [2, 3]),
            .init(caption: "REJECTは、セキュリティグループかACLなどで拒否されたことを示します。通った通信は、ACCEPTになります。", message: 0, parts: [4]),
        ]
    )
}
