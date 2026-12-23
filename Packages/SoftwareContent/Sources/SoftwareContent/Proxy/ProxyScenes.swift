import KnowledgeUI
import SwiftUI

/// プロキシの記事に差し込むアニメーション。IP アドレスと時間は、説明のための例
enum ProxyScenes {
    static let all: [KnowledgeScene] = [
        types.scene(id: "proxy-types"),
        headers.scene(id: "proxy-headers"),
        balancing.scene(id: "proxy-balancing"),
        healthCheck.scene(id: "proxy-health-check"),
        draining.scene(id: "proxy-draining"),
        timeout.scene(id: "proxy-timeout"),
    ]

    private static let types = BlockDiagram(
        blocks: [
            .init(id: "left", text: "社内のネットワーク", x: 0, width: 0.42, y: 0, style: .label),
            .init(id: "right", text: "インターネット", x: 0.68, width: 0.32, y: 0, style: .label),
            .init(id: "pc1", text: "PC 1", x: 0, width: 0.22, y: 30),
            .init(id: "pc2", text: "PC 2", x: 0, width: 0.22, y: 78),
            .init(id: "forward", text: "プロキシ", x: 0.36, width: 0.26, y: 54),
            .init(id: "site1", text: "サイトA", x: 0.76, width: 0.24, y: 30),
            .init(id: "site2", text: "サイトB", x: 0.76, width: 0.24, y: 78),
            .init(id: "left2", text: "インターネット", x: 0, width: 0.32, y: 134, style: .label),
            .init(id: "right2", text: "サービスの内部", x: 0.58, width: 0.42, y: 134, style: .label),
            .init(id: "user1", text: "利用者1", x: 0, width: 0.22, y: 164),
            .init(id: "user2", text: "利用者2", x: 0, width: 0.22, y: 212),
            .init(id: "reverse", text: "プロキシ", x: 0.36, width: 0.26, y: 188),
            .init(id: "app1", text: "アプリ", x: 0.76, width: 0.24, y: 164),
            .init(id: "app2", text: "画像", x: 0.76, width: 0.24, y: 212),
        ],
        steps: [
            .init(caption: "フォワードプロキシは、クライアント側に置きます。社内のPCからの通信をまとめて外部へ中継し、接続先の制限や記録に使います。", events: [
                .link(from: "pc1", to: "forward", .request),
                .link(from: "pc2", to: "forward", .request),
                .mark(["forward"], .note),
                .link(from: "forward", to: "site1", .request),
                .link(from: "forward", to: "site2", .request),
            ]),
            .init(caption: "リバースプロキシは、サーバー側に置きます。利用者にはプロキシだけが見え、URLなどに応じて、内部のどのサーバーに送るかを決めます。", events: [
                .link(from: "user1", to: "reverse", .request),
                .link(from: "user2", to: "reverse", .request),
                .mark(["reverse"], .note),
                .link(from: "reverse", to: "app1", .request),
                .link(from: "reverse", to: "app2", .request),
            ]),
        ]
    )

    private static let headers = SequenceDiagram(
        participants: ["利用者\n198.51.100.7", "プロキシ\n10.0.0.5", "アプリ"],
        steps: [
            .init(caption: "アプリに接続するのはプロキシなので、アプリから見た接続元は、どの利用者でもプロキシのIPアドレスになります。", events: [
                .message(from: 0, to: 1, "GET /", tone: .request),
                .message(from: 1, to: 2, "GET /", tone: .request),
                .note(at: 2, "接続元は10.0.0.5", tone: .failure),
            ]),
            .init(caption: "プロキシが、接続してきた利用者のIPアドレスをX-Forwarded-For（図ではXFF）に書くと、アプリで利用者を区別できます。", events: [
                .message(from: 0, to: 1, "GET /", tone: .request),
                .note(at: 1, "ヘッダーを付ける"),
                .message(from: 1, to: 2, "GET /", tone: .request),
                .note(at: 2, "XFF: 198.51.100.7", tone: .response),
            ], startsNewPage: true),
            .init(caption: "利用者が偽のX-Forwarded-Forを送ると、多くのプロキシは、その右に実際の接続元を書き足します。先頭の値は信用できません。", events: [
                .message(from: 0, to: 1, "GET /", detail: "XFF: 1.2.3.4", tone: .failure),
                .note(at: 1, "右に書き足す"),
                .message(from: 1, to: 2, "GET /", tone: .request),
                .note(at: 2, "XFF: 1.2.3.4, 198.51.100.7"),
            ], startsNewPage: true),
        ]
    )

