import KnowledgeUI
import SwiftUI

/// メッセージキューの記事に差し込むアニメーション。再配信、重複、順序の動作は、Redis 7.4 の Streams と PostgreSQL 16 で確かめたもの。時間と件数は、説明のための例
enum MessageQueueScenes {
    static let all: [KnowledgeScene] = [
        benefit.scene(id: "mq-benefit"),
        burst.scene(id: "mq-burst"),
        flow.scene(id: "mq-flow"),
        acknowledgement.scene(id: "mq-ack"),
        visibility.scene(id: "mq-visibility"),
        idempotent.scene(id: "mq-idempotent"),
        order.scene(id: "mq-order"),
        poison.scene(id: "mq-poison"),
        backlog.scene(id: "mq-backlog"),
        dualWrite.scene(id: "mq-dual-write"),
        outbox.scene(id: "mq-outbox"),
        skipLocked.scene(id: "mq-skip-locked"),
    ]

    private static let benefit: TimelineDiagram = {
        let work = DiagramTone.request.color, later = DiagramTone.response.color, wait = DiagramTone.waiting.color
        return TimelineDiagram(
            groups: [
                .init(title: "その場で実行する", lanes: [
                    .init(name: "アプリ", segments: [
                        .init(start: 0, end: 100, label: "注文", color: work),
                        .init(start: 100, end: 500, label: "メール", color: work),
                        .init(start: 500, end: 1_200, label: "請求書のPDF", color: work),
                    ]),
                    .init(name: "利用者", segments: [.init(start: 0, end: 1_200, label: "応答を待つ", color: wait, style: .waiting)]),
                ], result: "応答まで 1.2秒"),
                .init(title: "キューに入れて、後で実行する", lanes: [
                    .init(name: "アプリ", segments: [
                        .init(start: 0, end: 100, label: "注文", color: work),
                        .init(start: 100, end: 120, color: DiagramTone.note.color),
                    ]),
                    .init(name: "利用者", segments: [.init(start: 0, end: 120, label: "待つ", color: wait, style: .waiting)]),
                    .init(name: "ワーカー", segments: [
                        .init(start: 120, end: 520, label: "メール", color: later),
                        .init(start: 520, end: 1_220, label: "請求書のPDF", color: later),
                    ]),
                ], result: "応答まで 0.12秒"),
            ],
            steps: [
                .init(caption: "注文を受けた後、確認のメールと請求書のPDFまで作ってから応答します。利用者は、すべて終わるまで待ちます。", group: 0, until: 1_220, motion: 2.5),
                .init(caption: "アプリは、注文の保存と、依頼をキューに入れるところまでで応答します。残りは、ワーカーが後で実行します。", group: 1, until: 1_220, motion: 2.5),
            ],
            end: 1_250,
            axisLabel: "経過時間（例）"
        )
    }()

    private static let burst = BacklogChart(
        phases: [
            .init(minutes: 5, arrivals: 50, capacity: 100),
            .init(minutes: 10, arrivals: 300, capacity: 100),
            .init(minutes: 45, arrivals: 50, capacity: 100),
        ],
        steps: [
            .init(caption: "1分に100件を処理できます。ふだん届くのは50件なので、依頼はたまりません。", until: 5, motion: 1),
            .init(caption: "セールが始まり、10分間だけ、1分に300件が届きます。処理しきれない分はキューで待ち、2,000件までたまります。", until: 15, motion: 2),
            .init(caption: "落ち着いた後、処理能力の余裕で少しずつ減らします。依頼は失われませんが、追い付くまでに40分かかります。", until: 60, motion: 2.5),
        ]
    )

    private static let flow = SequenceDiagram(
        participants: ["アプリ", "キュー", "ワーカー"],
        steps: [
            .init(caption: "アプリが「注文1001のメールを送る」という依頼を入れます。キューが保存を終えると、アプリは先に利用者へ応答します。", events: [
                .message(from: 0, to: 1, "注文1001", tone: .request),
                .message(from: 1, to: 0, "保存した", tone: .response),
                .note(at: 0, "利用者に応答"),
            ]),
            .init(caption: "ワーカーがメッセージを受け取ります。キューはまだ消さずに残し、処理している間だけ、ほかのワーカーに渡さないようにします。", events: [
                .message(from: 1, to: 2, "注文1001", tone: .request),
                .note(at: 1, "ほかに渡さない", tone: .waiting),
                .note(at: 2, "メールを送る"),
            ]),
            .init(caption: "処理が終わったら、ワーカーが完了を伝えます。キューは、このときに初めてメッセージを消します。", events: [
                .message(from: 2, to: 1, "完了", tone: .response),
                .note(at: 1, "消す", tone: .response),
            ]),
        ]
    )

