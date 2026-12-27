import KnowledgeUI
import SwiftUI

/// プロキシの記事に差し込むアニメーション。IP アドレスと時間は、説明のための例
enum ProxyScenes {
    static let all: [KnowledgeScene] = [
        types.scene(id: "proxy-types"),
        layers.scene(id: "proxy-layers"),
        headers.scene(id: "proxy-headers"),
        balancing.scene(id: "proxy-balancing"),
        healthCheck.scene(id: "proxy-health-check"),
        draining.scene(id: "proxy-draining"),
        timeout.scene(id: "proxy-timeout"),
    ]

    private static let types = RegionDiagram(
        regions: [
            .init(title: "社内のネットワーク", x: 0, width: 0.63, y: 28, height: 120),
            .init(title: "インターネット", x: 0.69, width: 0.31, y: 28, height: 120),
            .init(title: "インターネット", x: 0, width: 0.31, y: 220, height: 120),
            .init(title: "サービスの内部", x: 0.37, width: 0.63, y: 220, height: 120),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "forwardTitle", text: "フォワードプロキシ：送る側に置く", x: 0, width: 1, y: 0, style: .label),
                .init(id: "pc1", text: "PC 1", x: 0.03, width: 0.17, y: 59),
                .init(id: "pc2", text: "PC 2", x: 0.03, width: 0.17, y: 107),
                .init(id: "forward", text: "プロキシ\n中継する", x: 0.35, width: 0.24, y: 76, lines: 2),
                .init(id: "site1", text: "サイトA", x: 0.74, width: 0.21, y: 52, lines: 2),
                .init(id: "site2", text: "サイトB", x: 0.74, width: 0.21, y: 100, lines: 2),
                .init(id: "forwardNote", text: "", x: 0, width: 1, y: 154, style: .note),
                .init(id: "reverseTitle", text: "リバースプロキシ：受ける側に置く", x: 0, width: 1, y: 192, style: .label),
                .init(id: "user1", text: "利用者1", x: 0.03, width: 0.25, y: 244, lines: 2),
                .init(id: "user2", text: "利用者2", x: 0.03, width: 0.25, y: 292, lines: 2),
                .init(id: "reverse", text: "プロキシ\n振り分ける", x: 0.42, width: 0.25, y: 268, lines: 2),
                .init(id: "app1", text: "アプリ", x: 0.79, width: 0.18, y: 251),
                .init(id: "app2", text: "画像", x: 0.79, width: 0.18, y: 299),
                .init(id: "reverseNote", text: "", x: 0, width: 1, y: 346, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "社内からの通信を、まとめて中継します。", events: [
                    .link(from: "pc1", to: "forward", .request),
                    .together([.link(from: "forward", to: "site1", .response), .text("site1", "サイトA\n許可", .response)]),
                    .link(from: "pc2", to: "forward", .request),
                    .together([.link(from: "forward", to: "site2", .failure, isBlocked: true), .text("site2", "サイトB\n禁止", .failure)]),
                    .text("forwardNote", "外部への接続を、1か所で制限・記録する", .note),
                ]),
                .init(caption: "外からの通信を、内部へ振り分けます。", events: [
                    .together([.link(from: "user1", to: "reverse", .request), .text("user1", "利用者1\n/orders", .request)]),
                    .together([.link(from: "reverse", to: "app1", .request), .mark(["app1"], .request)]),
                    .together([.link(from: "user2", to: "reverse", .response), .text("user2", "利用者2\n/logo.png", .response)]),
                    .together([.link(from: "reverse", to: "app2", .response), .mark(["app2"], .response)]),
                    .text("reverseNote", "URLなどを見て、送り先のサーバーを決める\n利用者には、プロキシだけが見える", .note),
                ]),
            ]
        )
    )

    /// 宛先と内容を別の四角に分け、ロードバランサーがどちらを読むかを比べる
    private static let layers: BlockDiagram = {
        func rows(_ name: String, sees target: String, y: CGFloat, noteLines: Int) -> [BlockDiagram.Block] {
            [
                .init(id: "\(name)Title", text: "\(name)のロードバランサー：\(target)を見る", x: 0, width: 1, y: y, style: .label),
                .init(id: "\(name)Address", text: "IPアドレスとポート\n203.0.113.5:443", x: 0, width: 0.38, y: y + 28, lines: 2),
                .init(id: "\(name)Path", text: "HTTPの内容\nGET /orders", x: 0, width: 0.38, y: y + 74, lines: 2),
                .init(id: name, text: "\(name)\n送り先を選ぶ", x: 0.49, width: 0.24, y: y + 51, lines: 2),
                .init(id: "\(name)Note", text: "", x: 0, width: 1, y: y + 122, style: .note, lines: noteLines),
            ]
        }
        return BlockDiagram(
            blocks: rows("L4", sees: "IPアドレスとポート", y: 0, noteLines: 2) + rows("L7", sees: "HTTPの内容", y: 180, noteLines: 1) + [
                .init(id: "a", text: "サーバーA", x: 0.8, width: 0.2, y: 28, lines: 2),
                .init(id: "b", text: "サーバーB", x: 0.8, width: 0.2, y: 74, lines: 2),
                .init(id: "orders", text: "注文用\n/orders", x: 0.8, width: 0.2, y: 208, lines: 2),
                .init(id: "images", text: "画像用\n/images", x: 0.8, width: 0.2, y: 254, lines: 2),
            ],
            steps: [
                .init(caption: "どのパスへのリクエストも、同じように分けます。", events: [
                    .together([.link(from: "L4Address", to: "L4", .request), .mark(["L4Address"], .request)]),
                    .text("L4Path", "HTTPの内容\n見ない", .waiting),
                    .together([.link(from: "L4", to: "a", .request), .text("a", "サーバーA\n接続1", .request)]),
                    .together([.link(from: "L4", to: "b", .request), .text("b", "サーバーB\n接続2", .request)]),
                    .text("L4Note", "接続ごとに、同じ役割のサーバーへ分ける\nパスやホスト名では、送り先を変えられない", .note),
                ]),
                .init(caption: "注文のリクエストは、注文用のサーバーに送ります。", events: [
                    .together([.link(from: "L7Path", to: "L7", .request), .mark(["L7Path"], .request)]),
                    .together([.link(from: "L7", to: "orders", .request), .mark(["orders"], .request)]),
                    .text("L7Note", "パスやホスト名で、送り先を変えられる", .response),
                ]),
            ]
        )
    }()

    private static let headers = SequenceDiagram(
        participants: ["利用者\n198.51.100.7", "プロキシ\n10.0.0.5", "アプリ\n接続元を見る"],
        steps: [
            .init(caption: "アプリに接続するのは、プロキシです。", events: [
                .marker("そのまま中継する場合"),
                .message(from: 0, to: 1, "GET /", tone: .request),
                .message(from: 1, to: 2, "GET /", detail: "中継する", tone: .request),
                .note(at: 2, "だれが送っても\n接続元は10.0.0.5", tone: .failure),
            ]),
            .init(caption: "利用者のIPアドレスを、ヘッダーで渡します。", events: [
                .marker("プロキシが、接続元を書いて渡す場合"),
                .message(from: 0, to: 1, "GET /", tone: .request),
                .note(at: 1, "X-Forwarded-Forヘッダーに\n接続元を書く"),
                .message(from: 1, to: 2, "GET /", detail: "198.51.100.7", tone: .request),
                .note(at: 2, "利用者を区別できる", tone: .response),
            ], startsNewPage: true),
            .init(caption: "多くのプロキシは、元の値を消しません。", events: [
                .marker("利用者がX-Forwarded-Forに偽の値を書いた場合"),
                .message(from: 0, to: 1, "GET /", detail: "1.2.3.4（偽）", tone: .failure),
                .note(at: 1, "届いた値は消さずに\n実際の接続元を右に足す"),
                .message(from: 1, to: 2, "GET /", detail: "1.2.3.4,\n198.51.100.7", tone: .request),
                .note(at: 2, "左端は偽の値\n→ 信用できない", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let balancing = BlockDiagram(
        blocks: [
            .init(id: "title", text: "ラウンドロビン：順番に送る", x: 0, width: 1, y: 0, style: .label),
            .init(id: "lb", text: "ロードバランサー\n送り先を決める", x: 0.24, width: 0.52, y: 28, lines: 2),
            .init(id: "a", text: "サーバーA\n処理中 0件", x: 0, width: 0.3, y: 126, lines: 2),
            .init(id: "b", text: "サーバーB\n処理中 0件", x: 0.35, width: 0.3, y: 126, lines: 2),
            .init(id: "c", text: "サーバーC\n処理中 0件", x: 0.7, width: 0.3, y: 126, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 174, style: .note),
        ],
        steps: [
            .init(caption: "A、B、Cの順に、1件ずつ送ります。", events: [
                .together([.link(from: "lb", to: "a", .request, label: "1件目"), .text("a", "サーバーA\n処理中 1件", .request)]),
                .together([.link(from: "lb", to: "b", .request, label: "2件目"), .text("b", "サーバーB\n処理中 1件", .request)]),
                .together([.link(from: "lb", to: "c", .request, label: "3件目"), .text("c", "サーバーC\n処理中 1件", .request)]),
                .text("result", "処理時間がそろっていれば、均等になる", .response),
            ]),
            .init(caption: "空いているかどうかは、見ていません。", events: [
                .text("a", "サーバーA\n処理中 1件"), .text("b", "サーバーB\n処理中 1件"), .text("c", "サーバーC\n処理中 1件"),
                .text("a", "サーバーA\n重い処理中 1件", .waiting),
                .together([.text("b", "サーバーB\n処理中 0件", .response), .text("c", "サーバーC\n処理中 0件", .response)]),
                .together([.link(from: "lb", to: "a", .failure, label: "4件目"), .text("a", "サーバーA\n処理中 2件", .failure)]),
                .text("result", "BとCが空いていても、順番のAに送る", .failure),
            ], startsNewPage: true),
            .init(caption: "処理中の件数を見て、送り先を選びます。", events: [
                .text("title", "最少接続：処理中が最も少ないサーバーに送る"),
                .text("a", "サーバーA\n重い処理中 1件"),
                .mark(["a"], .waiting),
                .together([.link(from: "lb", to: "b", .request, label: "4件目"), .text("b", "サーバーB\n処理中 1件", .request)]),
                .together([.link(from: "lb", to: "c", .request, label: "5件目"), .text("c", "サーバーC\n処理中 1件", .request)]),
                .text("result", "重い処理が残るAを避けられる", .response),
            ], startsNewPage: true),
        ]
    )

    private static let healthCheck = SequenceDiagram(
        participants: ["サーバーA\n処理する", "ロードバランサー\n送り先を決める", "サーバーB\n処理する"],
        steps: [
            .init(caption: "応答できるかを、定期的に確かめます。", events: [
                .marker("ヘルスチェック（10秒ごとに、確認用のURLへ送る）"),
                .message(from: 1, to: 0, "/health", detail: "応答できるか", tone: .request),
                .message(from: 0, to: 1, "200", detail: "できる", tone: .response),
                .message(from: 1, to: 2, "/health", detail: "応答できるか", tone: .request),
                .message(from: 2, to: 1, "200", detail: "できる", tone: .response),
                .note(at: 1, "利用者のリクエストを\nAとBの両方に送る", tone: .response),
            ]),
            .init(caption: "1回の失敗では、送り先から外しません。", events: [
                .note(at: 2, "停止", tone: .failure),
                .message(from: 1, to: 2, "/health", detail: "失敗1回目", tone: .request, isLost: true),
                .note(at: 1, "まだBにも送る\n→ 失敗することがある"),
                .message(from: 1, to: 2, "GET /", detail: "利用者から", tone: .failure, isLost: true),
                .marker("10秒後"),
                .message(from: 1, to: 2, "/health", detail: "失敗2回目", tone: .request, isLost: true),
                .note(at: 1, "2回続けて失敗 → Bを外す\n（停止から10〜20秒後）", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "Bに送らないので、失敗しなくなります。", events: [
                .message(from: 1, to: 0, "GET /", detail: "すべてAに送る", tone: .request),
            ]),
            .init(caption: "復旧すると、自動で送り先に戻します。", events: [
                .marker("外した後も、確認は続ける"),
                .note(at: 2, "復旧", tone: .response),
                .message(from: 1, to: 2, "/health", detail: "応答できるか", tone: .request),
                .message(from: 2, to: 1, "200", detail: "できる", tone: .response),
                .note(at: 1, "決めた回数だけ成功\n→ Bを戻す", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let draining: TimelineDiagram = {
        func request(_ start: Double, _ end: Double, _ label: String) -> TimelineDiagram.Segment {
            .init(start: start, end: end, label: label, color: .blue)
        }
        func stopped(_ start: Double) -> TimelineDiagram.Segment {
            .init(start: start, end: 60, label: "停止", color: DiagramTone.waiting.color, style: .waiting)
        }
        func routing(until time: Double) -> TimelineDiagram.Lane {
            .init(name: "送り先", segments: [
                .init(start: 0, end: time, label: "AとB", color: DiagramTone.waiting.color),
                .init(start: time, end: 60, label: "Bだけ", color: DiagramTone.note.color),
            ])
        }
        return TimelineDiagram(
            groups: [
                .init(title: "悪い例：デプロイで、処理中のAを停止", lanes: [
                    routing(until: 34),
                    .init(name: "サーバーA", segments: [
                        request(0, 14, "完了"), request(16, 30, "処理中"),
                        .init(start: 30, end: 34, color: DiagramTone.failure.color, style: .lost), stopped(34),
                    ]),
                    .init(name: "サーバーB", segments: [request(8, 22, "完了"), request(36, 50, "完了")]),
                ], result: "エラーになる"),
                .init(title: "良い例：先に、Aへ送るのをやめる", lanes: [
                    routing(until: 18),
                    .init(name: "SIGTERM", segments: [
                        .init(start: 26, end: 28, color: DiagramTone.note.color),
                        .init(start: 28, end: 43, label: "終了の合図", color: DiagramTone.note.color, style: .text),
                    ]),
                    .init(name: "サーバーA", segments: [
                        request(0, 14, "完了"), request(16, 48, "最後まで処理して完了"), stopped(50),
                    ]),
                    .init(name: "サーバーB", segments: [request(4, 18, "完了"), request(20, 34, "完了")]),
                ], result: "エラーなし"),
            ],
            steps: [
                .init(caption: "停止で、処理中のリクエストが切れます。", group: 0, until: 60),
                .init(caption: "新しいリクエストは、Bだけに送ります。", group: 1, until: 26),
                .init(caption: "処理を終えてから停止するよう、Aに伝えます。", group: 1, until: 60),
            ],
            end: 60,
            axisLabel: "経過時間（模式図、青はリクエスト）"
        )
    }()

    private static let timeout = SequenceDiagram(
        participants: ["ブラウザ\n注文する", "プロキシ\n60秒まで待つ", "アプリ\n処理に90秒かかる"],
        steps: [
            .init(caption: "プロキシだけが、先にあきらめます。", events: [
                .marker("アプリに制限時間がない場合"),
                .message(from: 0, to: 1, "POST /orders", tone: .request),
                .message(from: 1, to: 2, "POST /orders", tone: .request),
                .marker("60秒後"),
                .message(from: 1, to: 0, "504", detail: "待つのをやめた", tone: .failure),
                .note(at: 2, "知らずに処理を続ける", tone: .failure),
            ]),
            .init(caption: "利用者には、失敗に見えています。", events: [
                .message(from: 0, to: 1, "POST /orders", detail: "もう一度送る", tone: .request),
                .message(from: 1, to: 2, "POST /orders", tone: .request),
                .note(at: 2, "前の処理も続いている\nどちらも登録される\n→ 注文が2件になる", tone: .failure),
            ]),
            .init(caption: "アプリが、プロキシより先にやめます。", events: [
                .marker("アプリの制限時間を50秒にした場合"),
                .message(from: 0, to: 1, "POST /orders", tone: .request),
                .message(from: 1, to: 2, "POST /orders", tone: .request),
                .marker("50秒後"),
                .note(at: 2, "処理をやめて\n登録を取り消す"),
                .message(from: 2, to: 1, "503", detail: "登録していない", tone: .failure),
                .message(from: 1, to: 0, "503", detail: "登録していない", tone: .failure),
                .note(at: 0, "送り直しても重複しない", tone: .response),
            ], startsNewPage: true),
        ]
    )
}