    private static let balancing = BlockDiagram(
        blocks: [
            .init(id: "title", text: "ラウンドロビン", x: 0, width: 0.6, y: 0, style: .label),
            .init(id: "lb", text: "ロードバランサー", x: 0.26, width: 0.48, y: 28),
            .init(id: "a", text: "サーバーA", x: 0, width: 0.3, y: 106),
            .init(id: "b", text: "サーバーB", x: 0.35, width: 0.3, y: 106),
            .init(id: "c", text: "サーバーC", x: 0.7, width: 0.3, y: 106),
            .init(id: "na", text: "処理中 0", x: 0, width: 0.3, y: 136, style: .label),
            .init(id: "nb", text: "処理中 0", x: 0.35, width: 0.3, y: 136, style: .label),
            .init(id: "nc", text: "処理中 0", x: 0.7, width: 0.3, y: 136, style: .label),
        ],
        steps: [
            .init(caption: "ラウンドロビンは、A、B、Cの順に1件ずつ送ります。処理時間がそろっていれば、負荷は均等になります。", events: [
                .link(from: "lb", to: "a", .request), .text("na", "処理中 1"),
                .link(from: "lb", to: "b", .request), .text("nb", "処理中 1"),
                .link(from: "lb", to: "c", .request), .text("nc", "処理中 1"),
            ], secondsPerEvent: 0.4),
            .init(caption: "Aに時間のかかる処理が残り、BとCは終わっています。それでも、順番が来るとAに次のリクエストを送ります。", events: [
                .text("na", "処理中 1"),
                .link(from: "lb", to: "a", .failure),
                .text("na", "処理中 2"),
                .mark(["a", "na"], .failure),
            ], startsNewPage: true),
            .init(caption: "最少接続は、処理中の件数が最も少ないサーバーを選びます。同じ状況でも、Aを避けてBとCに送ります。", events: [
                .text("title", "最少接続"),
                .text("na", "処理中 1"),
                .link(from: "lb", to: "b", .request), .text("nb", "処理中 1"),
                .link(from: "lb", to: "c", .request), .text("nc", "処理中 1"),
                .mark(["b", "c", "nb", "nc"], .response),
            ], startsNewPage: true, secondsPerEvent: 0.6),
        ]
    )

