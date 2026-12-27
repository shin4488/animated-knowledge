import KnowledgeUI
import SwiftUI

/// SSRFの記事に差し込むアニメーション。接続の順序とエラーの文は、閉じたコンテナの中に外部・内部・DNSのサーバーを立て、Python 3.13 で確かめたもの
enum SSRFScenes {
    static let all: [KnowledgeScene] = [
        flow.scene(id: "ssrf-flow"),
        targets.scene(id: "ssrf-targets"),
        choice.scene(id: "ssrf-choice"),
        host.scene(id: "ssrf-host"),
        notation.scene(id: "ssrf-notation"),
        rebinding.scene(id: "ssrf-rebinding"),
        redirect.scene(id: "ssrf-redirect"),
        checks.scene(id: "ssrf-checks"),
        network.scene(id: "ssrf-network"),
        metadata.scene(id: "ssrf-metadata"),
        response.scene(id: "ssrf-response"),
    ]

    /// 矢印の端を置く、見えない四角。同じ2つの四角の間で、行きと帰りの矢印を離して引くために使う
    private static func anchor(_ id: String, x: Double, y: CGFloat) -> BlockDiagram.Block {
        .init(id: id, text: "", x: x, width: 0.02, y: y)
    }

    private static let flow = RegionDiagram(
        regions: [
            .init(title: "インターネット", x: 0, width: 1, y: 62, height: 72),
            .init(title: "社内のネットワーク", x: 0, width: 1, y: 196, height: 72, isTitleAtBottom: true),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "ふだん：画像サイトのURLを渡す", x: 0, width: 1, y: 0, style: .label),
                .init(id: "url", text: "https://img.example.com/a.png", x: 0, width: 1, y: 28),
                .init(id: "user", text: "利用者", x: 0.02, width: 0.41, y: 86, lines: 2),
                .init(id: "image", text: "画像サイト", x: 0.57, width: 0.41, y: 86, lines: 2),
                .init(id: "app", text: "アプリ\n外から使える", x: 0.02, width: 0.41, y: 204, lines: 2),
                .init(id: "admin", text: "管理画面\n社内からだけ使える", x: 0.57, width: 0.41, y: 204, lines: 2),
                anchor("userOut", x: 0.09, y: 100), anchor("appIn", x: 0.09, y: 204),
                anchor("userIn", x: 0.28, y: 100), anchor("appOut", x: 0.28, y: 204),
                anchor("appFetch", x: 0.35, y: 191), anchor("imageAsked", x: 0.66, y: 113),
                anchor("imageOut", x: 0.86, y: 113), anchor("appReceive", x: 0.42, y: 203),
                anchor("appOpen", x: 0.41, y: 205), anchor("adminOpened", x: 0.57, y: 205),
                anchor("adminOut", x: 0.57, y: 226), anchor("appResult", x: 0.41, y: 226),
                .init(id: "result", text: "", x: 0, width: 1, y: 276, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "画像の取得を、アプリに任せる機能です。", events: [
                    .link(from: "userOut", to: "appIn", .request, label: "URLを渡す"),
                    .link(from: "appFetch", to: "imageAsked", .request, label: "取りに行く"),
                    .link(from: "imageOut", to: "appReceive", .response, label: "画像"),
                    .link(from: "appOut", to: "userIn", .response, label: "画像を返す"),
                    .text("result", "利用者の代わりに、\nアプリがURLの先へ接続する", .response),
                ]),
                .init(caption: "社内の管理画面には、外から届きません。", events: [
                    .text("title", "攻撃者が、管理画面を直接開こうとする"), .text("url", ""), .text("user", "攻撃者"),
                    .link(from: "user", to: "admin", .failure, label: "直接開く", isBlocked: true),
                    .text("result", "社内のネットワークの外からは、\n接続できない", .waiting),
                ], startsNewPage: true),
                .init(caption: "アプリに頼むと、社内の情報が返ります。", events: [
                    .text("title", "攻撃者が、管理画面のURLをアプリに渡す"), .text("url", " "), .text("user", "攻撃者"),
                    .text("url", "http://10.0.3.8/users", .failure),
                    .link(from: "userOut", to: "appIn", .failure, label: "URLを渡す"),
                    .link(from: "appOpen", to: "adminOpened", .failure, label: "開く"),
                    .link(from: "adminOut", to: "appResult", .failure, label: "内容"),
                    .link(from: "appOut", to: "userIn", .failure, label: "内容を返す"),
                    .text("result", "アプリは社内にあるので、接続できる\n→ 社内の情報が、攻撃者に漏れる", .failure),
                ], startsNewPage: true),
            ]
        )
    )

    private static let targets = RegionDiagram(
        regions: [.init(title: "アプリが動くサーバー", x: 0, width: 1, y: 0, height: 124)],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "app", text: "アプリ\n渡されたURLに\n接続する", x: 0.02, width: 0.32, y: 28, lines: 3),
                .init(id: "own", text: "管理用のポート\n127.0.0.1", x: 0.52, width: 0.46, y: 35, lines: 2),
                .init(id: "ownNote", text: "", x: 0.52, width: 0.46, y: 78, style: .note, lines: 2),
                .init(id: "attacker", text: "攻撃者", x: 0.02, width: 0.32, y: 168),
                .init(id: "inside", text: "内部のサーバー\n10.0.3.8", x: 0.52, width: 0.46, y: 136, lines: 2),
                .init(id: "insideNote", text: "", x: 0.52, width: 0.46, y: 179, style: .note, lines: 2),
                .init(id: "meta", text: "クラウドのメタデータ\n169.254.169.254", x: 0.52, width: 0.46, y: 234, lines: 2),
                .init(id: "metaNote", text: "", x: 0.52, width: 0.46, y: 277, style: .note, lines: 2),
                // 「返す」の矢印の根元と重ならないよう、左の辺の上寄りで受ける
                anchor("metaIn", x: 0.52, y: 228),
                .init(id: "key", text: "", x: 0.02, width: 0.32, y: 234, lines: 2),
                .init(id: "keyNote", text: "", x: 0, width: 0.46, y: 277, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "1つ目は、アプリと同じサーバーの中です。", events: [
                    .link(from: "attacker", to: "app", .failure, label: "URLを渡す"),
                    .together([.link(from: "app", to: "own", .failure), .mark(["own"], .failure)]),
                    .text("ownNote", "外からは届かないが、\nアプリからは届く", .failure),
                ]),
                .init(caption: "2つ目は、社内のほかのサーバーです。", events: [
                    .together([.link(from: "app", to: "inside", .failure), .mark(["inside"], .failure)]),
                    .text("insideNote", "社内からなら安全と考え\nログインを省いている", .failure),
                ]),
                .init(caption: "権限を割り当てたサーバーでは、認証情報も返ります。", events: [
                    .together([.link(from: "app", to: "metaIn", .failure), .mark(["meta"], .failure)]),
                    .text("metaNote", "アプリが設定や認証情報を\n受け取るための接続先", .failure),
                    .together([.link(from: "meta", to: "key", .failure, label: "返す"), .text("key", "一時的な\n認証情報", .failure)]),
                ]),
                .init(caption: "認証情報が漏れると、外から操作されます。", events: [
                    .link(from: "key", to: "attacker", .failure, label: "アプリ経由で漏れる"),
                    .text("keyNote", "サーバーに割り当てた権限で\nクラウドを操作される", .failure),
                ]),
            ]
        )
    )

    private static let choice: RegionDiagram = {
        typealias Row = (title: String, input: String, check: String, target: String, note: String, tone: DiagramTone)
        let rows: [Row] = [
            ("接続先を、数か所から選ぶだけの機能", "番号「2」", "コードに書いた\n2番のURLを使う", "2番の\nサイト", "利用者は、一覧にない接続先を選べない", .response),
            ("URLを受け取るが、サイトは決まっている機能", "URL", "ホスト名を\n一覧と比べる", "許可した\nサイト", "一覧になければ、接続しない", .response),
            ("どのサイトのURLも受け取る機能（通知の送り先など）", "URL", "接続先のIPを\n確かめる", "外部の\nサイト", "一覧を作れない → ネットワークでも制限する", .note),
        ]
        func y(_ index: Int) -> CGFloat { 50 + CGFloat(index) * 108 }
        return RegionDiagram(
            regions: rows.indices.map { .init(title: rows[$0].title, x: 0, width: 1, y: y($0), height: 100, tones: [$0: .request]) },
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "title", text: "上から順に、機能に合うものを選ぶ", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "inputHead", text: "利用者が送る値", x: 0, width: 0.3, y: 24, style: .label),
                    .init(id: "checkHead", text: "アプリがすること", x: 0.32, width: 0.38, y: 24, style: .label),
                    .init(id: "targetHead", text: "接続先", x: 0.76, width: 0.22, y: 24, style: .label),
                ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                    [
                        .init(id: "input\(index)", text: "", x: 0.02, width: 0.24, y: y(index) + 24, lines: 2),
                        .init(id: "check\(index)", text: "", x: 0.34, width: 0.34, y: y(index) + 24, lines: 2),
                        .init(id: "target\(index)", text: "", x: 0.76, width: 0.22, y: y(index) + 24, lines: 2),
                        .init(id: "note\(index)", text: "", x: 0.02, width: 0.96, y: y(index) + 68, style: .note),
                    ]
                },
                steps: zip(rows.indices, [
                    "数か所なら、番号で選ばせます。", "決まったサイトなら、一覧と比べます。", "自由に選ばせるなら、IPアドレスを確かめます。",
                ]).map { index, caption in
                    .init(caption: caption, events: [
                        .text("input\(index)", rows[index].input, .request),
                        .together([.link(from: "input\(index)", to: "check\(index)", .request), .text("check\(index)", rows[index].check, .request)]),
                        .together([.link(from: "check\(index)", to: "target\(index)", rows[index].tone), .text("target\(index)", rows[index].target, rows[index].tone)]),
                        .text("note\(index)", rows[index].note, rows[index].tone),
                    ])
                }
            )
        )
    }()

    private static let host: BlockDiagram = {
        /// URLの部分を、文字数に合わせた幅で横に並べる
        func parts(_ name: String, _ texts: [String], y: CGFloat) -> [BlockDiagram.Block] {
            var x = 0.0
            return texts.indices.map { index in
                let width = (Double(texts[index].count) * 6.7 + 8) / 319
                defer { x += width + 0.0056 }
                return .init(id: "\(name)\(index)", text: "", x: x, width: width, y: y)
            }
        }
        let user = ["https://", "img.example.com@", "evil.example", "/a.png"]
        let long = ["https://", "img.example.com", ".evil.example", "/a.png"]
        let hosts = [("evil.example", "ない → 断る", DiagramTone.failure), ("img.example.com.evil.example", "ない → 断る", .failure), ("img.example.com", "ある → 接続", .response)]
        let title = "先頭が https://img.example.com なら\n許可する、という確認"
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: title, x: 0, width: 1, y: 0, style: .label, lines: 2),
                .init(id: "passed", text: "", x: 0, width: 0.56, y: 44, style: .note),
                .init(id: "userName", text: "", x: 0.199, width: 0.361, y: 104, style: .note, lines: 2),
                .init(id: "hostName", text: "", x: 0.566, width: 0.277, y: 104, style: .note, lines: 2),
                .init(id: "longName", text: "", x: 0.199, width: 0.644, y: 104, style: .note, lines: 2),
                .init(id: "userTarget", text: "", x: 0.5, width: 0.41, y: 192, lines: 2),
                .init(id: "longTarget", text: "", x: 0.19, width: 0.662, y: 192, lines: 2),
                .init(id: "list", text: "", x: 0.14, width: 0.72, y: 44),
                .init(id: "inputHead", text: "", x: 0, width: 0.66, y: 82, style: .label),
                .init(id: "checkHead", text: "", x: 0.71, width: 0.29, y: 82, style: .label),
            ] + parts("user", user, y: 74) + parts("long", long, y: 74)
                + hosts.indices.flatMap { index -> [BlockDiagram.Block] in
                    let y = 108 + CGFloat(index) * 40
                    return [
                        .init(id: "input\(index)", text: "", x: 0, width: 0.66, y: y),
                        .init(id: "check\(index)", text: "", x: 0.71, width: 0.29, y: y),
                    ]
                },
            steps: [
                .init(caption: "先頭の文字だけを見ると、許可してしまいます。", events:
                    user.indices.map { .text("user\($0)", user[$0]) } + [
                        .mark(["user0", "user1"], .note),
                        .text("passed", "先頭が同じ → 許可", .note),
                    ], startsNewPage: true),
                .init(caption: "接続するのは、@の後ろのサイトです。", events: [
                    .text("userName", "@の前は\nユーザー名", .waiting),
                    .together([.text("hostName", "ここが\nホスト名", .failure), .mark(["user2"], .failure)]),
                    .together([.link(from: "hostName", to: "userTarget", .failure, label: "接続"), .text("userTarget", "evil.example\n攻撃者のサイト", .failure)]),
                ]),
                .init(caption: "後ろに文字を足した名前も、別のサイトです。", events:
                    long.indices.map { .text("long\($0)", long[$0]) } + [
                        .mark(["long0", "long1"], .note),
                        .text("passed", "先頭が同じ → 許可", .note),
                        .together([.text("longName", "ホスト名は、\n/ の手前まで全部", .failure), .mark(["long1", "long2"], .failure)]),
                        .together([
                            .link(from: "longName", to: "longTarget", .failure, label: "接続"),
                            .text("longTarget", "img.example.com.evil.example\n攻撃者のサイト", .failure),
                        ]),
                    ], startsNewPage: true),
                .init(caption: "ホスト名を取り出して、全体を比べます。", events: [
                    .text("title", "直し方：ホスト名の全体が\n一覧と同じときだけ、許可する"), .text("inputHead", "取り出したホスト名"), .text("checkHead", "一覧に"),
                    .text("list", "一覧：img.example.com", .request),
                ] + hosts.indices.flatMap { index -> [BlockDiagram.Event] in
                    [
                        .text("input\(index)", hosts[index].0),
                        .together([.link(from: "input\(index)", to: "check\(index)", hosts[index].2), .text("check\(index)", hosts[index].1, hosts[index].2)]),
                    ]
                }, startsNewPage: true),
            ]
        )
    }()

    private static let notation: BlockDiagram = {
        let names = ["10.0.3.8", "167772936", "inside.example.net"]
        let addresses = [("自分のサーバー", "127.0.0.1", false), ("社内", "10.0.3.8", false), ("メタデータ", "169.254.169.254", false), ("外部", "20.0.0.10", true)]
        func y(_ index: Int) -> CGFloat { 68 + CGFloat(index) * 64 }
        /// 文字の確認を通り、変換された後に内部へ接続する
        func pass(_ index: Int, name: String, _ note: String) -> [BlockDiagram.Event] {
            [
                .together([.text("name\(index)", name, .note), .mark(["input\(index)"], .note)]),
                .together([.link(from: "input\(index)", to: "check\(index)", .failure), .text("check\(index)", "通る", .failure)]),
                .together([.link(from: "check\(index)", to: "target\(index)", .failure, label: "変換"), .text("target\(index)", "10.0.3.8", .failure)]),
                .text("note\(index)", note, .failure),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "どのサイトも受け取る機能で、社内だけを断る\n確認：文字が「10.」で始まれば断る", x: 0, width: 1, y: 0, style: .label, lines: 2),
                .init(id: "inputHead", text: "URLのホスト名", x: 0, width: 0.4, y: 42, style: .label),
                .init(id: "checkHead", text: "確認", x: 0.47, width: 0.16, y: 42, style: .label),
                .init(id: "targetHead", text: "接続先", x: 0.77, width: 0.23, y: 42, style: .label),
                .init(id: "ipHead", text: "", x: 0.5, width: 0.26, y: 42, style: .label),
                .init(id: "judgeHead", text: "", x: 0.84, width: 0.16, y: 42, style: .label),
                .init(id: "globalHead", text: "", x: 0.7, width: 0.3, y: 28, style: .label, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: y(2) + 62, style: .note),
                .init(id: "rangeResult", text: "", x: 0, width: 1, y: 230, style: .note, lines: 2),
            ] + names.indices.flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "input\(index)", text: names[index], x: 0, width: 0.4, y: y(index)),
                    .init(id: "name\(index)", text: "", x: 0, width: 0.4, y: y(index) + 28, style: .note),
                    .init(id: "check\(index)", text: "", x: 0.47, width: 0.16, y: y(index)),
                    .init(id: "target\(index)", text: "", x: 0.77, width: 0.23, y: y(index)),
                    .init(id: "note\(index)", text: "", x: 0.43, width: 0.57, y: y(index) + 28, style: .note),
                    .init(id: "ip\(index)", text: "", x: 0.52, width: 0.22, y: y(index)),
                    .init(id: "judge\(index)", text: "", x: 0.84, width: 0.16, y: y(index)),
                ]
            } + addresses.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 74 + CGFloat(index) * 38
                return [
                    .init(id: "kind\(index)", text: "", x: 0, width: 0.27, y: y, style: .label),
                    .init(id: "address\(index)", text: "", x: 0.28, width: 0.36, y: y),
                    .init(id: "global\(index)", text: "", x: 0.71, width: 0.29, y: y),
                ]
            },
            steps: [
                .init(caption: "ふつうの書き方なら、断れます。", events: [
                    .together([.text("name0", "社内のIP", .note), .mark(["input0"], .note)]),
                    .together([.link(from: "input0", to: "check0", .response), .text("check0", "断る", .response)]),
                    .text("note0", "「10.」で始まるので断れる", .response),
                ]),
                .init(caption: "書き方を変えると、同じIPアドレスでも通ります。", events:
                    pass(1, name: "同じIPを整数で書く", "OSが変換し、社内に接続する")),
                .init(caption: "ドメイン名の文字からも、接続先は分かりません。", events:
                    pass(2, name: "攻撃者のドメイン名", "DNSに、社内のIPを登録済み")),
                .init(caption: "文字列ではなく、変換した後の値で確かめます。", events: [
                    .text("title", "直し方：IPに変換した後で確かめる"), .text("checkHead", ""), .text("targetHead", ""),
                    .text("ipHead", "変換した後"), .text("judgeHead", "確認"),
                    .text("name0", "社内のIP"), .text("name1", "同じIPを整数で書く"), .text("name2", "攻撃者のドメイン名"),
                ] + names.indices.flatMap { index -> [BlockDiagram.Event] in
                    [
                        .together([.link(from: "input\(index)", to: "ip\(index)", .request, label: "変換"), .text("ip\(index)", "10.0.3.8", .request)]),
                        .together([.link(from: "ip\(index)", to: "judge\(index)", .response), .text("judge\(index)", "断る", .response)]),
                    ]
                } + [.text("result", "どの書き方でも、同じIPになるので断れる", .response)], startsNewPage: true),
                .init(caption: "外部と分かるIPアドレスだけを、許可します。", events: [
                    .text("title", "断るIPを並べず、許可するIPを決める"), .text("inputHead", ""), .text("checkHead", ""), .text("targetHead", ""),
                    .text("globalHead", "外部のIPか\n（is_global）"),
                ] + names.indices.map { .text("input\($0)", "") } + addresses.indices.flatMap { index -> [BlockDiagram.Event] in
                    [.text("kind\(index)", addresses[index].0), .text("address\(index)", addresses[index].1)]
                } + addresses.indices.map { index in
                    let isGlobal = addresses[index].2, tone: DiagramTone = isGlobal ? .response : .waiting
                    return .together([.link(from: "address\(index)", to: "global\(index)", tone), .text("global\(index)", isGlobal ? "True → 許可" : "False → 断る", tone)])
                } + [.text("rangeResult", "断る範囲は、ほかにも多い\n→ 並べる方法だと、漏れが出る", .note)], startsNewPage: true),
            ]
        )
    }()

    private static let rebinding = SequenceDiagram(
        participants: ["アプリ", "DNS\n攻撃者が用意", "外部サーバー\n公開", "内部サーバー\n社内専用"],
        steps: [
            .init(caption: "接続する前に、IPアドレスを確かめます。", events: [
                .marker("1回目：接続してよいかを確かめる"),
                .note(at: 0, "URLのホスト名を\nIPに変える", tone: .request),
                .message(from: 0, to: 1, "IPを聞く", tone: .request),
                .message(from: 1, to: 0, "外部のIP", detail: "20.0.0.10", tone: .response),
                .note(at: 1, "TTL（答えを保存する時間）を\n短くしておく", tone: .failure),
                .note(at: 0, "外部なので許可", tone: .response),
            ]),
            .init(caption: "接続のときに、もう一度DNSに聞いています。", events: [
                .marker("2回目：通信ライブラリが接続する"),
                .note(at: 0, "元のURLを渡されたので、\nもう一度IPを調べる", tone: .request),
                .message(from: 0, to: 1, "IPを聞く", tone: .request),
                .note(at: 1, "保存の時間が過ぎたので、\n違う答えを返せる", tone: .failure),
                .message(from: 1, to: 0, "内部のIP", detail: "10.0.3.8", tone: .failure),
                .note(at: 0, "許可したIPと違うのに\n確かめ直さない", tone: .failure),
                .message(from: 0, to: 3, "そのまま接続", tone: .failure),
                .note(at: 3, "社内専用のサーバーに\nつながる", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "確かめたIPアドレスを、そのまま使います。", events: [
                .marker("直し方：DNSに聞くのは1回だけ"),
                .message(from: 0, to: 1, "IPを聞く", tone: .request),
                .message(from: 1, to: 0, "外部のIP", detail: "20.0.0.10", tone: .response),
                .note(at: 0, "外部なので許可", tone: .response),
                .message(from: 0, to: 2, "確かめたIPに接続", detail: "20.0.0.10", tone: .request),
                .note(at: 1, "後で答えを変えても\n接続先は変わらない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let redirect = SequenceDiagram(
        participants: ["アプリ", "外部サーバー\n攻撃者が用意", "内部サーバー\n社内専用"],
        steps: [
            .init(caption: "外部のサーバーが、内部へ移動させます。", events: [
                .note(at: 0, "接続先を確かめる\n→ 外部なので許可", tone: .response),
                .message(from: 0, to: 1, "GET /go", detail: "画像を取りに行く", tone: .request),
                .note(at: 1, "302：別のURLへ移動させる\n応答（リダイレクト）", tone: .failure),
                .message(from: 1, to: 0, "302", detail: "ここへ移動して\n10.0.3.8/users", tone: .failure),
            ]),
            .init(caption: "自動で移動すると、内部につながります。", events: [
                .note(at: 0, "通信ライブラリが自動で、\n確かめずに移動する", tone: .failure),
                .message(from: 0, to: 2, "GET /users", detail: "移動先を開く", tone: .failure),
                .message(from: 2, to: 0, "社内の情報", tone: .failure),
            ]),
            .init(caption: "移動先も、最初のURLと同じように確かめます。", events: [
                .marker("直し方：自動の移動を止める"),
                .message(from: 0, to: 1, "GET /go", detail: "画像を取りに行く", tone: .request),
                .message(from: 1, to: 0, "302", detail: "ここへ移動して\n10.0.3.8/users", tone: .failure),
                .note(at: 0, "移動先を確かめる\n→ 内部なので接続しない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let checks: BlockDiagram = {
        let names = ["1 httpsの443番かを見る", "2 ホスト名をIPに変える", "3 外部のIPかを見る", "4 そのIPに接続する", "5 応答が200かを見る"]
        let ids = names.indices.map { "check\($0)" }
        /// 1から順に通り、`values` の最後の段階で終わる例。`isStopped` は、そこで断ることを示す
        func run(_ title: String, url: String, _ values: [String], isStopped: Bool, result: String) -> [BlockDiagram.Event] {
            [.text("title", title), .text("url", url)] + values.indices.map { index in
                let tone: DiagramTone = isStopped && index == values.count - 1 ? .failure : .response
                return .together([
                    .link(from: index == 0 ? "url" : ids[index - 1], to: ids[index], .request),
                    .text("value\(index)", values[index], tone), .mark([ids[index]], tone),
                ])
            } + [.text("result", result, isStopped ? .failure : .response)]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "url", text: "", x: 0, width: 1, y: 26),
                .init(id: "result", text: "", x: 0, width: 1, y: 288, style: .note),
            ] + names.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 74 + CGFloat(index) * 42
                return [
                    .init(id: ids[index], text: names[index], x: 0.25, width: 0.5, y: y),
                    .init(id: "value\(index)", text: "", x: 0.76, width: 0.24, y: y, style: .label),
                ]
            },
            steps: [
                .init(caption: "5つの確認を、上から順に通します。", events: run(
                    "ふつうの画像のURL", url: "https://img.example.com/a.png",
                    ["https 443番", "20.0.0.10", "外部", "調べ直さない", "200"], isStopped: false,
                    result: "すべて通ったので、画像を使う"
                ), startsNewPage: true),
                .init(caption: "1で、https以外のURLを断ります。", events: run(
                    "サーバーの中のファイルを指すURL", url: "file:///etc/passwd",
                    ["file"], isStopped: true, result: "httpsではないので、断る"
                ), startsNewPage: true),
                .init(caption: "IPに変えてから見るので、3で断れます。", events: run(
                    "内部のIPを、整数で書いたURL", url: "https://167772936/users",
                    ["https 443番", "10.0.3.8", "内部"], isStopped: true, result: "内部のIPなので、接続せずに断る"
                ), startsNewPage: true),
                .init(caption: "5で、別のURLへの移動を断ります。", events: run(
                    "内部へ移動させるURL", url: "https://moved.example.net/go",
                    ["https 443番", "20.0.0.10", "外部", "調べ直さない", "302"], isStopped: true,
                    result: "200ではない → 10.0.3.8へ移動せず、失敗とする"
                ), startsNewPage: true),
            ]
        )
    }()

    private static let network = RegionDiagram(
        regions: [
            .init(title: "アプリのサブネット", x: 0, width: 0.36, y: 30, height: 74),
            .init(title: "内部のサーバー", x: 0.64, width: 0.36, y: 128, height: 92),
            .init(title: "取得専用のサブネット", x: 0, width: 0.36, y: 148, height: 72, steps: 1 ... 1, tones: [1: .response], isTitleAtBottom: true),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "アプリが、URLも取りに行く場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "app", text: "アプリ", x: 0.02, width: 0.32, y: 54, lines: 2),
                .init(id: "fetcher", text: "", x: 0.02, width: 0.32, y: 156, lines: 2),
                .init(id: "internet", text: "外部のサイト", x: 0.66, width: 0.32, y: 40),
                .init(id: "database", text: "データベース", x: 0.66, width: 0.32, y: 152),
                .init(id: "admin", text: "管理画面", x: 0.66, width: 0.32, y: 186),
                .init(id: "word", text: "サブネット：ネットワークを区切った範囲", x: 0, width: 1, y: 224, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 254, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "確認の漏れが、そのまま被害になります。", events: [
                    .link(from: "app", to: "internet", .request, label: "画像を取得"),
                    .text("app", "アプリ\nURLの確認に漏れ", .failure),
                    .together([.link(from: "app", to: "database", .failure), .mark(["database"], .failure)]),
                    .together([.link(from: "app", to: "admin", .failure), .mark(["admin"], .failure)]),
                    .text("result", "アプリから届く内部のサーバーの\nすべてに、攻撃者が接続できる", .failure),
                ]),
                .init(caption: "取りに行く処理を、別のサーバーに分けます。", events: [
                    .text("title", "取得の処理を、別のサーバーに分けた場合"),
                    .together([.link(from: "app", to: "fetcher", .request, label: "取得を頼む"), .text("fetcher", "取得の処理", .request)]),
                    .link(from: "fetcher", to: "internet", .request, label: "接続できる"),
                    .text("fetcher", "取得の処理\nURLの確認に漏れ", .failure),
                    .together([.link(from: "fetcher", to: "database", .failure, isBlocked: true), .mark(["database", "admin"], .response)]),
                    .text("result", "内部への通信を、設定で止めておく\n→ 確認に漏れがあっても届かない", .response),
                ], startsNewPage: true),
            ]
        )
    )

    private static let metadata = SequenceDiagram(
        participants: ["攻撃者", "アプリ\nAWSのEC2で動く", "メタデータ\n認証情報も返す"],
        steps: [
            .init(caption: "URLを渡すだけで、認証情報を盗めます。", events: [
                .marker("以前からの方法（IMDSv1）"),
                .message(from: 0, to: 1, "URLを渡す", detail: "169.254.169.254", tone: .failure),
                .message(from: 1, to: 2, "GET", detail: "URLを開く", tone: .failure),
                .message(from: 2, to: 1, "認証情報", detail: "GETだけで返す", tone: .failure),
                .message(from: 1, to: 0, "認証情報", detail: "盗まれて、\nAWSを操作される", tone: .failure),
            ]),
            .init(caption: "トークンを求める方法だけを、許可します。", events: [
                .marker("IMDSv2だけを許可した場合"),
                .message(from: 0, to: 1, "URLを渡す", detail: "169.254.169.254", tone: .failure),
                .message(from: 1, to: 2, "GET", detail: "トークンなし", tone: .failure),
                .note(at: 2, "先に受け取る\nトークン（鍵）が要る", tone: .response),
                .message(from: 2, to: 1, "401", detail: "断る", tone: .response),
            ], startsNewPage: true),
            .init(caption: "URLだけでは、トークンを受け取れません。", events: [
                .marker("URLしか変えられない攻撃の場合"),
                .note(at: 2, "トークンをもらうには、\n専用ヘッダー付きのPUT"),
                .message(from: 0, to: 1, "URLを渡す", detail: "169.254.169.254", tone: .failure),
                .note(at: 1, "URLを変えられても、\nアプリが送るのはGET", tone: .waiting),
                .message(from: 1, to: 2, "PUT", detail: "送れない", tone: .waiting, isLost: true),
                .note(at: 0, "トークンも認証情報も\n手に入らない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let response: BlockDiagram = {
        let ports = [("10.0.3.8:81", "Connection refused"), ("10.0.3.8:22", "SSH-2.0-…")]
        let inputs = ports.indices.map { BlockDiagram.Event.text("input\($0)", ports[$0].0) }
        /// 画面に出る文と、その下の補足
        func show(_ index: Int, _ text: String, link: String? = nil, _ tone: DiagramTone, note: String, noteTone: DiagramTone) -> [BlockDiagram.Event] {
            [
                .together([.link(from: "input\(index)", to: "screen\(index)", tone, label: link), .text("screen\(index)", text, tone)]),
                .text("note\(index)", note, noteTone),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "inputHead", text: "入力した接続先", x: 0, width: 0.36, y: 26, style: .label),
                .init(id: "screenHead", text: "画面に出るもの", x: 0.55, width: 0.45, y: 26, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 182, style: .note, lines: 2),
            ] + ports.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 54 + CGFloat(index) * 64
                return [
                    .init(id: "input\(index)", text: "", x: 0, width: 0.36, y: y),
                    .init(id: "screen\(index)", text: "", x: 0.55, width: 0.45, y: y),
                    .init(id: "note\(index)", text: "", x: 0.45, width: 0.55, y: y + 28, style: .note),
                ]
            },
            steps: [
                .init(caption: "文の違いから、内部の様子が分かります。", events:
                    [.text("title", "エラーの文を、そのまま画面に出した場合")] + inputs
                        + show(0, ports[0].1, link: "接続する", .failure, note: "81番は閉じている", noteTone: .failure)
                        + show(1, ports[1].1, link: "接続する", .failure, note: "22番でSSHが動いている", noteTone: .failure)
                        + [.text("result", "攻撃者が、番号を変えて試し、\n動いているものを見分けられる", .failure)], startsNewPage: true),
                .init(caption: "詳しい理由は、サーバーのログに残します。", events:
                    [.text("title", "画面に出す文を、1つにそろえた場合")] + inputs
                        + show(0, "取得できませんでした", link: "接続する", .response, note: "ログ：Connection refused", noteTone: .waiting)
                        + show(1, "取得できませんでした", link: "接続する", .response, note: "ログ：SSH-2.0-…", noteTone: .waiting)
                        + [.text("result", "画面の文からは、見分けられない\n詳しい理由は、ログにだけ残す", .response)], startsNewPage: true),
                .init(caption: "取得できた内容も、そのまま返しません。", events:
                    [.text("title", "画像の機能で、取得できたとき"), .text("inputHead", "届いた内容"), .text("input0", "画像"), .text("input1", "HTML")]
                        + show(0, "変換した画像", link: "読める", .response, note: "元のデータは返さない", noteTone: .response)
                        + show(1, "取得できませんでした", link: "読めない", .waiting, note: "ログ：画像ではない", noteTone: .waiting)
                        + [.text("result", "画像として読み込めたものだけを、\n利用者に返す", .response)], startsNewPage: true),
            ]
        )
    }()
}