    private static let acknowledgement = SequenceDiagram(
        participants: ["ワーカーA", "キュー", "ワーカーB"],
        steps: [
            .init(caption: "処理の前に完了を伝えると、その後で止まったときに、メッセージはもう残っていません。メールは、送られないままになります。", events: [
                .message(from: 1, to: 0, "注文1001", tone: .request),
                .message(from: 0, to: 1, "完了", tone: .response),
                .note(at: 1, "消す", tone: .response),
                .note(at: 0, "停止", tone: .failure),
            ]),
            .init(caption: "処理の後に伝えるようにします。途中で止まると、完了が届かないため、キューは別のワーカーに渡します。依頼は失われません。", events: [
                .message(from: 1, to: 0, "注文1001", tone: .request),
                .note(at: 0, "停止", tone: .failure),
                .note(at: 1, "完了が届かない", tone: .waiting),
                .message(from: 1, to: 2, "注文1001", tone: .request),
                .message(from: 2, to: 1, "完了", tone: .response),
            ], startsNewPage: true),
            .init(caption: "ただし、メールを送った後、完了を伝える前に止まることもあります。キューには区別が付かず、メールは2通送られます。", events: [
                .message(from: 1, to: 0, "注文1001", tone: .request),
                .note(at: 0, "メールを送って停止", tone: .failure),
                .message(from: 1, to: 2, "注文1001", tone: .request),
                .note(at: 2, "もう一度送る", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let visibility: TimelineDiagram = {
        let hidden = DiagramTone.note.color, work = DiagramTone.request.color
        return TimelineDiagram(
            groups: [
                .init(title: "隠す時間 30秒、処理 45秒", lanes: [
                    .init(name: "隠す時間", segments: [.init(start: 0, end: 30, label: "30秒", color: hidden)]),
                    .init(name: "ワーカーA", segments: [.init(start: 0, end: 45, label: "処理", color: work)]),
                    .init(name: "ワーカーB", segments: [.init(start: 31, end: 76, label: "同じ処理", color: DiagramTone.failure.color)]),
                ], result: "2回実行"),
                .init(title: "処理しながら延長する", lanes: [
                    .init(name: "隠す時間", segments: [
                        .init(start: 0, end: 20, label: "30秒", color: hidden),
                        .init(start: 20, end: 50, label: "20秒の時点で延長", color: hidden),
                    ]),
                    .init(name: "ワーカーA", segments: [
                        .init(start: 0, end: 45, label: "処理", color: work),
                        .init(start: 45, end: 53, label: "完了", color: DiagramTone.response.color),
                    ]),
                    .init(name: "ワーカーB", segments: [.init(start: 0, end: 53, label: "受け取らない", color: DiagramTone.waiting.color, style: .waiting)]),
                ], result: "1回だけ実行"),
            ],
            steps: [
                .init(caption: "受け取ったメッセージは、30秒の間、ほかのワーカーから見えません。ワーカーAの処理は、まだ終わっていません。", group: 0, until: 30, motion: 1.5),
                .init(caption: "30秒が過ぎると、キューは「止まった」とみなし、ワーカーBにも渡します。同じ処理が、2つ同時に動きます。", group: 0, until: 76, motion: 2),
                .init(caption: "時間のかかる処理では、終わるまで、隠す時間を延長し続けます。ワーカーが本当に止まれば延長も止まり、ほかに渡ります。", group: 1, until: 53, motion: 2.2),
            ],
            end: 80,
            axisLabel: "受け取ってからの時間（0〜80秒）"
        )
    }()

    private static let idempotent = SequenceDiagram(
        participants: ["キュー", "ワーカー", "データベース"],
        steps: [
            .init(caption: "注文1001のポイントを付ける依頼が、2回届きました。届くたびに足すと、100ポイントのはずが200になります。", events: [
                .message(from: 0, to: 1, "注文1001", tone: .request),
                .message(from: 1, to: 2, "+100", tone: .request),
                .message(from: 0, to: 1, "注文1001", detail: "2回目", tone: .request),
                .message(from: 1, to: 2, "+100", tone: .failure),
                .note(at: 2, "200ポイント", tone: .failure),
            ], secondsPerEvent: 0.7),
            .init(caption: "ポイントを足すときに、依頼のIDも記録します。2つの更新は、1つのトランザクションで、まとめて確定します。", events: [
                .message(from: 0, to: 1, "注文1001", tone: .request),
                .message(from: 1, to: 2, "IDを記録", tone: .note),
                .message(from: 1, to: 2, "+100", tone: .request),
                .note(at: 2, "100ポイント", tone: .response),
            ], startsNewPage: true),
            .init(caption: "2回目は、IDの記録が一意制約（重複を断る設定）で0件になります。処理済みと分かるので、ポイントは足さず、完了だけを伝えます。", events: [
                .message(from: 0, to: 1, "注文1001", detail: "2回目", tone: .request),
                .message(from: 1, to: 2, "IDを記録", tone: .note),
                .message(from: 2, to: 1, "0件", tone: .waiting),
                .message(from: 1, to: 0, "完了", tone: .response),
            ]),
        ]
    )

    private static let order = BlockDiagram(
        blocks: [
            .init(id: "head1", text: "1つの列を、2つのワーカーで分ける", x: 0, width: 1, y: 0, style: .label),
            .init(id: "m1", text: "1 支払い済み", x: 0, width: 0.32, y: 28),
            .init(id: "m2", text: "2 発送済み", x: 0, width: 0.32, y: 70),
            .init(id: "a", text: "A 遅い", x: 0.42, width: 0.2, y: 28),
            .init(id: "b", text: "B 速い", x: 0.42, width: 0.2, y: 70),
            .init(id: "s1Head", text: "注文1の状態", x: 0.72, width: 0.28, y: 23, style: .label),
            .init(id: "s1", text: "受付済み", x: 0.72, width: 0.28, y: 49),
            .init(id: "head2", text: "注文ごとに、列を分ける", x: 0, width: 1, y: 124, style: .label),
            .init(id: "n1", text: "1 支払い済み", x: 0, width: 0.32, y: 152),
            .init(id: "n2", text: "2 発送済み", x: 0, width: 0.32, y: 182),
            .init(id: "n3", text: "注文2の列", x: 0, width: 0.32, y: 224),
            .init(id: "c", text: "A", x: 0.42, width: 0.2, y: 167),
            .init(id: "d", text: "B", x: 0.42, width: 0.2, y: 224),
            .init(id: "t1Head", text: "注文1の状態", x: 0.72, width: 0.28, y: 141, style: .label),
            .init(id: "t1", text: "受付済み", x: 0.72, width: 0.28, y: 167),
            .init(id: "t2", text: "注文2の状態", x: 0.72, width: 0.28, y: 224),
        ],
        steps: [
            .init(caption: "「支払い済み」「発送済み」の順に届きました。2つのワーカーが、1件ずつ同時に受け取ります。", events: [
                .link(from: "m1", to: "a", .request),
                .link(from: "m2", to: "b", .request),
            ]),
            .init(caption: "Bが先に終わり、「発送済み」になりました。遅れて終わったAが、「支払い済み」で上書きします。", events: [
                .link(from: "b", to: "s1", .response),
                .text("s1", "発送済み"), .mark(["s1"], .response),
                .link(from: "a", to: "s1", .failure),
                .text("s1", "支払い済み"), .mark(["s1"], .failure),
            ]),
            .init(caption: "注文1の依頼を、同じ列に入れます。前の依頼が終わるまで次を渡さないので、順序が保たれます。注文2は、同時に進められます。", events: [
                .link(from: "n1", to: "c", .request), .link(from: "c", to: "t1", .request), .text("t1", "支払い済み"), .mark(["t1"], .request),
                .link(from: "n3", to: "d", .request), .link(from: "d", to: "t2", .request),
                .link(from: "n2", to: "c", .response), .text("t1", "発送済み"), .mark(["t1"], .response),
            ], secondsPerEvent: 0.5),
        ]
    )

    private static let poison: BlockDiagram = {
        return BlockDiagram(
            blocks: [
                .init(id: "queueHead", text: "キュー", x: 0, width: 0.32, y: 0, style: .label),
                .init(id: "bad", text: "形式の誤り", x: 0, width: 0.32, y: 26),
                .init(id: "next1", text: "注文1002", x: 0, width: 0.32, y: 60),
                .init(id: "next2", text: "注文1003", x: 0, width: 0.32, y: 94),
                .init(id: "worker", text: "ワーカー", x: 0.42, width: 0.24, y: 60),
                .init(id: "count", text: "", x: 0.38, width: 0.32, y: 28, style: .label),
                .init(id: "done", text: "完了", x: 0.78, width: 0.22, y: 60),
                .init(id: "dead", text: "デッドレターキュー", x: 0.3, width: 0.48, y: 142),
                .init(id: "deadNote", text: "", x: 0, width: 1, y: 170, style: .label),
            ],
            steps: [
                .init(caption: "形式の誤ったメッセージがあります。失敗のたびに先頭へ戻すと、同じ失敗を繰り返し、後ろの依頼が進みません。", events: [
                    .link(from: "bad", to: "worker", .failure), .mark(["bad", "worker"], .failure),
                    .text("count", "失敗 1回"), .text("count", "失敗 2回"), .text("count", "失敗 3回…"), .mark(["count"], .failure),
                    .mark(["next1", "next2"], .waiting),
                ], secondsPerEvent: 0.4),
                .init(caption: "通信の失敗など、待てば直るものもあります。再試行の間隔を1秒、2秒、4秒と延ばすと、その間に直って成功することがあります。", events: [
                    .text("bad", "注文1001"), .link(from: "bad", to: "worker", .request), .mark(["bad", "worker"], .note),
                    .text("count", "1秒後に再試行"), .text("count", "2秒後に再試行"), .text("count", "4秒後に再試行"), .mark(["count"], .note),
                    .link(from: "worker", to: "done", .response), .mark(["bad", "worker", "done"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.4),
                .init(caption: "決めた回数だけ失敗したら、別のキューに移します。後ろの依頼が進み、移したものは、原因を調べて直した後に戻せます。", events: [
                    .link(from: "bad", to: "worker", .failure), .mark(["bad"], .failure), .text("count", "3回失敗"), .mark(["count"], .failure),
                    .link(from: "worker", to: "dead", .note), .text("deadNote", "人が調べる"), .mark(["dead", "deadNote"], .note),
                    .link(from: "next1", to: "worker", .request), .link(from: "next2", to: "worker", .request),
                    .link(from: "worker", to: "done", .response), .mark(["next1", "next2", "done"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.35),
            ]
        )
    }()

    private static let backlog = BacklogChart(
        phases: [
            .init(minutes: 60, arrivals: 100, capacity: 80),
            .init(minutes: 30, arrivals: 100, capacity: 160),
        ],
        steps: [
            .init(caption: "1分に100件届き、80件しか処理できません。差は20件ですが、毎分たまり続け、30分で600件になります。", until: 30, motion: 1.8),
            .init(caption: "1時間で1,200件になりました。1分に80件なので、いま入れた依頼が始まるのは、15分後です。", until: 60, motion: 1.8),
            .init(caption: "ワーカーを2倍にすると、1分に160件を処理できます。毎分60件ずつ減り、20分で追い付きます。", until: 90, motion: 2),
        ]
    )

    private static let dualWrite = SequenceDiagram(
        participants: ["アプリ", "データベース", "キュー"],
        steps: [
            .init(caption: "注文を確定した直後に、アプリが止まりました。注文は保存されたのに、メールの依頼はキューに入っていません。確認のメールは届きません。", events: [
                .message(from: 0, to: 1, "注文を確定", tone: .request),
                .note(at: 1, "注文1001", tone: .response),
                .note(at: 0, "停止", tone: .failure),
                .note(at: 2, "依頼がない", tone: .failure),
            ]),
            .init(caption: "依頼を先に入れる順番に変えても、直りません。その後で注文の保存に失敗すると、存在しない注文のメールが送られます。", events: [
                .message(from: 0, to: 2, "メールの依頼", tone: .request),
                .message(from: 0, to: 1, "注文を確定", tone: .request),
                .message(from: 1, to: 0, "エラー", tone: .failure),
                .note(at: 2, "依頼だけが残る", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let outbox = SequenceDiagram(
        participants: ["アプリ", "データ\nベース", "送信処理", "キュー"],
        steps: [
            .init(caption: "注文と「送信予定」の行を、同じトランザクションで保存します。両方とも確定するか、両方とも取り消されるかの、どちらかです。", events: [
                .message(from: 0, to: 1, "注文", tone: .request),
                .message(from: 0, to: 1, "送信予定", tone: .request),
                .message(from: 0, to: 1, "COMMIT", tone: .request),
            ]),
            .init(caption: "別に動く送信処理が、「送信予定」の行を読み、キューに入れます。入れ終えたら、行に「送信済み」と記録します。", events: [
                .message(from: 1, to: 2, "送信予定", tone: .request),
                .message(from: 2, to: 3, "依頼", tone: .request),
                .message(from: 2, to: 1, "送信済み", tone: .response),
            ]),
            .init(caption: "記録の前に止まると、次に同じ行をもう一度送ります。依頼は失われませんが、2件になることがあります。", events: [
                .message(from: 1, to: 2, "送信予定", tone: .request),
                .message(from: 2, to: 3, "依頼", tone: .request),
                .note(at: 2, "停止", tone: .failure),
                .message(from: 1, to: 2, "送信予定", detail: "2回目", tone: .request),
                .message(from: 2, to: 3, "依頼", tone: .request),
                .note(at: 3, "同じ依頼が2件"),
            ], startsNewPage: true, secondsPerEvent: 0.7),
        ]
    )

    private static let skipLocked: BlockDiagram = {
        let rows = ["1 メール", "2 メール", "3 請求書"]
        return BlockDiagram(
            blocks: [
                .init(id: "jobHead", text: "依頼の行", x: 0.2, width: 0.3, y: 0, style: .label),
                .init(id: "runHead", text: "取れる時刻", x: 0.52, width: 0.26, y: 0, style: .label),
                .init(id: "a", text: "A", x: 0, width: 0.13, y: 26),
                .init(id: "b", text: "B", x: 0.87, width: 0.13, y: 60),
                .init(id: "note", text: "", x: 0, width: 1, y: 126, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 26 + CGFloat(index) * 34
                return [
                    .init(id: "job\(index)", text: rows[index], x: 0.2, width: 0.3, y: y),
                    .init(id: "run\(index)", text: "9:00", x: 0.52, width: 0.26, y: y),
                ]
            },
            steps: [
                .init(caption: "依頼を、テーブルの行として保存します。9:00に、2つのワーカーが、同時に先頭の行を取ろうとしました。", events: [
                    .link(from: "a", to: "job0", .request), .mark(["a"], .request),
                    .link(from: "b", to: "run0", .request), .mark(["b"], .request),
                    .text("note", "どちらも、行1を取ろうとする"),
                ]),
                .init(caption: "SKIP LOCKED を付けると、Bは、Aがロックした行1を飛ばして行2を取ります。取った行は、次に取り出せる時刻を5分後に変えます。", events: [
                    .link(from: "a", to: "job0", .request), .mark(["a", "job0"], .request), .text("run0", "9:05"), .mark(["run0"], .note),
                    .link(from: "b", to: "run1", .response), .mark(["b", "job1"], .response), .text("run1", "9:05"), .mark(["run1"], .note),
                    .text("note", "別々の行を、同時に処理する"), .mark(["note"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.4),
                .init(caption: "Aが途中で止まっても、行1は残ります。9:05を過ぎると、別のワーカーが取り直せます。", events: [
                    .text("a", "停止"), .mark(["a"], .failure),
                    .mark(["job0", "run0"], .failure),
                    .text("note", "行1は、9:05からもう一度取り出せる"), .mark(["note"], .note),
                ]),
            ]
        )
    }()
}
