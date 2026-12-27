import KnowledgeUI
import SwiftUI

/// DNS の記事に差し込むアニメーション。IP アドレスと時間は、説明のための例
enum DNSScenes {
    static let all: [KnowledgeScene] = [
        resolution.scene(id: "dns-resolution"),
        cname.scene(id: "dns-cname"),
        cache.scene(id: "dns-cache"),
        negativeCache.scene(id: "dns-negative-cache"),
        switching.scene(id: "dns-switching"),
        troubleshooting.scene(id: "dns-troubleshooting"),
    ]

    private static let resolution = BlockDiagram(
        blocks: [
            .init(id: "word", text: "名前解決：ホスト名から\nIPアドレスを調べる", x: 0, width: 0.46, y: 0, style: .label, lines: 2),
            .init(id: "title", text: "権威サーバー\n担当する範囲の情報を持つ", x: 0.54, width: 0.46, y: 0, style: .label, lines: 2),
            .init(id: "root", text: "ルート（最初）", x: 0.64, width: 0.36, y: 46),
            .init(id: "rootAnswer", text: "", x: 0.64, width: 0.36, y: 76, style: .note, lines: 2),
            .init(id: "com", text: "com", x: 0.64, width: 0.36, y: 134),
            .init(id: "comAnswer", text: "", x: 0.64, width: 0.36, y: 164, style: .note, lines: 2),
            .init(id: "example", text: "example.com", x: 0.64, width: 0.36, y: 222),
            .init(id: "exampleAnswer", text: "", x: 0.64, width: 0.36, y: 252, style: .note, lines: 2),
            .init(id: "resolverNote", text: "", x: 0, width: 0.46, y: 80, style: .note, lines: 2),
            .init(id: "resolver", text: "リゾルバー\n代わりに調べる", x: 0, width: 0.46, y: 126, lines: 2),
            .init(id: "client", text: "端末\n接続先のIPを知りたい", x: 0, width: 0.46, y: 252, lines: 2),
            // 質問と答えの矢印を、左右に分けて引くための位置
            .init(id: "resolverIn", text: "", x: 0.07, width: 0.2, y: 126, lines: 2),
            .init(id: "clientOut", text: "", x: 0.07, width: 0.2, y: 252, lines: 2),
            .init(id: "resolverOut", text: "", x: 0.3, width: 0.2, y: 126, lines: 2),
            .init(id: "clientIn", text: "", x: 0.3, width: 0.2, y: 252, lines: 2),
        ],
        steps: [
            .init(caption: "端末が聞く相手は、リゾルバーだけです。", events: [
                .together([.link(from: "clientOut", to: "resolverIn", .request, label: "www.example.com\nのIPアドレスは？"), .mark(["client", "resolver"], .request)]),
                .text("resolverNote", "回線事業者、会社、クラウド\nなどが用意するサーバー", .waiting),
            ]),
            .init(caption: "ルートとcomは、次に聞く相手を教えます。", events: [
                .together([.link(from: "resolver", to: "root", .request, label: "1. 聞く"), .mark(["root"], .request)]),
                .text("rootAnswer", "IPは知らない\n次はcomに聞く"),
                .together([.link(from: "resolver", to: "com", .request, label: "2. 聞く"), .mark(["com"], .request)]),
                .text("comAnswer", "IPは知らない\n次はexample.com"),
            ]),
            .init(caption: "最後のサーバーが、IPアドレスを答えます。", events: [
                .together([.link(from: "resolver", to: "example", .request, label: "3. 聞く"), .mark(["example"], .request)]),
                .text("exampleAnswer", "登録されたIP\n203.0.113.10", .response),
                .text("resolver", "リゾルバー\n答えを保存する", .response),
                .together([.link(from: "resolverOut", to: "clientIn", .response, label: "答える"), .text("client", "端末\n203.0.113.10に接続", .response)]),
            ]),
        ]
    )

