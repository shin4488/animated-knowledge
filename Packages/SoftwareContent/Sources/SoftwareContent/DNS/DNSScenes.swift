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
            .init(id: "question", text: "", x: 0, width: 0.52, y: 58, style: .label),
            .init(id: "client", text: "端末", x: 0, width: 0.17, y: 86),
            .init(id: "resolver", text: "リゾルバー", x: 0.27, width: 0.25, y: 86),
            .init(id: "answer", text: "", x: 0, width: 0.52, y: 114, style: .label),
            .init(id: "title", text: "権威サーバー", x: 0.67, width: 0.33, y: 0, style: .label),
            .init(id: "root", text: "ルート", x: 0.67, width: 0.33, y: 28),
            .init(id: "rootAnswer", text: "", x: 0.67, width: 0.33, y: 54, style: .label),
            .init(id: "com", text: "com", x: 0.67, width: 0.33, y: 98),
            .init(id: "comAnswer", text: "", x: 0.67, width: 0.33, y: 124, style: .label),
            .init(id: "example", text: "example.com", x: 0.67, width: 0.33, y: 168),
            .init(id: "exampleAnswer", text: "", x: 0.67, width: 0.33, y: 194, style: .label),
        ],
        steps: [
            .init(caption: "端末は、リゾルバーに1回だけ聞きます。答えを探すのは、リゾルバーの仕事です。", events: [
                .mark(["client"], .request),
                .text("question", "www.example.comのIPは？"), .mark(["question"], .request),
                .link(from: "client", to: "resolver", .request),
            ]),
            .init(caption: "ルート（最初に聞くサーバー）とcomは、IPアドレスを持たず、次に聞く相手を答えます。", events: [
                .link(from: "resolver", to: "root", .request),
                .text("rootAnswer", "① 次はcom"), .mark(["root", "rootAnswer"], .note),
                .link(from: "resolver", to: "com", .request),
                .text("comAnswer", "② 次はexample.com"), .mark(["com", "comAnswer"], .note),
            ]),
            .init(caption: "example.comの権威サーバーが、登録されたIPアドレスを答えます。リゾルバーは、答えを保存してから端末に返します。", events: [
                .link(from: "resolver", to: "example", .request),
                .text("exampleAnswer", "③ 203.0.113.10"), .mark(["example", "exampleAnswer"], .response),
                .text("answer", "保存して返す：203.0.113.10"), .mark(["answer", "resolver"], .response),
                .link(from: "resolver", to: "client", .response),
            ]),
        ]
    )

    private static let cname = BlockDiagram(
        blocks: [
            .init(id: "www", text: "www.example.com", x: 0, width: 0.5, y: 0),
            .init(id: "wwwRole", text: "自社のホスト名", x: 0.53, width: 0.47, y: 0, style: .label),
            .init(id: "cname", text: "", x: 0.3, width: 0.7, y: 34, style: .label),
            .init(id: "cdn", text: "d123.cdn.example.net", x: 0, width: 0.5, y: 68),
            .init(id: "cdnRole", text: "CDNのホスト名", x: 0.53, width: 0.47, y: 68, style: .label),
            .init(id: "a", text: "", x: 0.3, width: 0.7, y: 102, style: .label),
            .init(id: "ip", text: "", x: 0, width: 0.5, y: 136),
            .init(id: "ipRole", text: "", x: 0.53, width: 0.47, y: 136, style: .label),
        ],
        steps: [
            .init(caption: "自社が登録するのは、CDNのホスト名を指すCNAMEだけです。CDNのホスト名は、契約すると割り当てられます。", events: [
                .mark(["www", "wwwRole"], .request),
                .link(from: "www", to: "cdn", .request),
                .text("cname", "CNAME：自社が登録"), .mark(["cname"], .request),
            ]),
            .init(caption: "CDNのホスト名のAは、CDN事業者が登録します。利用者は、このIPアドレスに接続します。", events: [
                .mark(["cdn", "cdnRole"], .response),
                .link(from: "cdn", to: "ip", .response),
                .text("a", "A：CDN事業者が登録"), .mark(["a"], .response),
                .text("ip", "203.0.113.20"), .text("ipRole", "接続先のIP"), .mark(["ip", "ipRole"], .response),
            ]),
            .init(caption: "IPアドレスが変わっても、直すのはCDN事業者のAだけです。自社の作業はありません。", events: [
                .text("ip", "198.51.100.30"), .text("ipRole", "IPが変わった"), .mark(["ip", "ipRole"], .note),
                .text("a", "A：CDN事業者が変更"), .mark(["a"], .note),
                .text("cname", "CNAME：変更なし"),
            ]),
        ]
    )

    private static let cache = SequenceDiagram(
        participants: ["端末", "リゾルバー\n答えを保存", "権威サーバー\n値を登録"],
        steps: [
            .init(caption: "TTLが300なら、リゾルバーは答えを300秒間保存します。", events: [
                .message(from: 0, to: 1, "wwwのIPは？", tone: .request),
                .message(from: 1, to: 2, "wwwのIPは？", tone: .request),
                .message(from: 2, to: 1, "203.0.113.10", detail: "TTL 300", tone: .response),
                .note(at: 1, "…113.10を300秒保存"),
                .message(from: 1, to: 0, "203.0.113.10", tone: .response),
            ]),
            .init(caption: "登録を変えても、リゾルバーは保存した値を答えます。端末には、古いIPアドレスが届きます。", events: [
                .marker("保存から100秒後"),
                .note(at: 2, "…113.20に変更"),
                .message(from: 0, to: 1, "wwwのIPは？", tone: .request),
                .note(at: 1, "キャッシュは残り200秒"),
                .message(from: 1, to: 0, "203.0.113.10", detail: "古いIP", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "期限が切れると、リゾルバーは権威サーバーに聞き直します。", events: [
                .marker("保存から300秒後"),
                .note(at: 1, "期限切れ：キャッシュを消す"),
                .message(from: 0, to: 1, "wwwのIPは？", tone: .request),
                .message(from: 1, to: 2, "wwwのIPは？", tone: .request),
                .message(from: 2, to: 1, "203.0.113.20", tone: .response),
                .message(from: 1, to: 0, "203.0.113.20", detail: "新しいIP", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let negativeCache = SequenceDiagram(
        participants: ["端末", "リゾルバー\n答えを保存", "権威サーバー\n値を登録"],
        steps: [
            .init(caption: "登録する前のapi.example.comを開くと、「存在しない」という答えが保存されます。", events: [
                .note(at: 2, "apiは未登録", tone: .waiting),
                .message(from: 0, to: 1, "apiのIPは？", tone: .request),
                .message(from: 1, to: 2, "apiのIPは？", tone: .request),
                .message(from: 2, to: 1, "存在しない", detail: "NXDOMAIN", tone: .failure),
                .note(at: 1, "「存在しない」を保存"),
                .message(from: 1, to: 0, "存在しない", tone: .failure),
            ]),
            .init(caption: "すぐに登録しても、保存した答えが残っている間は「存在しない」と返ります。", events: [
                .marker("登録した直後"),
                .note(at: 2, "apiを登録", tone: .response),
                .message(from: 0, to: 1, "apiのIPは？", tone: .request),
                .note(at: 1, "キャッシュの答えを使う"),
                .message(from: 1, to: 0, "存在しない", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "保存の期限が切れると、登録したIPアドレスが返ります。", events: [
                .marker("キャッシュの期限が切れた後"),
                .message(from: 0, to: 1, "apiのIPは？", tone: .request),
                .message(from: 1, to: 2, "apiのIPは？", tone: .request),
                .message(from: 2, to: 1, "203.0.113.30", tone: .response),
                .message(from: 1, to: 0, "203.0.113.30", tone: .response),
            ]),
        ]
    )

    private static let switching: TimelineDiagram = {
        func segments(switchedAt time: Double) -> [TimelineDiagram.Segment] {
            [
                .init(start: 0, end: time, label: time < 20 ? "古い" : "古いサーバー", color: .orange),
                .init(start: time, end: 90, label: "新しいサーバー", color: .blue),
            ]
        }
        func lanes(_ a: Double, _ b: Double) -> [TimelineDiagram.Lane] {
            [
                .init(name: "登録値", segments: segments(switchedAt: 10)),
                .init(name: "利用者A", segments: segments(switchedAt: a)),
                .init(name: "利用者B", segments: segments(switchedAt: b)),
            ]
        }
        return TimelineDiagram(
            groups: [
                .init(title: "TTL 60分のまま変更", lanes: lanes(35, 65), result: "移るまで最大60分"),
                .init(title: "TTLを60秒にしてから変更", lanes: lanes(10.5, 11), result: "移るまで約1分"),
            ],
            steps: [
                .init(caption: "10分の時点で登録値を変えても、利用者は保存された答えを使い、古いサーバーに接続します。", group: 0, until: 30, motion: 1.8),
                .init(caption: "移る時刻は、リゾルバーが答えを保存した時刻で変わります。それまで、新旧の両方にアクセスが来ます。", group: 0, until: 90, motion: 2.6),
                .init(caption: "先にTTLを短くし、前のTTLの60分を待ってから変えると、全員がほぼ同時に移ります。", group: 1, until: 90, motion: 3),
            ],
            end: 90,
            axisLabel: "経過時間（全体で90分）"
        )
    }()

    private static let troubleshooting = SequenceDiagram(
        participants: ["端末", "リゾルバー", "権威サーバー"],
        steps: [
            .init(caption: "権威サーバーに直接聞き、登録した値を確かめます。違えば、登録を直します。", events: [
                .note(at: 2, "① 登録は正しい？"),
                .message(from: 0, to: 2, "dig @権威サーバー", tone: .request),
                .message(from: 2, to: 0, "203.0.113.20（正しい）", tone: .response),
            ]),
            .init(caption: "次に、いつも使うリゾルバーに聞きます。古い値なら、TTLの秒数だけ待ちます。", events: [
                .note(at: 1, "② キャッシュが古い？"),
                .message(from: 0, to: 1, "dig", tone: .request),
                .message(from: 1, to: 0, "203.0.113.10", detail: "古い・TTL 1200", tone: .failure),
                .note(at: 1, "1200秒待つ"),
            ]),
            .init(caption: "digは正しいのにアプリだけ失敗するなら、端末を調べます。digは、ふつうhostsファイルとOSのキャッシュを見ません。", events: [
                .note(at: 0, "③ 端末だけ違う？"),
                .message(from: 0, to: 1, "dig", tone: .request),
                .message(from: 1, to: 0, "203.0.113.20", detail: "正しい", tone: .response),
                .note(at: 0, "アプリだけ失敗：hosts・OSのキャッシュを見る", tone: .failure),
            ], startsNewPage: true),
        ]
    )
}