    private static let healthCheck = SequenceDiagram(
        participants: ["サーバーA", "ロードバランサー", "サーバーB"],
        steps: [
            .init(caption: "ロードバランサーは、10秒ごとに確認用のURLへリクエストを送ります。200が返る間は、両方のサーバーに振り分けます。", events: [
                .message(from: 1, to: 0, "/health", tone: .request),
                .message(from: 1, to: 2, "/health", tone: .request),
                .message(from: 0, to: 1, "200", tone: .response),
                .message(from: 2, to: 1, "200", tone: .response),
            ], secondsPerEvent: 0.7),
            .init(caption: "Bが止まりました。1回の失敗では外さず、決めた回数だけ続けて失敗したときに、振り分け先から外します。ここでは2回とします。", events: [
                .note(at: 2, "停止", tone: .failure),
                .message(from: 1, to: 2, "1回目", tone: .request, isLost: true),
                .message(from: 1, to: 2, "2回目", tone: .request, isLost: true),
                .note(at: 1, "Bを外す", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "外した後は、すべてのリクエストをAに送ります。外すまでの間にBへ送ったリクエストは、失敗することがあります。", events: [
                .message(from: 1, to: 0, "GET /", tone: .request),
                .message(from: 1, to: 0, "GET /", tone: .request),
            ]),
            .init(caption: "外した後も確認は続けます。Bが復旧し、決めた回数だけ成功すると、振り分け先に戻します。", events: [
                .note(at: 2, "復旧", tone: .response),
                .message(from: 1, to: 2, "/health", tone: .request),
                .message(from: 2, to: 1, "200", tone: .response),
                .note(at: 1, "Bを戻す", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let draining: TimelineDiagram = {
        func request(_ start: Double, _ end: Double, _ label: String) -> TimelineDiagram.Segment {
            .init(start: start, end: end, label: label, color: .blue)
        }
        let stopped = TimelineDiagram.Segment(start: 34, end: 60, label: "停止", color: DiagramTone.waiting.color, style: .waiting)
        return TimelineDiagram(
            groups: [
                .init(title: "処理の途中で停止する", lanes: [
                    .init(name: "サーバーA", segments: [
                        request(0, 14, "完了"), request(16, 30, "処理中"),
                        .init(start: 30, end: 34, color: DiagramTone.failure.color, style: .lost), stopped,
                    ]),
                    .init(name: "サーバーB", segments: [request(8, 22, "完了"), request(36, 50, "完了")]),
                ]),
                .init(title: "振り分けを止めてから停止する", lanes: [
                    .init(name: "サーバーA", segments: [
                        request(0, 14, "完了"), request(16, 44, "最後まで処理"),
                        .init(start: 46, end: 60, label: "停止", color: DiagramTone.waiting.color, style: .waiting),
                    ]),
                    .init(name: "サーバーB", segments: [request(8, 22, "完了"), request(32, 46, "完了")]),
                ]),
            ],
            steps: [
                .init(caption: "新しい版に入れ替えるため、サーバーAを停止します。処理中のリクエストがあると、途中で切れて利用者にエラーが返ります。", group: 0, until: 60, motion: 3),
                .init(caption: "先にAを振り分け先から外します。新しいリクエストはBに送られ、Aは処理中のリクエストだけを続けます。", group: 1, until: 40, motion: 2.2),
                .init(caption: "処理中のリクエストが終わってからAを停止すると、エラーになるリクエストはありません。", group: 1, until: 60, motion: 1.4),
            ],
            end: 60,
            axisLabel: "経過時間（模式図）"
        )
    }()

    private static let timeout = SequenceDiagram(
        participants: ["ブラウザ", "プロキシ", "アプリ"],
        steps: [
            .init(caption: "プロキシは60秒で待つのをやめ、504を返します。アプリはそれを知らず、処理を続けて注文を登録します。", events: [
                .message(from: 0, to: 1, "POST /orders", tone: .request),
                .message(from: 1, to: 2, "POST /orders", tone: .request),
                .marker("60秒"),
                .message(from: 1, to: 0, "504", tone: .failure),
                .note(at: 2, "90秒で注文を登録", tone: .failure),
            ]),
            .init(caption: "利用者には失敗と表示されるため、もう一度送ります。注文が2件になり、重い処理も重なってさらに遅くなります。", events: [
                .message(from: 0, to: 1, "POST /orders", detail: "再送", tone: .request),
                .message(from: 1, to: 2, "POST /orders", tone: .request),
                .note(at: 2, "2件目を登録", tone: .failure),
            ]),
            .init(caption: "アプリの制限時間を、プロキシより短い50秒にします。アプリが自分で処理をやめ、登録を取り消してからエラーを返せます。", events: [
                .message(from: 0, to: 1, "POST /orders", tone: .request),
                .message(from: 1, to: 2, "POST /orders", tone: .request),
                .marker("50秒"),
                .note(at: 2, "中止して取り消す"),
                .message(from: 2, to: 1, "503", tone: .failure),
                .message(from: 1, to: 0, "503", tone: .failure),
            ], startsNewPage: true),
        ]
    )
}