    private static let cname = RegionDiagram(
        regions: [
            .init(title: "自社が登録する", x: 0, width: 1, y: 28, height: 62),
            .init(title: "CDN事業者が登録する", x: 0, width: 1, y: 142, height: 74),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "自社のサイトを、CDNから配信する例", x: 0, width: 1, y: 0, style: .label),
                .init(id: "wwwNote", text: "", x: 0.02, width: 0.44, y: 56, style: .note),
                .init(id: "www", text: "www.example.com", x: 0.5, width: 0.48, y: 56),
                .init(id: "cdnNote", text: "", x: 0.02, width: 0.44, y: 168, style: .note, lines: 2),
                .init(id: "cdn", text: "d123.cdn.example.net", x: 0.5, width: 0.48, y: 175),
                .init(id: "ipNote", text: "", x: 0.02, width: 0.44, y: 268, style: .note, lines: 2),
                .init(id: "ip", text: "CDNのサーバー\n203.0.113.20", x: 0.5, width: 0.48, y: 268, lines: 2),
            ],
            steps: [
                .init(caption: "自社は、CDNのホスト名を登録します。", events: [
                    .mark(["www"], .request),
                    .together([.link(from: "www", to: "cdn", .request, label: "CNAME：別のホスト名を指す"), .mark(["cdn"], .request)]),
                    .text("cdnNote", "CDN（配信サービス）の\n契約で割り当てられた名前"),
                    .text("wwwNote", "登録はこの1件だけ", .request),
                ]),
                .init(caption: "IPアドレスは、CDN事業者が登録します。", events: [
                    .together([.link(from: "cdn", to: "ip", .response, label: "A：IPアドレスを指す"), .mark(["ip"], .response)]),
                    .text("ipNote", "利用者は\nここに接続する", .response),
                ]),
                .init(caption: "CDNのIPアドレスが変わった場合を見ます。", events: [
                    .together([.text("ip", "CDNのサーバー\n198.51.100.30", .note), .text("ipNote", "サーバーのIPが\n変わった", .note)]),
                    .together([.link(from: "cdn", to: "ip", .note, label: "A：新しいIPに直す"), .text("cdnNote", "直すのは\nCDN事業者だけ", .note)]),
                    .together([.link(from: "www", to: "cdn", .response, label: "CNAME：そのまま使える"), .text("wwwNote", "自社の作業はない", .response)]),
                    .text("ipNote", "利用者は\n新しいIPに接続する", .response),
                ], startsNewPage: true),
            ]
        )
    )

    private static let participants = ["端末", "リゾルバー\n代わりに調べる", "権威サーバー\n登録した値を持つ"]

    private static let cache = SequenceDiagram(
        participants: participants,
        steps: [
            .init(caption: "答えを保存する時間は、TTLで決まります。", events: [
                .marker("www.example.com のIPを調べる"),
                .message(from: 0, to: 1, "wwwのIPは？", tone: .request),
                .message(from: 1, to: 2, "wwwのIPは？", tone: .request),
                .message(from: 2, to: 1, "203.0.113.10", detail: "TTL 300\n保存してよい秒数", tone: .response),
                .note(at: 1, "300秒保存して、使い回す\n（キャッシュ）"),
                .message(from: 1, to: 0, "203.0.113.10", tone: .response),
            ]),
            .init(caption: "登録を変えても、すぐには伝わりません。", events: [
                .marker("保存から100秒後"),
                .note(at: 2, "登録を変更\n203.0.113.20"),
                .message(from: 0, to: 1, "wwwのIPは？", tone: .request),
                .note(at: 1, "保存した答えを使う\nあと200秒は聞き直さない"),
                .message(from: 1, to: 0, "203.0.113.10", detail: "変更前のIP", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "期限が切れると、新しい値が届きます。", events: [
                .marker("保存から300秒後"),
                .note(at: 1, "期限切れ\n保存した答えを消す"),
                .message(from: 0, to: 1, "wwwのIPは？", tone: .request),
                .message(from: 1, to: 2, "wwwのIPは？", detail: "聞き直す", tone: .request),
                .message(from: 2, to: 1, "203.0.113.20", tone: .response),
                .message(from: 1, to: 0, "203.0.113.20", detail: "変更後のIP", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let negativeCache = SequenceDiagram(
        participants: participants,
        steps: [
            .init(caption: "登録する前に開くと、「存在しない」と返ります。", events: [
                .marker("登録する前に api.example.com を開く"),
                .note(at: 2, "apiは未登録", tone: .waiting),
                .message(from: 0, to: 1, "apiのIPは？", tone: .request),
                .message(from: 1, to: 2, "apiのIPは？", tone: .request),
                .message(from: 2, to: 1, "存在しない", detail: "NXDOMAIN", tone: .failure),
                .note(at: 1, "「存在しない」も\n答えとして保存する"),
                .message(from: 1, to: 0, "存在しない", tone: .failure),
            ]),
            .init(caption: "登録しても、しばらくは開けません。", events: [
                .marker("直後に登録して、もう一度開く"),
                .note(at: 2, "apiを登録\n203.0.113.30", tone: .response),
                .message(from: 0, to: 1, "apiのIPは？", tone: .request),
                .note(at: 1, "保存した答えを使い\n聞き直さない"),
                .message(from: 1, to: 0, "存在しない", detail: "登録したのに\n開けない", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "期限が切れると、開けるようになります。", events: [
                .marker("保存した答えの期限が切れた後"),
                .message(from: 0, to: 1, "apiのIPは？", tone: .request),
                .message(from: 1, to: 2, "apiのIPは？", detail: "聞き直す", tone: .request),
                .message(from: 2, to: 1, "203.0.113.30", tone: .response),
                .message(from: 1, to: 0, "203.0.113.30", detail: "開ける", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let switching: TimelineDiagram = {
        let old = DiagramTone.note.color, new = DiagramTone.request.color, mixed = DiagramTone.failure.color, work = DiagramTone.response.color
        func user(_ name: String, movedAt move: Double, late: String) -> TimelineDiagram.Lane {
            .init(name: name, segments: [
                .init(start: 0, end: 12, label: "古い", color: old),
                .init(start: 12, end: move, label: late, color: mixed),
                .init(start: move, end: 130, label: "新しいサーバーに接続", color: new),
            ])
        }
        return TimelineDiagram(
            groups: [
                .init(title: "TTL（保存時間）が60分のまま変える", lanes: [
                    .init(name: "登録", segments: [
                        .init(start: 0, end: 12, label: "古い", color: old),
                        .init(start: 12, end: 130, label: "新しいIPに変更", color: new),
                    ]),
                    user("利用者A", movedAt: 67, late: "古い答えの残り55分"),
                    user("利用者B", movedAt: 37, late: "残り25分"),
                    .init(name: "", segments: [
                        .init(start: 12, end: 67, label: "新旧の両方に接続が来る", color: mixed, style: .text),
                    ]),
                ], result: "移るまで最大60分"),
                .init(title: "先にTTLを60秒にする（数字は手順）", lanes: [
                    .init(name: "TTL", segments: [
                        .init(start: 0, end: 12, label: "60分", color: .gray),
                        .init(start: 12, end: 84, label: "1. 60秒に短くする", color: work),
                        .init(start: 84, end: 130, label: "6. 60分に戻す", color: .gray),
                    ]),
                    .init(name: "登録", segments: [
                        .init(start: 0, end: 12, label: "古い", color: old),
                        .init(start: 12, end: 72, label: "2. 前の60分だけ待つ", color: old),
                        .init(start: 72, end: 130, label: "4. 新しいIPに変更", color: new),
                    ]),
                    .init(name: "新しい側", segments: [
                        .init(start: 18, end: 72, label: "3. 動作を確かめる", color: work),
                        .init(start: 72, end: 130, label: "接続が来る", color: new),
                    ]),
                    .init(name: "古い側", segments: [
                        .init(start: 0, end: 73, label: "接続が来る", color: old),
                        .init(start: 73, end: 130, label: "5. 接続0件で止める", color: .gray),
                    ]),
                    .init(name: "", segments: [
                        .init(start: 12, end: 130, label: "古い答えは60秒で消える → ほぼ同時に移る", color: work, style: .text),
                    ]),
                ], result: "移るまで約1分"),
            ],
            steps: [
                .init(caption: "登録を変えても、保存された古い答えが残ります。", group: 0, until: 67),
                .init(caption: "使うリゾルバーが違うと、答えの残り時間も違います。", group: 0, until: 130),
                .init(caption: "TTLを短くする前の答えが、消えるのを待ちます。", group: 1, until: 72),
                .init(caption: "登録を変えると、1分ほどで新しいサーバーに移ります。", group: 1, until: 130),
            ],
            end: 130,
            axisLabel: "経過時間（全体で130分）"
        )
    }()

    private static let troubleshooting = SequenceDiagram(
        participants: participants,
        steps: [
            .init(caption: "まず、登録した値そのものを確かめます。", events: [
                .note(at: 0, "正しいサーバーにつながらない", tone: .failure),
                .marker("1. 登録した値は正しいか"),
                .message(from: 0, to: 2, "dig @権威サーバー", detail: "DNSに聞くコマンドで、直接聞く", tone: .request),
                .message(from: 2, to: 0, "203.0.113.20", detail: "正しい（違えば登録を直す）", tone: .response),
            ]),
            .init(caption: "次に、いつも使うリゾルバーに聞きます。", events: [
                .marker("2. 保存された答えが古くないか"),
                .message(from: 0, to: 1, "dig", detail: "リゾルバーに\n聞く", tone: .request),
                .message(from: 1, to: 0, "203.0.113.10", detail: "古い値\nTTL 1200", tone: .failure),
                .note(at: 1, "保存した答えが残っている\n→ 1200秒待つ"),
            ]),
            .init(caption: "digが正しければ、残りは端末の中です。", events: [
                .marker("3. 端末の中に違う答えがないか"),
                .message(from: 0, to: 1, "dig", tone: .request),
                .message(from: 1, to: 0, "203.0.113.20", detail: "正しい", tone: .response),
                .note(at: 0, "それでもアプリは失敗する", tone: .failure),
                .note(at: 0, "アプリは、端末の中の答えも使う\nhostsファイル（自分で登録）\nOSのキャッシュ（保存した答え）"),
                .note(at: 0, "digは、ふつうこの2つを見ない\n→ 別に調べる", tone: .waiting),
            ], startsNewPage: true),
        ]
    )
}
