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

    private static let flow = RegionDiagram(
        regions: [
            .init(title: "インターネット", x: 0, width: 0.4, y: 40, height: 132),
            .init(title: "社内のネットワーク", x: 0.58, width: 0.42, y: 40, height: 132),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "url", text: "", x: 0, width: 1, y: 0),
                .init(id: "user", text: "利用者", x: 0.03, width: 0.34, y: 72),
                .init(id: "image", text: "画像サイト", x: 0.03, width: 0.34, y: 132),
                .init(id: "app", text: "アプリ", x: 0.61, width: 0.36, y: 72),
                .init(id: "admin", text: "管理画面", x: 0.61, width: 0.36, y: 132),
                .init(id: "result", text: "", x: 0, width: 1, y: 178, style: .label),
            ],
            steps: [
                .init(caption: "画像のURLを受け取り、アプリが取りに行く機能です。ふだんは、外部の画像サイトに接続し、画像を利用者に返します。", events: [
                    .text("url", "URL：https://img.example.com/a.png"),
                    .link(from: "user", to: "app", .request), .mark(["app"], .request),
                    .link(from: "app", to: "image", .request), .mark(["image"], .response),
                    .text("result", "利用者に、画像が返る"), .mark(["result"], .response),
                ], secondsPerEvent: 0.5),
                .init(caption: "管理画面は、社内のネットワークの中からだけ使えます。外から直接接続しようとしても、届きません。", events: [
                    .link(from: "user", to: "admin", .failure, isBlocked: true),
                ], startsNewPage: true, secondsPerEvent: 1.2),
                .init(caption: "管理画面のURLを入力すると、社内にあるアプリが代わりに接続します。画像の代わりに、管理画面の内容が利用者に返ります。", events: [
                    .text("url", "URL：http://10.0.3.8/users"), .mark(["url"], .failure),
                    .link(from: "user", to: "app", .failure), .mark(["app"], .failure),
                    .link(from: "app", to: "admin", .failure), .mark(["admin"], .failure),
                    .text("result", "利用者に、社内の情報が返る"), .mark(["result"], .failure),
                ], startsNewPage: true, secondsPerEvent: 0.5),
            ]
        )
    )

    private static let targets = RegionDiagram(
        regions: [.init(title: "アプリが動くサーバー", x: 0, width: 0.42, y: 0, height: 128)],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "app", text: "アプリ", x: 0.03, width: 0.36, y: 30),
                .init(id: "own", text: "127.0.0.1", x: 0.03, width: 0.36, y: 76),
                .init(id: "ownNote", text: "管理用のポート", x: 0.03, width: 0.36, y: 100, style: .label),
                .init(id: "inside", text: "10.0.3.8", x: 0.58, width: 0.42, y: 30),
                .init(id: "insideNote", text: "内部のサーバー", x: 0.58, width: 0.42, y: 5, style: .label),
                .init(id: "meta", text: "169.254.169.254", x: 0.58, width: 0.42, y: 100),
                .init(id: "metaNote", text: "クラウドのメタデータ", x: 0.55, width: 0.45, y: 75, style: .label),
                .init(id: "key", text: "", x: 0.58, width: 0.42, y: 160),
                .init(id: "attacker", text: "", x: 0.03, width: 0.36, y: 160),
                .init(id: "attackerNote", text: "", x: 0, width: 0.42, y: 184, style: .label),
            ],
            steps: [
                .init(caption: "1つ目は、アプリと同じサーバー（127.0.0.1）です。このアドレスだけで待ち受けるポートは、外から届かず、アプリから届きます。", events: [
                    .link(from: "app", to: "own", .failure), .mark(["own", "ownNote"], .failure),
                ]),
                .init(caption: "2つ目は、内部のサーバーです。「社内からの接続なら安全」と考えて、ログインなしで使えるものが狙われます。", events: [
                    .link(from: "app", to: "inside", .failure), .mark(["inside", "insideNote"], .failure),
                ]),
                .init(caption: "3つ目は、サーバーの設定を返すメタデータです。AWSの仮想サーバーEC2では、割り当てた権限の、一時的な認証情報も返ります。", events: [
                    .link(from: "app", to: "meta", .failure), .mark(["meta", "metaNote"], .failure),
                    .text("key", "一時的な認証情報"), .link(from: "meta", to: "key", .failure), .mark(["key"], .failure),
                ], secondsPerEvent: 0.5),
                .init(caption: "認証情報が漏れると、攻撃者は自分のPCから、その権限の範囲でクラウドを操作できます。", events: [
                    .text("attacker", "攻撃者のPC"), .link(from: "key", to: "attacker", .failure), .mark(["attacker"], .failure),
                    .text("attackerNote", "クラウドを操作できる"), .mark(["attackerNote"], .failure),
                ]),
            ]
        )
    )

    private static let choice: BlockDiagram = {
        let rows = [
            ("数か所に決まっている", "番号", "URLは、コードに書く"),
            ("決まったサイトだけ", "URL", "ホスト名を、一覧と比べる"),
            ("利用者が自由に決める", "URL", "接続先のIPを、確かめる"),
        ]
        func events(_ index: Int, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            [
                .mark(["case\(index)"], .request),
                .text("input\(index)", rows[index].1), .link(from: "case\(index)", to: "input\(index)", .request), .mark(["input\(index)"], tone),
                .text("check\(index)", rows[index].2), .mark(["check\(index)"], tone),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "caseHead", text: "接続先", x: 0, width: 0.5, y: 0, style: .label),
                .init(id: "inputHead", text: "利用者から受け取る値", x: 0.56, width: 0.44, y: 0, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(index) * 62
                return [
                    .init(id: "case\(index)", text: rows[index].0, x: 0, width: 0.5, y: y),
                    .init(id: "input\(index)", text: "", x: 0.68, width: 0.2, y: y),
                    .init(id: "check\(index)", text: "", x: 0.5, width: 0.5, y: y + 26, style: .label),
                ]
            },
            steps: [
                .init(caption: "接続先が数か所なら、URLを受け取らず、番号で選ばせます。利用者は、接続先を変えられません。", events: events(0, .response), secondsPerEvent: 0.4),
                .init(caption: "決まったサイトだけなら、許可するホスト名の一覧をコードに書き、一致したときだけ接続します。", events: events(1, .response), secondsPerEvent: 0.4),
                .init(caption: "Webhookのように、どのサイトも指定できる機能では、一覧を作れません。接続するIPアドレスを確かめ、ネットワークでも制限します。", events: events(2, .note), secondsPerEvent: 0.4),
            ]
        )
    }()

    private static let host = MessageDiagram(
        messages: [
            .init(title: "URLの例1", parts: [
                .init(name: "スキーム", lines: ["https://"], color: .gray),
                .init(name: "ユーザー名", lines: ["img.example.com@"], color: .orange),
                .init(name: "ホスト名", lines: ["evil.example"], color: .red),
                .init(name: "パス", lines: ["/a.png"], color: .gray),
            ]),
            .init(title: "URLの例2", parts: [
                .init(name: "スキーム", lines: ["https://"], color: .gray),
                .init(name: "ホスト名", lines: ["img.example.com.evil.example"], color: .red),
                .init(name: "パス", lines: ["/a.png"], color: .gray),
            ]),
        ],
        steps: [
            .init(caption: "「https://img.example.com で始まる」という確認を通るURLです。けれども、@の前はホスト名ではなく、ユーザー名です。", message: 0, parts: [0, 1]),
            .init(caption: "接続するのは、@の後ろにある、攻撃者のevil.exampleです。", message: 0, parts: [2, 3]),
            .init(caption: "こちらも同じ文字で始まりますが、ホスト名は/の手前まで続きます。取り出したホスト名の全体を、一覧と比べます。", message: 1, parts: [0, 1, 2]),
        ]
    )

    private static let notation: BlockDiagram = {
        let rows = [("10.0.3.8", "断る"), ("167772936", "通る"), ("inside.example.net", "通る")]
        func pass(_ index: Int) -> [BlockDiagram.Event] {
            [
                .mark(["input\(index)"], .failure),
                .link(from: "input\(index)", to: "check\(index)", .failure), .text("check\(index)", rows[index].1), .mark(["check\(index)"], .failure),
                .link(from: "check\(index)", to: "target\(index)", .failure), .text("target\(index)", "10.0.3.8"), .mark(["target\(index)"], .failure),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "inputHead", text: "URLのホスト名", x: 0, width: 0.42, y: 0, style: .label),
                .init(id: "checkHead", text: "文字の確認", x: 0.46, width: 0.24, y: 0, style: .label),
                .init(id: "targetHead", text: "接続先", x: 0.76, width: 0.24, y: 0, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(index) * 40
                return [
                    .init(id: "input\(index)", text: rows[index].0, x: 0, width: 0.42, y: y),
                    .init(id: "check\(index)", text: "", x: 0.5, width: 0.16, y: y),
                    .init(id: "target\(index)", text: "", x: 0.76, width: 0.24, y: y),
                ]
            },
            steps: [
                .init(caption: "ホスト名が「10.」で始まれば断る、という確認です。ふつうの書き方のIPアドレスは断れます。", events: [
                    .mark(["input0"], .failure),
                    .link(from: "input0", to: "check0", .request), .text("check0", rows[0].1), .mark(["check0"], .response),
                ]),
                .init(caption: "同じIPアドレスは、1つの整数でも書けます。文字の確認は通りますが、OSの変換で10.0.3.8になり、内部に接続します。", events: pass(1), secondsPerEvent: 0.45),
                .init(caption: "攻撃者は、自分のドメイン名に内部のIPアドレスを登録できます。文字列では分からないため、変換した後のIPアドレスで確かめます。", events: pass(2), secondsPerEvent: 0.45),
            ]
        )
    }()

    private static let rebinding = SequenceDiagram(
        participants: ["アプリ", "攻撃者の\nDNS", "外部の\nサーバー", "内部の\nサーバー"],
        steps: [
            .init(caption: "接続の前に、DNSで名前をIPアドレスに変えて確かめます。攻撃者のDNSは、1回目には外部のIPアドレスを答えます。", events: [
                .message(from: 0, to: 1, "1回目", tone: .request),
                .message(from: 1, to: 0, "外部のIP", tone: .response),
                .note(at: 0, "確認：外部なので許可", tone: .response),
            ]),
            .init(caption: "次に、元のURLをHTTPのライブラリに渡します。ライブラリは、接続のために名前をもう一度調べ、内部のIPアドレスを受け取ります。", events: [
                .message(from: 0, to: 1, "2回目", tone: .request),
                .message(from: 1, to: 0, "内部のIP", tone: .failure),
            ]),
            .init(caption: "確かめたのは1回目の答えで、接続に使うのは2回目の答えです。確認していない、内部のサーバーにつながります。", events: [
                .message(from: 0, to: 3, "接続", tone: .failure),
                .note(at: 3, "社内の情報", tone: .failure),
            ]),
            .init(caption: "名前を調べるのは1回だけにし、確かめたIPアドレスにそのまま接続します。後から答えが変わっても、接続先は変わりません。", events: [
                .message(from: 0, to: 1, "1回だけ", tone: .request),
                .message(from: 1, to: 0, "外部のIP", tone: .response),
                .note(at: 0, "確認：外部なので許可", tone: .response),
                .message(from: 0, to: 2, "確かめたIPに接続", tone: .request),
            ], startsNewPage: true),
        ]
    )

    private static let redirect = SequenceDiagram(
        participants: ["アプリ", "外部の\nサーバー", "内部の\nサーバー"],
        steps: [
            .init(caption: "確かめたとおりに、外部のサーバーへ接続しました。返ってきたのは、内部のURLへ移動させる302です。", events: [
                .message(from: 0, to: 1, "GET /go", tone: .request),
                .message(from: 1, to: 0, "302", detail: "→ 10.0.3.8", tone: .failure),
            ]),
            .init(caption: "リダイレクト先へ自動で進むライブラリでは、移動先を確かめないまま、内部のサーバーに接続します。", events: [
                .message(from: 0, to: 2, "GET /users", tone: .failure),
                .message(from: 2, to: 0, "社内の情報", tone: .failure),
            ]),
            .init(caption: "自動リダイレクトを止めます。移動が必要な機能では、リダイレクト先のURLも、最初のURLと同じ確認を通してから接続します。", events: [
                .message(from: 0, to: 1, "GET /go", tone: .request),
                .message(from: 1, to: 0, "302", detail: "→ 10.0.3.8", tone: .failure),
                .note(at: 0, "移動先も、最初から確かめる", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let checks: BlockDiagram = {
        let names = ["1 スキームとポート", "2 名前を1回調べる", "3 外部のIPか", "4 そのIPに接続", "5 200の応答か"]
        let ids = names.indices.map { "check\($0)" }
        let links = names.indices.dropFirst().map { BlockDiagram.Event.link(from: "check\($0 - 1)", to: "check\($0)", .request) }
        /// 1から順に通り、`index` で止まる例
        func stop(at index: Int, url: String, _ reason: String) -> [BlockDiagram.Event] {
            [.text("url", url), .link(from: "url", to: ids[0], .request)] + links.prefix(index) + (index > 0 ? [.mark(Array(ids.prefix(index)), .response)] : [])
                + [.mark([ids[index]], .failure), .text("reason\(index)", reason), .mark(["reason\(index)"], .failure)]
        }
        return BlockDiagram(
            blocks: [.init(id: "url", text: "", x: 0, width: 0.72, y: 0)] + names.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 46 + CGFloat(index) * 42
                return [
                    .init(id: ids[index], text: names[index], x: 0.12, width: 0.48, y: y),
                    .init(id: "reason\(index)", text: "", x: 0.61, width: 0.39, y: y, style: .label),
                ]
            },
            steps: [
                .init(caption: "ふつうの画像のURLは、上から順に、5つの段階を通ります。名前を調べるのは2だけで、4では調べ直しません。", events:
                    [.text("url", "https://img.example.com/a.png"), .link(from: "url", to: ids[0], .request)] + links + [.mark(ids, .response)], secondsPerEvent: 0.45),
                .init(caption: "1では、サーバーのファイルを指すfileなど、使わないスキームを断ります。", events: stop(at: 0, url: "file:///etc/passwd", "file は使わない"), startsNewPage: true),
                .init(caption: "3では、整数で書いたIPアドレスも、内部を指すドメイン名も、変換した後の同じ値で断れます。", events: stop(at: 2, url: "https://167772936/users", "10.0.3.8 は内部"), startsNewPage: true),
                .init(caption: "5では、内部へ移動させる302を、移動せずに失敗として扱います。", events: stop(at: 4, url: "https://moved.example.net/go", "302 → 10.0.3.8"), startsNewPage: true),
            ]
        )
    }()

    private static let network = RegionDiagram(
        regions: [
            .init(title: "アプリのサブネット", x: 0, width: 0.44, y: 0, height: 60),
            .init(title: "取得専用のサブネット", x: 0, width: 0.44, y: 100, height: 60, steps: 1 ... 1, tones: [1: .response], isTitleAtBottom: true),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "app", text: "アプリ", x: 0.04, width: 0.36, y: 26),
                .init(id: "fetcher", text: "", x: 0.04, width: 0.36, y: 110),
                .init(id: "database", text: "データベース", x: 0.64, width: 0.36, y: 0),
                .init(id: "admin", text: "管理画面", x: 0.64, width: 0.36, y: 52),
                .init(id: "internet", text: "外部のサイト", x: 0.64, width: 0.36, y: 110),
                .init(id: "note", text: "", x: 0, width: 1, y: 164, style: .label),
            ],
            steps: [
                .init(caption: "アプリがURLも取りに行く構成では、確認に漏れがあると、アプリから届く内部のサーバーのすべてに接続されます。", events: [
                    .link(from: "app", to: "internet", .request),
                    .link(from: "app", to: "admin", .failure), .link(from: "app", to: "database", .failure),
                    .mark(["admin", "database"], .failure),
                    .text("note", "確認の漏れが、そのまま被害になる"), .mark(["note"], .failure),
                ]),
                .init(caption: "URLを取りに行く処理を、別のサーバーに分けます。外部には接続でき、内部には接続できない設定にします。", events: [
                    .text("fetcher", "取得の処理"), .mark(["fetcher"], .response),
                    .link(from: "app", to: "fetcher", .request),
                    .link(from: "fetcher", to: "internet", .request),
                    .link(from: "fetcher", to: "admin", .failure, isBlocked: true),
                    .text("note", "漏れがあっても、内部には届かない"), .mark(["note"], .response),
                ], startsNewPage: true),
            ]
        )
    )

    private static let metadata = SequenceDiagram(
        participants: ["攻撃者", "アプリ", "メタデータ"],
        steps: [
            .init(caption: "以前からある取得方法のIMDSv1では、GETを1回送るだけで認証情報が返ります。URLを変えられるだけのSSRFで、盗まれます。", events: [
                .message(from: 0, to: 1, "URL", detail: "169.254…", tone: .failure),
                .message(from: 1, to: 2, "GET", tone: .failure),
                .message(from: 2, to: 1, "認証情報", tone: .failure),
                .message(from: 1, to: 0, "認証情報", tone: .failure),
            ], secondsPerEvent: 0.7),
            .init(caption: "先にトークンを受け取る方式のIMDSv2だけを許可すると、トークンのないGETは、401で断られます。", events: [
                .message(from: 0, to: 1, "URL", detail: "169.254…", tone: .failure),
                .message(from: 1, to: 2, "GET", detail: "トークンなし", tone: .failure),
                .message(from: 2, to: 1, "401", tone: .response),
            ], startsNewPage: true),
            .init(caption: "トークンを受け取るには、専用のヘッダーを付けたPUTが要ります。URLしか変えられない攻撃では、このPUTを送らせることができません。", events: [
                .note(at: 1, "変えられるのは、URLだけ"),
                .message(from: 1, to: 2, "PUT", tone: .waiting, isLost: true),
            ]),
        ]
    )

    private static let response: BlockDiagram = {
        let ports = [("10.0.3.8:81", "Connection refused"), ("10.0.3.8:22", "SSH-2.0-…")]
        let inputs = [BlockDiagram.Event.text("inputHead", "入力した接続先")] + ports.indices.map { .text("input\($0)", ports[$0].0) }
        return BlockDiagram(
            blocks: [
                .init(id: "inputHead", text: "", x: 0, width: 0.38, y: 0, style: .label),
                .init(id: "screenHead", text: "画面に出るもの", x: 0.48, width: 0.52, y: 0, style: .label),
            ] + ports.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 26 + CGFloat(index) * 58
                return [
                    .init(id: "input\(index)", text: "", x: 0, width: 0.38, y: y),
                    .init(id: "screen\(index)", text: "", x: 0.48, width: 0.52, y: y),
                    .init(id: "note\(index)", text: "", x: 0.4, width: 0.6, y: y + 26, style: .label),
                ]
            },
            steps: [
                .init(caption: "エラーの文をそのまま画面に出すと、閉じているポートと、何かが動いているポートを見分けられます。", events: inputs + [
                    .link(from: "input0", to: "screen0", .failure), .text("screen0", ports[0].1), .mark(["screen0"], .failure),
                    .text("note0", "閉じている"),
                    .link(from: "input1", to: "screen1", .failure), .text("screen1", ports[1].1), .mark(["screen1"], .failure),
                    .text("note1", "SSHが動いている"), .mark(["note1"], .failure),
                ], startsNewPage: true, secondsPerEvent: 0.4),
                .init(caption: "画面に出す文を、1つにそろえます。詳しい理由は、サーバーのログに残します。", events: inputs + [
                    .link(from: "input0", to: "screen0", .request), .text("screen0", "取得できませんでした"), .mark(["screen0"], .response),
                    .text("note0", "ログ：Connection refused"),
                    .link(from: "input1", to: "screen1", .request), .text("screen1", "取得できませんでした"), .mark(["screen1"], .response),
                    .text("note1", "ログ：SSH-2.0-…"),
                ], startsNewPage: true, secondsPerEvent: 0.4),
                .init(caption: "取得できたときも、届いた内容をそのまま返しません。画像の機能なら、画像として読み込めたものだけを、変換して返します。", events: [
                    .text("inputHead", "届いた内容"), .text("input0", "画像"), .text("input1", "HTML"),
                    .link(from: "input0", to: "screen0", .response), .text("screen0", "変換した画像"), .mark(["screen0"], .response),
                    .link(from: "input1", to: "screen1", .request), .text("screen1", "取得できませんでした"), .mark(["screen1"], .response),
                    .text("note1", "ログ：画像ではない"),
                ], startsNewPage: true, secondsPerEvent: 0.4),
            ]
        )
    }()
}
