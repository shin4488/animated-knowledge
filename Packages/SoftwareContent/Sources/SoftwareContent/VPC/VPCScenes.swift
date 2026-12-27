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
            .init(title: "VPC（自分専用のネットワーク）", x: 0, width: 1, y: 62, height: 246, steps: 1 ... 3),
            .init(title: "パブリックサブネット", x: 0.02, width: 0.96, y: 84, height: 72, steps: 1 ... 3),
            .init(title: "プライベートサブネット", x: 0.02, width: 0.96, y: 162, height: 66, steps: 1 ... 3),
            .init(title: "プライベートサブネット", x: 0.02, width: 0.96, y: 234, height: 66, steps: 1 ... 3),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "すべてを、外から届く場所に置いた場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "user", text: "利用者", x: 0.36, width: 0.28, y: 26),
                .init(id: "stranger", text: "第三者", x: 0.7, width: 0.28, y: 26),
                .init(id: "publicNote", text: "", x: 0.03, width: 0.25, y: 108, style: .label, lines: 2),
                .init(id: "balancer", text: "", x: 0.3, width: 0.4, y: 108, lines: 2),
                .init(id: "appNote", text: "", x: 0.03, width: 0.25, y: 184, style: .label, lines: 2),
                .init(id: "app", text: "アプリ", x: 0.36, width: 0.28, y: 194),
                .init(id: "databaseNote", text: "", x: 0.03, width: 0.25, y: 256, style: .label, lines: 2),
                .init(id: "database", text: "データベース", x: 0.6, width: 0.34, y: 266),
                .init(id: "result", text: "", x: 0, width: 1, y: 314, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "データベースも、外から直接届いてしまいます。", events: [
                    .link(from: "user", to: "app", .request, label: "使う"),
                    .link(from: "app", to: "database", .request),
                    .together([.link(from: "stranger", to: "database", .failure, label: "接続を試す"), .mark(["database"], .failure)]),
                    .text("result", "だれでもデータベースに接続を試せる\n→ パスワードの推測や、不具合を狙う攻撃が届く", .failure),
                ]),
                .init(caption: "外から届いてよい機器だけを、分けて置きます。", events: [
                    .text("title", "VPCで、外から届く機器を絞った場合"),
                    .text("publicNote", "外と直接\nつながる"),
                    .text("balancer", "ロードバランサー\n通信を振り分ける", .request),
                    .together([.text("appNote", "外と直接\nつながらない", .waiting), .text("databaseNote", "外と直接\nつながらない", .waiting)]),
                    .mark(["app", "database"], .request),
                    .text("result", "サブネット：VPCの中を分けた範囲\n外と直接つなぐかを、範囲ごとに決める", .request),
                ], startsNewPage: true),
                .init(caption: "利用者の通信は、順に中へ渡ります。", events: [
                    .link(from: "user", to: "balancer", .request),
                    .link(from: "balancer", to: "app", .request),
                    .link(from: "app", to: "database", .request),
                    .text("result", "外から届くのは、ロードバランサーだけ\nほかは、VPCの中からだけ呼べる", .request),
                ]),
                .init(caption: "データベースは、外から接続できません。", events: [
                    .together([.link(from: "stranger", to: "database", .failure, isBlocked: true), .mark(["database"], .response)]),
                    .text("result", "データベースには、\n外から届く経路がない", .response),
                ]),
            ]
        )
    )

    private static let cidr: RegionDiagram = {
        let numbers = ["10", "0", "0〜255", "0〜255"]
        let subnets = [("10.0.0.0/24", "ロードバランサー用"), ("10.0.10.0/24", "アプリ用"), ("10.0.20.0/24", "データベース用")]
        let addresses: [(text: String, x: Double, width: Double, tone: DiagramTone)] = [
            ("0", 0, 0.1, .note), ("1", 0.11, 0.1, .note), ("2", 0.22, 0.1, .note), ("3", 0.33, 0.1, .note),
            ("4 〜 254", 0.45, 0.37, .response), ("255", 0.84, 0.16, .note),
        ]
        func numberTexts() -> [BlockDiagram.Event] { [.text("unit", "数字1つが、8ビット")] + numbers.indices.map { .text("part\($0)", numbers[$0]) } }
        return RegionDiagram(
            regions: [.init(title: "VPC 10.0.0.0/16", x: 0, width: 1, y: 28, height: 130, steps: 2 ... 2)],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "unit", text: "", x: 0, width: 1, y: 24, style: .label),
                    .init(id: "same16", text: "", x: 0, width: 0.48, y: 84, style: .note, lines: 2),
                    .init(id: "free16", text: "", x: 0.52, width: 0.48, y: 84, style: .note, lines: 2),
                    .init(id: "same24", text: "", x: 0, width: 0.74, y: 84, style: .note, lines: 2),
                    .init(id: "free24", text: "", x: 0.78, width: 0.22, y: 84, style: .note, lines: 2),
                    .init(id: "narrow", text: "", x: 0, width: 1, y: 134, style: .note),
                    .init(id: "firstNote", text: "", x: 0, width: 0.43, y: 84, style: .note, lines: 2),
                    .init(id: "middleNote", text: "", x: 0.45, width: 0.37, y: 84, style: .note, lines: 2),
                    .init(id: "lastNote", text: "", x: 0.84, width: 0.16, y: 84, style: .note, lines: 2),
                    .init(id: "result", text: "", x: 0, width: 1, y: 166, style: .note, lines: 2),
                ] + numbers.indices.map { .init(id: "part\($0)", text: "", x: Double($0) * 0.26, width: 0.22, y: 52) }
                    + subnets.indices.flatMap { index -> [BlockDiagram.Block] in
                        let y = 54 + CGFloat(index) * 33
                        return [
                            .init(id: "range\(index)", text: "", x: 0.03, width: 0.42, y: y),
                            .init(id: "use\(index)", text: "", x: 0.48, width: 0.48, y: y, style: .label),
                        ]
                    }
                    + addresses.indices.map { .init(id: "address\($0)", text: "", x: addresses[$0].x, width: addresses[$0].width, y: 52) },
                steps: [
                    .init(caption: "/16は、先頭の16ビットが同じ範囲です。", events:
                        [.text("title", "VPCで使うIPアドレスの範囲：10.0.0.0/16")] + numberTexts() + [
                            .together([.mark(["part0", "part1"], .request), .text("same16", "先頭の16ビットが\nいつも同じ", .request)]),
                            .together([.mark(["part2", "part3"], .response), .text("free16", "どの数字でもよい\nアドレスは65,536個", .response)]),
                            .text("narrow", "「/16」を付けて範囲を表す書き方が、CIDR", .note),
                        ], startsNewPage: true),
                    .init(caption: "/24は、先頭の24ビットが同じ範囲です。", events:
                        [.text("title", "サブネットの範囲：10.0.10.0/24")] + numberTexts() + [
                            .mark(["part0", "part1"], .request),
                            .together([.text("part2", "10", .request), .text("same24", "先頭の24ビットが\nいつも同じ", .request)]),
                            .together([.mark(["part3"], .response), .text("free24", "自由\n→ 256個", .response)]),
                            .text("narrow", "「/」の後の数字が大きいほど、範囲は狭い", .note),
                        ], startsNewPage: true),
                    .init(caption: "VPCの範囲を、切り分けてサブネットにします。", events:
                        [.text("title", "重ならないように、役割ごとに分ける")] + subnets.indices.map { index in
                            .together([.text("range\(index)", subnets[index].0, .request), .text("use\(index)", subnets[index].1)])
                        } + [.text("result", "分けておくと、通る経路と許可を\nサブネットごとに決められる", .response)], startsNewPage: true),
                    .init(caption: "256個のうち、5個はAWSが予約しています。", events:
                        [.text("title", "10.0.10.0/24 のうち、機器に使える数"), .text("unit", "4つ目の数字")] + addresses.indices.map { .text("address\($0)", addresses[$0].text) } + [
                            .together([.mark(["address0", "address1", "address2", "address3"], .note), .text("firstNote", "先頭の4個は\nAWSが予約", .note)]),
                            .together([.mark(["address5"], .note), .text("lastNote", "AWSが\n予約", .note)]),
                            .together([.mark(["address4"], .response), .text("middleNote", "機器に使える\n251個", .response)]),
                            .text("narrow", "256 − 5 ＝ 251個", .response),
                        ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let routeTable: BlockDiagram = {
        let rows = [
            ("0.0.0.0/0", "すべての宛先", "NAT\nゲートウェイ"), ("172.31.0.0/16", "172.31. で始まる", "別のVPC"),
            ("10.0.0.0/16", "10.0. で始まる", "VPCの中"),
        ]
        let kinds: [(route: String, target: String, kind: String, tone: DiagramTone)] = [
            ("0.0.0.0/0\nすべての宛先", "インターネット\nゲートウェイ", "パブリック\nサブネット", .request),
            ("0.0.0.0/0\nすべての宛先", "NAT\nゲートウェイ", "プライベート\nサブネット", .response),
            ("0.0.0.0/0 の\n行がない", "インターネット\nには出ない", "プライベート\nサブネット", .response),
        ]
        func y(_ index: Int) -> CGFloat { 58 + CGFloat(index) * 46 }
        func match(_ index: Int, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.link(from: "packet", to: "range\(index)", tone), .mark(["range\(index)"], tone)])
        }
        func send(_ index: Int) -> BlockDiagram.Event {
            .together([.link(from: "range\(index)", to: "target\(index)", .response), .mark(["range\(index)", "target\(index)"], .response)])
        }
        let subnetRoutes: [BlockDiagram.Event] = kinds.indices.flatMap { index -> [BlockDiagram.Event] in
            [.text("range\(index)", ""), .text("target\(index)", ""), .text("route\(index)", kinds[index].route)]
        }
        let subnetKinds: [BlockDiagram.Event] = kinds.indices.flatMap { index -> [BlockDiagram.Event] in
            let (_, target, kind, tone) = kinds[index]
            return [
                .together([.link(from: "route\(index)", to: "exit\(index)", tone), .text("exit\(index)", target, tone)]),
                .together([.link(from: "exit\(index)", to: "kind\(index)", tone), .text("kind\(index)", kind, tone)]),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "ルートテーブル：宛先ごとの送り先の表", x: 0, width: 1, y: 0, style: .label),
                .init(id: "packetHead", text: "出る通信", x: 0, width: 0.26, y: 30, style: .label),
                .init(id: "rangeHead", text: "宛先の範囲", x: 0.34, width: 0.33, y: 30, style: .label),
                .init(id: "targetHead", text: "送り先", x: 0.74, width: 0.26, y: 30, style: .label),
                .init(id: "packet", text: "サブネットの\n機器から", x: 0, width: 0.25, y: y(1), lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: y(3) + 4, style: .note, lines: 2),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "range\(index)", text: "\(rows[index].0)\n\(rows[index].1)", x: 0.34, width: 0.33, y: y(index), lines: 2),
                    .init(id: "target\(index)", text: rows[index].2, x: 0.74, width: 0.26, y: y(index), lines: 2),
                    .init(id: "route\(index)", text: "", x: 0, width: 0.29, y: y(index), lines: 2),
                    .init(id: "exit\(index)", text: "", x: 0.35, width: 0.29, y: y(index), lines: 2),
                    .init(id: "kind\(index)", text: "", x: 0.71, width: 0.29, y: y(index), lines: 2),
                ]
            },
            steps: [
                .init(caption: "サブネットから出る通信の、送り先の表です。", events: rows.indices.map { index in
                    .together([
                        .link(from: "packet", to: "range\(index)", .request), .link(from: "range\(index)", to: "target\(index)", .request),
                        .mark(["range\(index)", "target\(index)"], .request),
                    ])
                } + [.text("result", "宛先が当てはまる行を探し、\nその行の送り先へ送る", .request)]),
                .init(caption: "2行に当てはまるときは、狭いほうを選びます。", events: [
                    .text("packet", "宛先\n10.0.20.5"),
                    match(0, .note), match(2, .note),
                    .text("result", "1行目と3行目の、両方に当てはまる", .note),
                    send(2),
                    .text("result", "書いた順番ではなく、範囲が狭い3行目を選ぶ\n→ VPCの中の機器に届く", .response),
                ], startsNewPage: true),
                .init(caption: "VPCの外への通信は、1行目で外へ出します。", events: [
                    .text("packet", "宛先\n203.0.113.9"),
                    match(0, .note), send(0),
                    .text("result", "当てはまるのは、1行目だけ\n→ 外への出口に送る", .response),
                ], startsNewPage: true),
                .init(caption: "行がなければ、外へは出られません。", events: [
                    .text("packet", "宛先\n203.0.113.9"), .text("range0", "1行目を\n書いていない"), .text("target0", ""),
                    .mark(["range0"], .waiting),
                    .together([.link(from: "packet", to: "range0", .failure, isBlocked: true), .mark(["packet"], .failure)]),
                    .text("result", "当てはまる行がなく、送り先がない\n→ インターネットに出られない", .failure),
                ], startsNewPage: true),
                .init(caption: "サブネットの種類も、経路で決まります。", events: [
                    .text("title", "サブネットの種類を決めるのは、名前ではなく経路"),
                    .text("packetHead", "宛先の範囲"), .text("rangeHead", "送り先"), .text("targetHead", "種類"), .text("packet", ""),
                ] + subnetRoutes + subnetKinds + [.text("result", "インターネットゲートウェイ：外との出入口\nここへの経路があるときだけ、パブリック", .request)], startsNewPage: true),
            ]
        )
    }()

    private static let internetGateway = SequenceDiagram(
        participants: ["サーバー\nVPCの中", "インターネット\nゲートウェイ", "外部のPC\nVPCの外"],
        steps: [
            .init(caption: "外とつなぐには、経路とパブリックIPが要ります。", events: [
                .marker("インターネットゲートウェイ：外との出入口"),
                .note(at: 0, "1. サブネットの経路を足す\n0.0.0.0/0 → この出入口", tone: .request),
                .note(at: 0, "プライベートIPの 10.0.0.8 は、\nインターネットでは使えない", tone: .waiting),
                .note(at: 0, "2. サーバーにもう1つ割り当てる\n外でも使えるパブリックIP\n203.0.113.8", tone: .request),
            ]),
            .init(caption: "出るときは、送信元が書き換わります。", events: [
                .marker("中から外へ送る"),
                .message(from: 0, to: 1, "送信元", detail: "10.0.0.8", tone: .request),
                .note(at: 1, "送信元を、\n外で使えるIPに書き換える", tone: .note),
                .message(from: 1, to: 2, "送信元", detail: "203.0.113.8", tone: .request),
            ], startsNewPage: true),
            .init(caption: "外から始めた通信も、中に届きます。", events: [
                .marker("外から中へ送る"),
                .message(from: 2, to: 1, "宛先", detail: "203.0.113.8", tone: .request),
                .note(at: 1, "宛先を、\nサーバーのIPに書き換える", tone: .note),
                .message(from: 1, to: 0, "宛先", detail: "10.0.0.8", tone: .request),
                .note(at: 0, "だれからでも届くので、\n受け付ける通信を絞る", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let nat = RegionDiagram(
        regions: [
            .init(title: "VPC", x: 0, width: 1, y: 64, height: 246),
            .init(title: "パブリックサブネット", x: 0.02, width: 0.96, y: 156, height: 56),
            .init(title: "プライベートサブネット", x: 0.02, width: 0.96, y: 246, height: 56),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "外から呼ばれないアプリが、外部のAPIを呼ぶ", x: 0, width: 1, y: 0, style: .label),
                .init(id: "outside", text: "外部のAPI", x: 0.56, width: 0.4, y: 26),
                .init(id: "gatewayNote", text: "VPCと外との出入口", x: 0.04, width: 0.48, y: 91, style: .label),
                .init(id: "gateway", text: "インターネット\nゲートウェイ", x: 0.56, width: 0.4, y: 84, lines: 2),
                .init(id: "natNote", text: "", x: 0.04, width: 0.49, y: 180, style: .note),
                .init(id: "nat", text: "NATゲートウェイ", x: 0.56, width: 0.4, y: 164, lines: 2),
                .init(id: "app", text: "アプリ", x: 0.56, width: 0.4, y: 260),
                .init(id: "result", text: "", x: 0, width: 1, y: 318, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "NATゲートウェイを通して、外へ出ます。", events: [
                    .link(from: "app", to: "nat", .request, label: "送信元：アプリ"),
                    .together([.text("natNote", "送信元を自分に書き換える", .note), .mark(["nat"], .note)]),
                    .link(from: "nat", to: "gateway", .request, label: "送信元：NAT"),
                    .link(from: "gateway", to: "outside", .request),
                    .text("result", "外と直接つながらないアプリも、\n外部のAPIを呼べる", .response),
                ]),
                .init(caption: "返事は、アプリまで戻ります。", events: [
                    .text("title", "外部のAPIからの返事"),
                    .link(from: "outside", to: "gateway", .response),
                    .link(from: "gateway", to: "nat", .response, label: "宛先：NAT"),
                    .together([.text("natNote", "宛先をアプリに戻す", .note), .mark(["nat"], .note)]),
                    .link(from: "nat", to: "app", .response, label: "宛先：アプリ"),
                    .text("result", "アプリから始めた通信の返事は、\nNATゲートウェイを通って戻る", .response),
                ], startsNewPage: true),
                .init(caption: "外から始めた接続は、アプリに届きません。", events: [
                    .text("title", "外から、接続を始めようとした場合"), .text("outside", "第三者"),
                    .link(from: "outside", to: "gateway", .failure),
                    .together([.link(from: "gateway", to: "nat", .failure, isBlocked: true), .text("natNote", "外から始めた接続は断る", .failure)]),
                    .mark(["app"], .response),
                    .text("result", "アプリは外へ出られて、\n外からは入れない", .response),
                ], startsNewPage: true),
            ]
        )
    )

    private static let securityGroup = RegionDiagram(
        regions: [
            .init(title: "SG-LB", x: 0, width: 0.3, y: 28, height: 186),
            .init(title: "SG-アプリ", x: 0.35, width: 0.3, y: 28, height: 186),
            .init(title: "SG-DB", x: 0.7, width: 0.3, y: 28, height: 186),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "SG（セキュリティグループ）：機器に付ける許可", x: 0, width: 1, y: 0, style: .label),
                .init(id: "balancer", text: "ロード\nバランサー", x: 0.035, width: 0.23, y: 80, lines: 2),
                .init(id: "app1", text: "アプリ1", x: 0.39, width: 0.22, y: 54),
                .init(id: "app2", text: "", x: 0.39, width: 0.22, y: 120),
                .init(id: "database", text: "データ\nベース", x: 0.75, width: 0.22, y: 80, lines: 2),
                // 図の外に置く、見えない四角。途中で止まる矢印の先が、SG-DBの枠の端に来るようにする
                .init(id: "pastDatabase", text: "", x: 1.055, width: 0.02, y: 87),
                .init(id: "balancerRule", text: "", x: 0.01, width: 0.28, y: 166, style: .note, lines: 2),
                .init(id: "appRule", text: "", x: 0.36, width: 0.28, y: 166, style: .note, lines: 2),
                .init(id: "databaseRule", text: "", x: 0.71, width: 0.28, y: 166, style: .note, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 222, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "機器ごとに、受け付ける通信を書きます。", events: [
                    .text("balancerRule", "だれからでも\n443番へ", .request),
                    .text("appRule", "SG-LBから\n8080番へ", .request),
                    .text("databaseRule", "SG-アプリから\n5432番へ", .request),
                    .text("result", "「だれから、どのポートへ」を書く\n書いていない受信は、通さない", .request),
                ]),
                .init(caption: "許可に合う通信だけが、順に届きます。", events: [
                    .link(from: "balancer", to: "app1", .request),
                    .together([.link(from: "app1", to: "database", .request), .mark(["database"], .response)]),
                    .text("result", "アプリ1には SG-アプリ が付いている\n→ データベースが5432番で受け付ける", .response),
                ]),
                .init(caption: "増やした機器にも、同じSGを付けます。", events: [
                    .text("result", "アプリ2を増やし、SG-アプリ を付ける", .note),
                    .text("app2", "アプリ2", .note),
                    .link(from: "balancer", to: "app2", .request),
                    .link(from: "app2", to: "database", .request),
                    .text("result", "IPアドレスが違っても、同じSGなら届く\nデータベース側の設定は、変えなくてよい", .response),
                ]),
                .init(caption: "許可に書いていない通信は、止まります。", events: [
                    .text("app2", "アプリ2"),
                    .text("databaseRule", "SG-アプリから\n5432番へ", .request),
                    .link(from: "balancer", to: "pastDatabase", .failure, isBlocked: true),
                    .text("result", "経路はあるが、SG-LBからの許可がない\n→ 届かない", .failure),
                ], startsNewPage: true),
            ]
        )
    )

    private static let returnTraffic = SequenceDiagram(
        participants: ["アプリ\n40000番を使う", "許可の確認", "データベース\n5432番で待つ"],
        steps: [
            .init(caption: "セキュリティグループは、返事を自動で通します。", events: [
                .marker("セキュリティグループ（機器ごと）"),
                .message(from: 0, to: 1, "接続", detail: "5432番へ", tone: .request),
                .note(at: 1, "許可あり → 通す\nこの通信を覚えておく", tone: .response),
                .message(from: 1, to: 2, "接続", tone: .request),
                .message(from: 2, to: 1, "返事", detail: "40000番へ", tone: .response),
                .note(at: 1, "覚えた通信の返事\n→ 許可がなくても通す", tone: .response),
                .message(from: 1, to: 0, "返事", tone: .response),
            ]),
            .init(caption: "ネットワークACLは、返事にも許可が要ります。", events: [
                .marker("ネットワークACL（サブネットごと）"),
                .message(from: 0, to: 1, "接続", detail: "5432番へ", tone: .request),
                .note(at: 1, "許可あり → 通す\n通信は覚えない", tone: .waiting),
                .message(from: 1, to: 2, "接続", tone: .request),
                .message(from: 2, to: 1, "返事", detail: "40000番へ", tone: .response),
                .note(at: 1, "40000番への許可がない\n→ 捨てる", tone: .failure),
                .note(at: 0, "返事が来ないまま\nタイムアウト", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "返事が使うポートの範囲を、許可します。", events: [
                .marker("ネットワークACLに、返事の許可を足す"),
                .note(at: 0, "40000番は、接続のときに\n一時的に選んだポート", tone: .note),
                .note(at: 1, "選ばれる範囲の\n1024〜65535番を許可", tone: .response),
                .message(from: 2, to: 1, "返事", detail: "40000番へ", tone: .response),
                .message(from: 1, to: 0, "返事", detail: "届く", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let multiAZ: RegionDiagram = {
        func zone(_ title: String, publicTitle: String, x: Double, tones: [Int: DiagramTone] = [:]) -> [RegionDiagram.Region] {
            [
                .init(title: title, x: x, width: 0.47, y: 66, height: 190, tones: tones),
                .init(title: publicTitle, x: x + 0.015, width: 0.44, y: 90, height: 72),
                .init(title: "プライベート", x: x + 0.015, width: 0.44, y: 188, height: 60, isTitleAtBottom: true),
            ]
        }
        return RegionDiagram(
            regions: zone("ゾーンA", publicTitle: "パブリック", x: 0, tones: [1: .failure, 2: .failure, 3: .failure])
                // ゾーンCの名前は、上へ向かう矢印と重ならないよう、四角として右に置く
                + zone("", publicTitle: "", x: 0.53),
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "title", text: "ゾーン（アベイラビリティーゾーン）：独立した設備の単位", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "outside", text: "利用者", x: 0.27, width: 0.46, y: 26),
                    .init(id: "outsideIn", text: "", x: 0.65, width: 0.02, y: 26),
                    .init(id: "zoneC", text: "ゾーンC", x: 0.79, width: 0.2, y: 64, style: .label),
                    .init(id: "publicC", text: "パブリック", x: 0.77, width: 0.21, y: 88, style: .label),
                    .init(id: "stopped", text: "", x: 0.24, width: 0.2, y: 64, style: .label),
                    .init(id: "balancerA", text: "ロード\nバランサー", x: 0.03, width: 0.205, y: 114, lines: 2),
                    .init(id: "natA", text: "", x: 0.245, width: 0.19, y: 114, lines: 2),
                    .init(id: "natC", text: "", x: 0.565, width: 0.19, y: 114, lines: 2),
                    .init(id: "balancerC", text: "ロード\nバランサー", x: 0.765, width: 0.205, y: 114, lines: 2),
                    .init(id: "appA", text: "アプリ", x: 0.1, width: 0.27, y: 196),
                    .init(id: "appC", text: "アプリ", x: 0.63, width: 0.27, y: 196),
                    .init(id: "result", text: "", x: 0, width: 1, y: 264, style: .note, lines: 2),
                ],
                steps: [
                    .init(caption: "同じ構成を、2つのゾーンに置きます。", events: [
                        .together([.link(from: "outside", to: "balancerA", .request), .link(from: "outside", to: "balancerC", .request)]),
                        .together([.link(from: "balancerA", to: "appA", .request), .link(from: "balancerC", to: "appC", .request)]),
                        .text("result", "サブネット（内側の枠）は、1つのゾーンに属する\n→ ゾーンごとに、サブネットと機器を作る", .request),
                    ]),
                    .init(caption: "片方が止まっても、続けられます。", events: [
                        .text("title", "ゾーンAが、障害で止まった場合"),
                        .together([.text("stopped", "停止", .failure), .mark(["balancerA", "appA"], .failure)]),
                        .link(from: "outside", to: "balancerC", .response), .link(from: "balancerC", to: "appC", .response),
                        .text("result", "ゾーンCの機器だけで、\n受け付けを続けられる", .response),
                    ], startsNewPage: true),
                    .init(caption: "ゾーンAの障害が、ゾーンCにも影響します。", events: [
                        .text("title", "NAT（外への出口）が、ゾーンAにしかない場合"), .text("outside", "外部のAPI"), .text("natA", "NAT\n外への出口"),
                        .together([.text("stopped", "停止", .failure), .mark(["balancerA", "natA", "appA"], .failure)]),
                        .together([.link(from: "appC", to: "natA", .failure, isBlocked: true), .mark(["appC"], .failure)]),
                        .text("result", "ゾーンCは動いているのに、\n外部のAPIを呼べなくなる", .failure),
                    ], startsNewPage: true),
                    .init(caption: "NATゲートウェイも、ゾーンごとに置きます。", events: [
                        .text("title", "NAT（外への出口）を、ゾーンごとに置いた場合"), .text("outside", "外部のAPI"),
                        .text("natA", "NAT\n外への出口"), .text("natC", "NAT\n外への出口"),
                        .together([.text("stopped", "停止", .failure), .mark(["balancerA", "natA", "appA"], .failure)]),
                        .together([.link(from: "appC", to: "natC", .response), .mark(["natC"], .response)]),
                        .link(from: "natC", to: "outsideIn", .response),
                        .text("result", "同じゾーンのNATを通すので、\nゾーンAが止まっても影響を受けない", .response),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let checkpoints: BlockDiagram = {
        let checked = "SG（セキュリティグループ）：機器ごとの許可"
        /// エラーの文、その意味、次に調べるもの
        let errors = [("エラーの文", "意味", "調べるもの"), ("Connection\nrefused", "宛先から\n返事が来ている", "宛先の\nプログラムとポート"), ("タイムアウト", "返事が来ない", "途中の\n経路と許可")]
        let going = ["アプリのSG\n送信の許可", "ルートテーブル\n相手への経路", "ネットワークACL\nサブネットの出入りの許可", "データベースのSG\n受信の許可"]
        let returning = ["アプリのSG\n返事は自動で通る", "ルートテーブル\n返事の経路", "ネットワークACL\n返事の許可", "データベースのSG\n返事は自動で通る"]
        func y(_ index: Int) -> CGFloat { 74 + CGFloat(index) * 56 }
        /// 前の箇所から進み、`index` の設定を通る
        func pass(_ index: Int) -> BlockDiagram.Event {
            .together([.link(from: index == 0 ? "appOut" : "going\(index - 1)", to: "going\(index)", .request), .mark(["going\(index)"], .request)])
        }
        /// 通り道の図に切り替えたとき、はじめから表示しておく文字
        let path = [.text("title", checked), .text("app", "アプリ"), .text("database", "データベース")] + going.indices.map { BlockDiagram.Event.text("going\($0)", going[$0]) }
            + errors.indices.flatMap { [.text("error\($0)", ""), .text("meaning\($0)", ""), .text("next\($0)", "")] }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "最初に、エラーの文を見る", x: 0, width: 1, y: 0, style: .label),
                .init(id: "app", text: "", x: 0, width: 1, y: 28),
                .init(id: "appOut", text: "", x: 0, width: 0.47, y: 28),
                .init(id: "appIn", text: "", x: 0.53, width: 0.47, y: 28),
                .init(id: "database", text: "", x: 0, width: 1, y: 302),
                .init(id: "databaseIn", text: "", x: 0, width: 0.47, y: 302),
                .init(id: "databaseOut", text: "", x: 0.53, width: 0.47, y: 302),
                .init(id: "result", text: "", x: 0, width: 1, y: 336, style: .note, lines: 2),
            ] + going.indices.flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "going\(index)", text: "", x: 0, width: 0.47, y: y(index), lines: 2),
                    .init(id: "returning\(index)", text: "", x: 0.53, width: 0.47, y: y(index), lines: 2),
                ]
            } + errors.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = index == 0 ? 28 : 6 + CGFloat(index) * 54, isHead = index == 0
                return [
                    .init(id: "error\(index)", text: errors[index].0, x: 0, width: 0.27, y: y, style: isHead ? .label : .box, lines: isHead ? 1 : 2),
                    .init(id: "meaning\(index)", text: isHead ? errors[index].1 : "", x: 0.34, width: 0.29, y: y, style: isHead ? .label : .box, lines: isHead ? 1 : 2),
                    .init(id: "next\(index)", text: isHead ? errors[index].2 : "", x: 0.7, width: 0.3, y: y, style: isHead ? .label : .box, lines: isHead ? 1 : 2),
                ]
            },
            steps: [
                .init(caption: "エラーの文で、調べるところが変わります。", events: [1, 2].flatMap { index -> [BlockDiagram.Event] in
                    let tone: DiagramTone = index == 1 ? .request : .failure
                    return [
                        .mark(["error\(index)"], tone),
                        .together([.link(from: "error\(index)", to: "meaning\(index)", tone), .text("meaning\(index)", errors[index].1, tone)]),
                        .together([.link(from: "meaning\(index)", to: "next\(index)", tone), .text("next\(index)", errors[index].2, tone)]),
                    ]
                }),
                .init(caption: "タイムアウトなら、通り道の設定を調べます。", events: path + going.indices.map(pass) + [
                    .together([.link(from: "going3", to: "databaseIn", .request), .mark(["database"], .request)]),
                    .text("result", "行き：4つがすべてそろうと、届く", .request),
                ], startsNewPage: true),
                .init(caption: "返事にも、経路と許可が要ります。", events: going.indices.reversed().map { index in
                    let tone: DiagramTone = index == 0 || index == 3 ? .waiting : .response
                    return .together([
                        .link(from: index == 3 ? "databaseOut" : "returning\(index + 1)", to: "returning\(index)", .response),
                        .text("returning\(index)", returning[index], tone),
                    ])
                } + [
                    .link(from: "returning0", to: "appIn", .response),
                    .text("result", "返事：経路とネットワークACLの、\n両方がそろうと届く", .response),
                ]),
                .init(caption: "データベース側の許可がない例です。", events: path + [
                    pass(0), pass(1), pass(2),
                    .together([.link(from: "going2", to: "going3", .failure, isBlocked: true), .text("going3", "データベースのSG\n許可がなくて止まる", .failure)]),
                    .text("app", "アプリ：返事が来ず、タイムアウト", .failure),
                    .text("result", "どこで止まっても、同じタイムアウトになる\n→ 1つずつ確かめて、止まっている設定を探す", .note),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let flowLog: BlockDiagram = {
        typealias Row = (id: String, text: String, meaning: String, y: CGFloat, lines: Int)
        let rows: [Row] = [
            ("recorder", "2 123456789010\neni-1235b8ca123456789", "形式の版とアカウント\n記録した機器の番号", 28, 2),
            ("source", "172.31.9.69", "送信元", 72, 1), ("destination", "172.31.9.12", "宛先", 102, 1),
            ("ports", "49761 3389 6", "送信元と宛先のポート\n6 は TCP", 132, 2),
            ("amount", "20 4249\n1418530010 1418530070", "パケットとバイトの数\n始めと終わりの時刻", 176, 2),
            ("action", "REJECT OK", "通信を拒否した\nOK は記録が正常", 220, 2),
        ]
        func explain(_ index: Int, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.mark([rows[index].id], tone), .text("\(rows[index].id)Meaning", rows[index].meaning, tone)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "VPCフローログの1件：機器に出入りした通信の記録", x: 0, width: 1, y: 0, style: .label),
                .init(id: "sender", text: "", x: 0, width: 0.32, y: 272, lines: 2),
                .init(id: "receiver", text: "", x: 0.68, width: 0.32, y: 272, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 320, style: .note, lines: 2),
            ] + rows.flatMap { row -> [BlockDiagram.Block] in
                [
                    .init(id: row.id, text: row.text, x: 0, width: 0.52, y: row.y, lines: row.lines),
                    .init(id: "\(row.id)Meaning", text: "", x: 0.54, width: 0.46, y: row.y, style: .label, lines: row.lines),
                ]
            },
            steps: [
                .init(caption: "だれから、だれへの通信かが分かります。", events: [
                    explain(0, .waiting),
                    explain(1, .request), .text("sender", "送信元\n172.31.9.69", .request),
                    explain(2, .request), .text("receiver", "宛先\n172.31.9.12", .request),
                ]),
                .init(caption: "どのポートへの、どんな通信かが分かります。", events: [
                    explain(3, .note), .link(from: "sender", to: "receiver", .request, label: "TCPで3389番へ"),
                    explain(4, .waiting),
                ]),
                .init(caption: "結果は、REJECTかACCEPTで表されます。", events: [
                    explain(5, .failure), .link(from: "sender", to: "receiver", .failure, label: "拒否", isBlocked: true),
                    .text("result", "セキュリティグループやACLなどで拒否された\n通った通信なら、ACCEPT になる", .failure),
                ]),
            ]
        )
    }()
}
