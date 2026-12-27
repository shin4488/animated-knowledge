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

    /// 横の位置と長さを、時刻に合わせた四角を作る
    private struct TimeAxis {
        /// 時刻 0 の位置。左側には行の名前を書く
        var origin: Double
        var end: Double

        private func x(_ time: Double) -> Double { origin + (1 - origin) * time / end }

        func bar(_ id: String, _ time: ClosedRange<Double>, y: CGFloat, lines: Int = 1, style: BlockDiagram.Block.Style = .box) -> BlockDiagram.Block {
            .init(id: id, text: "", x: x(time.lowerBound), width: x(time.upperBound) - x(time.lowerBound) - 0.004, y: y, style: style, lines: lines)
        }

        /// 決まった時刻から矢印を引くための、表示しない四角
        func point(_ id: String, at time: Double, y: CGFloat, lines: Int = 1) -> BlockDiagram.Block {
            .init(id: id, text: "", x: x(time) - 0.01, width: 0.02, y: y, lines: lines)
        }

        func name(_ id: String, _ text: String, y: CGFloat, lines: Int = 1) -> BlockDiagram.Block {
            .init(id: id, text: text, x: 0, width: origin - 0.01, y: y, style: .label, lines: lines)
        }
    }

    private static let benefit: BlockDiagram = {
        let time = TimeAxis(origin: 0.26, end: 1_250)
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "応答の前に、全部を実行する場合", x: 0, width: 1, y: 0, style: .label),
                time.name("userName", "利用者", y: 35),
                time.bar("wait1", 0 ... 100, y: 28, lines: 2),
                time.bar("wait2", 100 ... 500, y: 28, lines: 2),
                time.bar("wait3", 500 ... 1_200, y: 28, lines: 2),
                time.bar("free", 140 ... 1_250, y: 35, style: .note),
                time.point("userAnswer", at: 1_185, y: 28, lines: 2),
                time.point("userEarlyAnswer", at: 85, y: 28, lines: 2),
                time.name("appName", "アプリ", y: 101),
                time.bar("order", 0 ... 100, y: 94, lines: 2),
                time.bar("mail", 100 ... 500, y: 94, lines: 2),
                time.bar("invoice", 500 ... 1_200, y: 94, lines: 2),
                time.point("appAnswer", at: 1_185, y: 94, lines: 2),
                time.point("appEarlyAnswer", at: 85, y: 94, lines: 2),
                time.name("queueName", "", y: 162, lines: 2),
                time.bar("request", 70 ... 570, y: 169),
                time.point("requestLeft", at: 85, y: 169),
                time.name("workerName", "", y: 230, lines: 2),
                time.bar("laterMail", 120 ... 520, y: 230, lines: 2),
                time.bar("laterInvoice", 520 ... 1_220, y: 230, lines: 2),
                .init(id: "axis", text: "→ 時間", x: 0, width: 0.25, y: 144, style: .label),
                .init(id: "result", text: "", x: 0.26, width: 0.74, y: 144, style: .note),
                .init(id: "laterAxis", text: "", x: 0, width: 0.25, y: 280, style: .label),
                .init(id: "laterResult", text: "", x: 0.26, width: 0.74, y: 280, style: .note),
            ],
            steps: [
                .init(caption: "時間のかかる処理が終わるまで、待たせます。", events: [
                    .together([.text("order", "注\n文", .request), .text("wait1", "待\nつ", .waiting)]),
                    .together([.text("mail", "メールを送る\n0.4秒", .request), .text("wait2", "待つ", .waiting)]),
                    .together([.text("invoice", "請求書のPDFを作る\n0.7秒", .request), .text("wait3", "待つ", .waiting)]),
                    .link(from: "appAnswer", to: "userAnswer", .response, label: "応答"),
                    .text("result", "1.2秒待たせてしまう", .failure),
                ]),
                .init(caption: "依頼を入れたら、すぐに応答します。", events: [
                    .text("title", "依頼だけを入れて、先に応答する場合"), .text("axis", ""),
                    .text("queueName", "キュー\n依頼の順番待ち"), .text("workerName", "ワーカー\n別のプログラム"), .text("laterAxis", "→ 時間"),
                    .together([.text("order", "注\n文", .request), .text("wait1", "待\nつ", .waiting)]),
                    .together([.link(from: "appEarlyAnswer", to: "requestLeft", .request, label: "依頼を入れる"), .text("request", "メールと請求書", .note)]),
                    .link(from: "appEarlyAnswer", to: "userEarlyAnswer", .response, label: "0.12秒で応答"),
                    .text("free", "もう待たなくてよい", .response),
                ], startsNewPage: true),
                .init(caption: "残りは、ワーカーが後から実行します。", events: [
                    .together([.link(from: "request", to: "laterMail", .request, label: "受け取る"), .text("laterMail", "メールを送る\n0.4秒", .response)]),
                    .text("laterInvoice", "請求書のPDFを作る\n0.7秒", .response),
                    .text("laterResult", "かかる時間は同じでも、待たせない", .response),
                ]),
            ]
        )
    }()

    private static let burst = BacklogChart(
        phases: [
            .init(name: "ふだん", minutes: 5, arrivals: 50, capacity: 100),
            .init(name: "セール", minutes: 10, arrivals: 300, capacity: 100),
            .init(name: "セールの後", minutes: 45, arrivals: 50, capacity: 100),
        ],
        ticks: [5, 15, 55],
        steps: [
            .init(caption: "ふだんは、届いた分をすぐに処理できます。", until: 5, motion: 1, notes: [
                .init(text: "処理できる数のほうが多い", plot: .flow, x: 0.42, y: 0.4, tone: .response),
                .init(text: "依頼はたまらない", plot: .waiting, x: 0.42, y: 0.3, tone: .response),
            ]),
            .init(caption: "急に増えた分は、キューで待ちます。", until: 15, motion: 2, notes: [
                .init(text: "← 処理しきれない分", plot: .flow, x: 0.47, y: 0.66, tone: .note),
                .init(text: "← キューにためておく\n10分で2,000件", plot: .waiting, x: 0.5, y: 0.6, tone: .note),
            ]),
            .init(caption: "落ち着いた後に、少しずつ追い付きます。", until: 60, motion: 2.5, notes: [
                .init(text: "余裕の分で、たまった依頼を処理", plot: .flow, x: 0.65, y: 0.66, tone: .response),
                .init(text: "40分かけて、すべて処理\n依頼は失われない", plot: .waiting, x: 0.85, y: 0.7, tone: .response),
            ]),
        ]
    )

    private static let flow = BlockDiagram(
        blocks: [
            .init(id: "appName", text: "アプリ\n注文を受ける", x: 0, width: 0.26, y: 0, style: .label, lines: 2),
            .init(id: "queueName", text: "キュー\n依頼をためる", x: 0.37, width: 0.26, y: 0, style: .label, lines: 2),
            .init(id: "workerName", text: "ワーカー\n依頼を実行する", x: 0.74, width: 0.26, y: 0, style: .label, lines: 2),
            .init(id: "app", text: "注文1001を\n受けた", x: 0, width: 0.26, y: 46, lines: 2),
            .init(id: "queue", text: " ", x: 0.37, width: 0.26, y: 46, lines: 2),
            .init(id: "worker", text: " ", x: 0.74, width: 0.26, y: 46, lines: 2),
            .init(id: "queueNote", text: "", x: 0.2, width: 0.36, y: 92, style: .note, lines: 2),
            .init(id: "message", text: "", x: 0.56, width: 0.44, y: 94, style: .note),
            .init(id: "names", text: "", x: 0.3, width: 0.7, y: 144, style: .note, lines: 2),
            .init(id: "answer", text: "", x: 0, width: 0.26, y: 144, lines: 2),
            .init(id: "other", text: "", x: 0.74, width: 0.26, y: 144, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 198, style: .note),
        ],
        steps: [
            .init(caption: "依頼を保存できたら、先に応答します。", events: [
                .together([.link(from: "app", to: "queue", .request, label: "入れる"), .text("queue", "注文1001の\nメールを送る", .request)]),
                .text("message", "依頼の1件＝メッセージ"),
                .together([.link(from: "queue", to: "answer", .response, label: "保存した"), .text("answer", "利用者に\n応答する", .response)]),
                .text("result", "メールは、まだ送っていない"),
                .text("names", "アプリ＝プロデューサー（入れる側）\nワーカー＝コンシューマー（実行する側）"),
            ]),
            .init(caption: "渡した依頼も、キューに残しておきます。", events: [
                .text("queue", "注文1001の\nメールを送る"), .text("other", "別の\nワーカー"),
                .together([.link(from: "queue", to: "worker", .request, label: "渡す"), .text("worker", "メールを\n送っている", .request)]),
                .text("queueNote", "終わるまでは\n消さずに残す", .note),
                .link(from: "queue", to: "other", .waiting, label: "渡さない", isBlocked: true),
                .text("result", "処理している間は、1つのワーカーにだけ渡す"),
            ], startsNewPage: true),
            .init(caption: "完了が届いてから、依頼を消します。", events: [
                .text("queue", "注文1001の\nメールを送る"), .text("worker", "メールを\n送っている"), .text("other", "別の\nワーカー"),
                .text("worker", "メールを\n送り終えた", .response),
                .link(from: "worker", to: "queue", .response, label: "完了"),
                .text("queue", " ", .response),
                .text("queueNote", "ここで初めて\n依頼を消す", .response),
            ], startsNewPage: true),
        ]
    )

    private static let acknowledgement = SequenceDiagram(
        participants: ["ワーカーA\n依頼を実行する", "キュー\n依頼をためる", "ワーカーB\n依頼を実行する"],
        steps: [
            .init(caption: "先に完了を伝えると、依頼が失われます。", events: [
                .marker("処理の前に、完了を伝える場合"),
                .message(from: 1, to: 0, "メールの依頼", tone: .request),
                .message(from: 0, to: 1, "完了", detail: "まだ送る前", tone: .note),
                .note(at: 1, "依頼を消す", tone: .response),
                .note(at: 0, "送る前に停止", tone: .failure),
                .note(at: 1, "依頼が残っていない\n→ メールは送られない", tone: .failure),
            ]),
            .init(caption: "後で伝えると、別のワーカーに渡せます。", events: [
                .marker("処理の後に、完了を伝える場合"),
                .message(from: 1, to: 0, "メールの依頼", tone: .request),
                .note(at: 0, "送る前に停止", tone: .failure),
                .note(at: 1, "完了が届かない\n→ 依頼はまだ残っている", tone: .waiting),
                .message(from: 1, to: 2, "メールの依頼", detail: "渡し直す", tone: .request),
                .note(at: 2, "メールを送る", tone: .response),
                .message(from: 2, to: 1, "完了", tone: .response),
                .note(at: 1, "依頼を消す", tone: .response),
            ], startsNewPage: true),
            .init(caption: "その代わり、2回実行することがあります。", events: [
                .marker("送った後、完了を伝える前に止まった場合"),
                .message(from: 1, to: 0, "メールの依頼", tone: .request),
                .note(at: 0, "メールを送る", tone: .response),
                .note(at: 0, "完了を伝える前に停止", tone: .failure),
                .note(at: 1, "完了が届かない\n→ 送ったかどうか分からない", tone: .waiting),
                .message(from: 1, to: 2, "メールの依頼", detail: "渡し直す", tone: .request),
                .note(at: 2, "もう一度送る\n→ 同じメールが2通", tone: .failure),
                .note(at: 1, "失われないが、2回以上届くことがある\n＝「少なくとも1回」（at-least-once）"),
            ], startsNewPage: true),
        ]
    )

    private static let visibility: BlockDiagram = {
        let time = TimeAxis(origin: 0.25, end: 80)
        let aY: CGFloat = 34, queueY: CGFloat = 102, bY: CGFloat = 170
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "処理が、隠す時間より長い場合", x: 0, width: 1, y: 0, style: .label),
                time.name("aName", "ワーカーA\n依頼を実行する", y: aY - 7, lines: 2),
                time.name("queueName", "キュー\n依頼をためる", y: queueY - 7, lines: 2),
                time.name("bName", "ワーカーB\n依頼を実行する", y: bY - 7, lines: 2),
                time.bar("a", 0 ... 45, y: aY),
                time.bar("aShort", 0 ... 12, y: aY),
                time.bar("aStop", 12 ... 28, y: aY),
                time.bar("hide", 0 ... 30, y: queueY),
                time.bar("hideShort", 0 ... 20, y: queueY),
                time.bar("extended", 20 ... 50, y: queueY),
                time.bar("queueNote", 32 ... 80, y: queueY, style: .note),
                time.bar("removed", 52 ... 80, y: queueY, style: .note),
                time.bar("b", 30 ... 75, y: bY),
                time.bar("bNote", 0 ... 80, y: bY, style: .note),
                time.point("a0", at: 2, y: aY), time.point("queue0", at: 2, y: queueY),
                time.point("a20", at: 20, y: aY), time.point("queue20", at: 20, y: queueY),
                time.point("a45", at: 44, y: aY), time.point("queue45", at: 44, y: queueY),
                time.point("queue30", at: 30, y: queueY), time.point("b30", at: 30, y: bY),
                .init(id: "axis", text: "→ 時間", x: 0, width: 0.24, y: 206, style: .label),
                .init(id: "result", text: "", x: 0.25, width: 0.75, y: 206, style: .note),
            ],
            steps: [
                .init(caption: "渡した依頼を、一定の時間だけ隠します。", events: [
                    .together([.link(from: "queue0", to: "a0", .request, label: "渡す"), .text("a", "処理に45秒かかる", .request)]),
                    .text("hide", "30秒だけ隠す", .note),
                    .text("queueNote", "ほかのワーカーに見せない", .note),
                    .text("result", "隠す時間＝SQSの可視性タイムアウト"),
                ]),
                .init(caption: "時間が過ぎると、別のワーカーにも渡します。", events: [
                    .text("queueNote", "30秒たった → 停止とみなす", .failure),
                    .together([.link(from: "queue30", to: "b30", .failure, label: "同じ依頼を渡す"), .text("b", "同じ処理をする", .failure)]),
                    .text("result", "Aも動いているので、2回実行される", .failure),
                ]),
                .init(caption: "処理が続く間は、隠す時間を延ばします。", events: [
                    .text("title", "処理しながら、隠す時間を延ばす場合"),
                    .together([.link(from: "queue0", to: "a0", .request, label: "渡す"), .text("a", "処理に45秒かかる", .request), .text("hideShort", "隠す", .note)]),
                    .together([.link(from: "a20", to: "queue20", .note, label: "20秒で延長"), .text("extended", "さらに30秒隠す", .note)]),
                    .together([.link(from: "a45", to: "queue45", .response, label: "完了"), .text("removed", "依頼を消す", .response)]),
                    .text("bNote", "Bには渡らないので、1回で済む", .response),
                ], startsNewPage: true),
                .init(caption: "本当に止まったときは、別のワーカーに渡ります。", events: [
                    .text("title", "延長する前に、ワーカーAが止まった場合"),
                    .together([.link(from: "queue0", to: "a0", .request, label: "渡す"), .text("aShort", "処理", .request), .text("hide", "30秒だけ隠す", .note)]),
                    .text("aStop", "停止", .failure),
                    .text("queueNote", "延長が来ないまま、30秒", .note),
                    .together([.link(from: "queue30", to: "b30", .response, label: "同じ依頼を渡す"), .text("b", "代わりに処理する", .response)]),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let idempotent = BlockDiagram(
        blocks: [
            .init(id: "title", text: "届くたびに、ポイントを足す場合", x: 0, width: 1, y: 0, style: .label),
            .init(id: "queueName", text: "キュー\n依頼をためる", x: 0, width: 0.25, y: 24, style: .label, lines: 2),
            .init(id: "workerName", text: "ワーカー\n依頼を実行する", x: 0.29, width: 0.3, y: 24, style: .label, lines: 2),
            .init(id: "databaseName", text: "データベース", x: 0.74, width: 0.26, y: 24, style: .label),
            .init(id: "request1", text: "注文1001に\n100ポイント", x: 0, width: 0.25, y: 68, lines: 2),
            .init(id: "worker1", text: " ", x: 0.34, width: 0.2, y: 68, lines: 2),
            .init(id: "request2", text: "", x: 0, width: 0.25, y: 148, lines: 2),
            .init(id: "worker2", text: "", x: 0.34, width: 0.2, y: 148, lines: 2),
            .init(id: "idName", text: "", x: 0.74, width: 0.26, y: 54, style: .label),
            .init(id: "id", text: "", x: 0.74, width: 0.26, y: 75),
            .init(id: "pointName", text: "ポイント残高", x: 0.74, width: 0.26, y: 118, style: .label),
            .init(id: "point", text: "0", x: 0.74, width: 0.26, y: 142),
            .init(id: "idNote", text: "", x: 0, width: 0.62, y: 115, style: .note),
            .init(id: "result", text: "", x: 0, width: 1, y: 200, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "同じ依頼が2回届くと、2回足されます。", events: [
                .together([.link(from: "request1", to: "worker1", .request, label: "渡す"), .text("worker1", "100を\n足す", .request)]),
                .together([.link(from: "worker1", to: "point", .request, label: "+100"), .text("point", "100", .request)]),
                .text("request2", "2回目\n同じ依頼", .note),
                .together([.link(from: "request2", to: "worker2", .request, label: "渡す"), .text("worker2", "100を\n足す", .request)]),
                .together([.link(from: "worker2", to: "point", .failure, label: "+100"), .text("point", "200", .failure)]),
                .text("result", "100ポイントのはずが、200になる", .failure),
            ]),
            .init(caption: "ポイントと一緒に、依頼のIDも記録します。", events: [
                .text("title", "処理した依頼のIDも、記録する場合"), .text("idName", "処理済みのID"), .text("id", " "),
                .together([.link(from: "request1", to: "worker1", .request, label: "渡す"), .text("worker1", "記録して\n足す", .request)]),
                .together([
                    .link(from: "worker1", to: "id", .note, label: "IDを記録"), .text("id", "注文1001", .note),
                    .link(from: "worker1", to: "point", .request, label: "+100"), .text("point", "100", .response),
                ]),
                .text("result", "2つの更新は、まとめて確定する（トランザクション）"),
            ], startsNewPage: true),
            .init(caption: "IDを記録できなければ、処理済みだと分かります。", events: [
                .text("title", "処理した依頼のIDも、記録する場合"), .text("idName", "処理済みのID"), .text("id", "注文1001"), .text("point", "100"),
                .text("request1", "2回目\n同じ依頼"),
                .together([.link(from: "request1", to: "worker1", .request, label: "渡す"), .text("worker1", "まず\n記録する", .request)]),
                .link(from: "worker1", to: "id", .note, label: "記録", isBlocked: true),
                .text("idNote", "同じIDは断られる（一意制約）", .note),
                .text("worker2", "処理済み\n足さない", .response),
                .together([.link(from: "worker2", to: "request2", .response, label: "完了"), .text("request2", "依頼を\n消す", .response)]),
                .text("result", "2回届いても、100ポイントのまま\n何回処理しても結果が同じ＝冪等（べきとう）", .response),
            ], startsNewPage: true),
        ]
    )

    private static let order = BlockDiagram(
        blocks: [
            .init(id: "title", text: "1つの列を、2つのワーカーで分ける場合", x: 0, width: 1, y: 0, style: .label),
            .init(id: "queueName", text: "注文1の依頼（届いた順）", x: 0, width: 0.44, y: 30, style: .label),
            .init(id: "m1", text: "1 支払い済み", x: 0, width: 0.29, y: 56),
            .init(id: "m2", text: "2 発送済み", x: 0, width: 0.29, y: 106),
            .init(id: "a", text: "ワーカーA", x: 0.38, width: 0.25, y: 56),
            .init(id: "b", text: "ワーカーB", x: 0.38, width: 0.25, y: 106),
            .init(id: "stateName", text: "注文1の状態", x: 0.74, width: 0.26, y: 54, style: .label),
            .init(id: "state", text: "受付済み", x: 0.74, width: 0.26, y: 81),
            .init(id: "result", text: "", x: 0, width: 1, y: 152, style: .note),

            .init(id: "queue1Name", text: "", x: 0, width: 0.29, y: 30, style: .label),
            .init(id: "n1", text: "", x: 0, width: 0.29, y: 56),
            .init(id: "n2", text: "", x: 0, width: 0.29, y: 90),
            .init(id: "n2Note", text: "", x: 0.31, width: 0.4, y: 106, style: .note, lines: 2),
            .init(id: "queue2Name", text: "", x: 0, width: 0.29, y: 152, style: .label),
            .init(id: "n3", text: "", x: 0, width: 0.29, y: 178),
            .init(id: "c", text: "", x: 0.38, width: 0.25, y: 73),
            .init(id: "d", text: "", x: 0.38, width: 0.25, y: 178),
            .init(id: "state1Name", text: "", x: 0.74, width: 0.26, y: 47, style: .label),
            .init(id: "state1", text: "", x: 0.74, width: 0.26, y: 73),
            .init(id: "state2Name", text: "", x: 0.74, width: 0.26, y: 152, style: .label),
            .init(id: "state2", text: "", x: 0.74, width: 0.26, y: 178),
            .init(id: "splitResult", text: "", x: 0, width: 1, y: 218, style: .note),
        ],
        steps: [
            .init(caption: "届いた順に、1件ずつ同時に渡します。", events: [
                .together([.link(from: "m1", to: "a", .request), .text("a", "A 処理中", .request)]),
                .together([.link(from: "m2", to: "b", .request), .text("b", "B 処理中", .request)]),
            ]),
            .init(caption: "終わる順が入れ替わると、状態が戻ります。", events: [
                .together([.link(from: "b", to: "state", .response), .text("b", "B 先に終わる", .response), .text("state", "発送済み", .response)]),
                .together([.link(from: "a", to: "state", .failure), .text("a", "A 後で終わる", .failure), .text("state", "支払い済み", .failure)]),
                .text("result", "発送したのに、古い状態で上書きされた", .failure),
            ]),
            .init(caption: "同じ注文の依頼は、1つずつ渡します。", events: [
                .text("title", "注文ごとに、列を分ける場合"),
                .text("queueName", ""), .text("m1", ""), .text("m2", ""), .text("a", ""), .text("b", ""), .text("stateName", ""), .text("state", ""),
                .text("queue1Name", "注文1の列"), .text("n1", "1 支払い済み"), .text("n2", "2 発送済み"), .text("c", "ワーカーA"),
                .text("state1Name", "注文1の状態"), .text("state1", "受付済み"),
                .text("queue2Name", "注文2の列"), .text("n3", "1 支払い済み"), .text("d", "ワーカーB"),
                .text("state2Name", "注文2の状態"), .text("state2", "受付済み"),
                .together([.link(from: "n1", to: "c", .request), .text("c", "A 処理中", .request)]),
                .together([.text("n2Note", "前の依頼が終わるまで\n次は渡さない", .waiting), .mark(["n2"], .waiting)]),
                .together([.link(from: "n3", to: "d", .request), .text("d", "B 処理中", .request)]),
                .together([.link(from: "d", to: "state2", .response), .text("d", "B 終わった", .response), .text("state2", "支払い済み", .response)]),
                .text("splitResult", "注文2の依頼は、待たずに同時に進む"),
            ], startsNewPage: true),
            .init(caption: "古い状態で上書きされなくなります。", events: [
                .together([.link(from: "c", to: "state1", .response), .text("c", "A 終わった", .response), .text("state1", "支払い済み", .response)]),
                .together([.link(from: "n2", to: "c", .request), .text("c", "A 処理中", .request), .mark(["n2"], .request), .text("n2Note", "")]),
                .together([.link(from: "c", to: "state1", .response), .text("c", "A 終わった", .response), .text("state1", "発送済み", .response)]),
                .text("splitResult", "注文1の状態は、届いた順に変わる", .response),
            ]),
        ]
    )

    private static let poison: BlockDiagram = {
        /// 失敗した後に待つ時間と、横の長さを合わせる
        func attemptX(_ seconds: Double) -> Double { 0.07 * seconds }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "失敗のたびに、先頭へ戻す場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "queueName", text: "キュー\n依頼をためる", x: 0, width: 0.3, y: 26, style: .label, lines: 2),
                .init(id: "workerName", text: "ワーカー\n依頼を実行する", x: 0.4, width: 0.31, y: 26, style: .label, lines: 2),
                .init(id: "bad", text: "形式を誤った\n依頼", x: 0, width: 0.3, y: 68, lines: 2),
                .init(id: "badTop", text: "", x: 0, width: 0.3, y: 62),
                .init(id: "badBottom", text: "", x: 0, width: 0.3, y: 88),
                .init(id: "next1", text: "注文1002", x: 0, width: 0.3, y: 116),
                .init(id: "next2", text: "注文1003", x: 0, width: 0.3, y: 148),
                .init(id: "worker", text: " ", x: 0.43, width: 0.25, y: 68, lines: 2),
                .init(id: "workerTop", text: "", x: 0.43, width: 0.25, y: 62),
                .init(id: "workerBottom", text: "", x: 0.43, width: 0.25, y: 88),
                .init(id: "nextNote", text: "", x: 0.36, width: 0.64, y: 125, style: .note, lines: 2),

                .init(id: "retryName", text: "", x: 0, width: 1, y: 50, style: .label),
                .init(id: "try1", text: "", x: attemptX(0), width: 0.125, y: 86),
                .init(id: "try2", text: "", x: attemptX(1) + 0.125, width: 0.125, y: 86),
                .init(id: "try3", text: "", x: attemptX(3) + 0.25, width: 0.125, y: 86),
                .init(id: "try4", text: "", x: attemptX(7) + 0.375, width: 0.125, y: 86),
                .init(id: "retryNote", text: "", x: 0, width: 1, y: 126, style: .note),

                .init(id: "done", text: "", x: 0.8, width: 0.2, y: 75),
                .init(id: "deadName", text: "", x: 0, width: 0.4, y: 185, style: .label, lines: 3),
                .init(id: "dead", text: "", x: 0.42, width: 0.27, y: 192, lines: 2),
                .init(id: "deadNote", text: "", x: 0.72, width: 0.28, y: 192, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "直らない失敗を、繰り返してしまいます。", events: [
                    .together([.link(from: "badTop", to: "workerTop", .request, label: "渡す"), .text("worker", "失敗\n1回目", .failure)]),
                    .link(from: "workerBottom", to: "badBottom", .failure, label: "戻す"),
                    .together([.link(from: "badTop", to: "workerTop", .request, label: "渡す"), .text("worker", "失敗\n2回目", .failure)]),
                    .together([.link(from: "workerBottom", to: "badBottom", .failure, label: "戻す"), .text("worker", "失敗\n3回目…", .failure)]),
                    .together([.mark(["next1", "next2"], .waiting), .text("nextNote", "何度やっても直らないので\n後ろの依頼が、ずっと進まない", .failure)]),
                ]),
                .init(caption: "すぐにあきらめず、後でもう一度試します。", events: [
                    .text("title", "待てば直る失敗の場合（通信の失敗など）"),
                    .text("queueName", ""), .text("workerName", ""), .text("bad", ""), .text("next1", ""), .text("next2", ""), .text("worker", ""),
                    .text("retryName", "同じ依頼を、間隔を延ばしながら試す"),
                    .text("try1", "失敗", .failure),
                    .together([.link(from: "try1", to: "try2", .waiting, label: "1秒"), .text("try2", "失敗", .failure)]),
                    .together([.link(from: "try2", to: "try3", .waiting, label: "2秒待つ"), .text("try3", "失敗", .failure)]),
                    .together([.link(from: "try3", to: "try4", .waiting, label: "4秒待つ"), .text("try4", "成功", .response)]),
                    .text("retryNote", "待つ間に、通信の相手が直ることがある", .response),
                ], startsNewPage: true),
                .init(caption: "直らない依頼は、別のキューに移します。", events: [
                    .text("title", "決めた回数だけ失敗したら、移す場合"), .text("worker", "失敗\n2回目"), .text("done", " "),
                    .text("deadName", "デッドレターキュー\n（DLQ）\n直らない依頼の置き場"), .text("dead", " "),
                    .together([.link(from: "bad", to: "worker", .request, label: "渡す"), .text("worker", "失敗\n3回目", .failure)]),
                    .together([.link(from: "worker", to: "dead", .note, label: "移す"), .text("dead", "形式を誤った\n依頼", .note), .text("bad", " ")]),
                    .text("deadNote", "人が原因を調べ\n直して戻す", .note),
                ], startsNewPage: true),
                .init(caption: "後ろで待っていた依頼が、進みます。", events: [
                    .together([.link(from: "next1", to: "worker", .request), .text("worker", "注文1002", .request), .text("next1", " ")]),
                    .together([.link(from: "worker", to: "done", .response), .text("done", "完了1件", .response)]),
                    .together([.link(from: "next2", to: "worker", .request), .text("worker", "注文1003", .request), .text("next2", " ")]),
                    .together([.link(from: "worker", to: "done", .response), .text("done", "完了2件", .response)]),
                ]),
            ]
        )
    }()

    private static let backlog = BacklogChart(
        phases: [
            .init(name: "ワーカーが足りない", minutes: 60, arrivals: 100, capacity: 80),
            .init(name: "ワーカーを2倍に", minutes: 30, arrivals: 100, capacity: 160),
        ],
        ticks: [0, 30, 60, 80],
        steps: [
            .init(caption: "わずかな差でも、待つ依頼は増え続けます。", until: 30, motion: 1.8, notes: [
                .init(text: "← 毎分20件ずつ、処理しきれない", plot: .flow, x: 0.68, y: 0.55, tone: .note),
                .init(text: "← 30分で600件たまる", plot: .waiting, x: 0.6, y: 0.4, tone: .note),
            ]),
            .init(caption: "待つ依頼が多いほど、始まるのが遅れます。", until: 60, motion: 1.8, notes: [
                .init(text: "エラーは出ずに\n増え続ける", plot: .flow, x: 0.84, y: 0.5, tone: .failure),
                .init(text: "いま入れた依頼は\n15分後に始まる\n（1,200÷80）", plot: .waiting, x: 0.84, y: 0.6, tone: .failure),
            ]),
            .init(caption: "処理できる量を増やすと、追い付きます。", until: 90, motion: 2, notes: [
                .init(text: "毎分60件の余裕で減らす →", plot: .flow, x: 0.36, y: 0.8, tone: .response),
                .init(text: "20分で追い付く →", plot: .waiting, x: 0.42, y: 0.25, tone: .response),
            ]),
        ]
    )

    private static let dualWrite = SequenceDiagram(
        participants: ["アプリ\n注文を受ける", "データベース\n注文を保存する", "キュー\n依頼をためる"],
        steps: [
            .init(caption: "間で止まると、依頼が入りません。", events: [
                .marker("先に、注文を保存する場合"),
                .message(from: 0, to: 1, "注文を保存", tone: .request),
                .note(at: 1, "注文1001がある", tone: .response),
                .note(at: 0, "依頼を入れる前に停止", tone: .failure),
                .note(at: 2, "依頼がない\n→ メールが届かない", tone: .failure),
            ]),
            .init(caption: "順番を入れ替えても、直りません。", events: [
                .marker("先に、依頼を入れる場合"),
                .message(from: 0, to: 2, "メールの依頼", tone: .request),
                .message(from: 0, to: 1, "注文を保存", tone: .request),
                .message(from: 1, to: 0, "エラー", detail: "保存できない", tone: .failure),
                .note(at: 1, "注文がない", tone: .failure),
                .note(at: 2, "依頼だけが残る\n→ ない注文のメールを送る", tone: .failure),
                .note(at: 0, "別の製品なので、2つを\nまとめて確定できない"),
            ], startsNewPage: true),
        ]
    )

    private static let outbox = BlockDiagram(
        blocks: [
            .init(id: "title", text: "注文と依頼を、同じデータベースに保存する", x: 0, width: 1, y: 0, style: .label),
            .init(id: "app", text: "アプリ", x: 0, width: 0.2, y: 54, lines: 3),
            .init(id: "appTop", text: "", x: 0, width: 0.2, y: 54),
            .init(id: "appBottom", text: "", x: 0, width: 0.2, y: 82),
            .init(id: "databaseName", text: "データベース", x: 0.48, width: 0.52, y: 28, style: .label),
            .init(id: "order", text: " ", x: 0.48, width: 0.52, y: 54),
            .init(id: "row", text: " ", x: 0.48, width: 0.52, y: 82),
            .init(id: "rowLeft", text: "", x: 0.48, width: 0.26, y: 82),
            .init(id: "rowRight", text: "", x: 0.74, width: 0.26, y: 82),
            .init(id: "commit", text: "", x: 0, width: 0.45, y: 116, style: .note, lines: 2),
            .init(id: "sender", text: "", x: 0.48, width: 0.52, y: 176, lines: 2),
            .init(id: "senderLeft", text: "", x: 0.48, width: 0.26, y: 176, lines: 2),
            .init(id: "senderRight", text: "", x: 0.74, width: 0.26, y: 176, lines: 2),
            .init(id: "queueName", text: "", x: 0, width: 0.29, y: 157, style: .label),
            .init(id: "queue1", text: "", x: 0, width: 0.29, y: 183),
            .init(id: "queue2", text: "", x: 0, width: 0.29, y: 215),
            .init(id: "result", text: "", x: 0, width: 1, y: 250, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "依頼も、行として注文と一緒に保存します。", events: [
                .together([.link(from: "appTop", to: "order", .request, label: "注文を保存"), .text("order", "注文1001", .request)]),
                .together([.link(from: "appBottom", to: "row", .request, label: "依頼も保存"), .text("row", "メールの依頼：送信予定", .note)]),
                .text("commit", "2つをまとめて確定する\n片方だけ残ることはない", .response),
            ]),
            .init(caption: "別のプログラムが、後からキューに送ります。", events: [
                .text("sender", "送信処理：別のプログラム\n依頼をキューに送る"), .text("queueName", "キュー"),
                .link(from: "rowLeft", to: "senderLeft", .request, label: "送信予定を読む"),
                .together([.link(from: "sender", to: "queue1", .request, label: "送る"), .text("queue1", "メールの依頼", .request)]),
                .together([.link(from: "senderRight", to: "rowRight", .response, label: "送信済みと記録"), .text("row", "メールの依頼：送信済み", .response)]),
            ]),
            .init(caption: "記録の前に止まると、もう一度送ります。", events: [
                .text("title", "送信済みと記録する前に、止まった場合"),
                .text("order", "注文1001"), .text("row", "メールの依頼：送信予定"), .text("sender", "送信処理：別のプログラム\n依頼をキューに送る"), .text("queueName", "キュー"),
                .link(from: "rowLeft", to: "senderLeft", .request, label: "送信予定を読む"),
                .together([.link(from: "sender", to: "queue1", .request, label: "送る"), .text("queue1", "メールの依頼", .request)]),
                .text("sender", "停止\n記録していない", .failure),
                .together([.text("sender", "送信処理\n再起動した", .note), .mark(["row"], .note)]),
                .link(from: "rowLeft", to: "senderLeft", .note, label: "また送信予定を読む"),
                .together([.link(from: "sender", to: "queue2", .note), .text("queue2", "同じ依頼", .note)]),
                .text("result", "失われないが、2件になることがある\n→ 受け取る側を、冪等にしておく"),
            ], startsNewPage: true),
        ]
    )

    private static let skipLocked: BlockDiagram = {
        let rows = ["1 メール", "2 メール", "3 請求書"]
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "FOR UPDATE（選んだ行をロックする）だけの場合\nロック中の行は、外れるまで待つ", x: 0, width: 1, y: 0, style: .label, lines: 2),
                .init(id: "workerName", text: "ワーカー", x: 0, width: 0.2, y: 46, style: .label),
                .init(id: "jobName", text: "依頼のテーブル", x: 0.38, width: 0.28, y: 46, style: .label),
                .init(id: "runName", text: "取り出せる時刻", x: 0.69, width: 0.31, y: 46, style: .label),
                .init(id: "a", text: "A", x: 0, width: 0.2, y: 72),
                .init(id: "b", text: "B", x: 0, width: 0.2, y: 104),
                .init(id: "now", text: "いま 9:00", x: 0.69, width: 0.31, y: 170, style: .label),
                .init(id: "note", text: "", x: 0, width: 1, y: 204, style: .note),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 72 + CGFloat(index) * 32
                return [
                    .init(id: "job\(index)", text: rows[index], x: 0.38, width: 0.28, y: y),
                    .init(id: "run\(index)", text: "9:00から", x: 0.69, width: 0.31, y: y),
                ]
            },
            steps: [
                .init(caption: "2つのワーカーが、同じ行を取り合います。", events: [
                    .together([.link(from: "a", to: "job0", .request, label: "取る"), .text("job0", "1 ロック中", .request)]),
                    .together([.link(from: "b", to: "job0", .failure, isBlocked: true), .text("b", "B 待つ", .waiting)]),
                    .text("note", "行2が空いていても、Aが終わるまで待つ", .failure),
                ]),
                .init(caption: "待たずに、空いている行を取ります。", events: [
                    .text("title", "SKIP LOCKEDを付けた場合\nロック中の行は、待たずに飛ばす"),
                    .together([.link(from: "a", to: "job0", .request, label: "取る"), .text("job0", "1 ロック中", .request)]),
                    .together([.link(from: "b", to: "job1", .response, label: "次を取る"), .text("job1", "2 ロック中", .response)]),
                    .text("note", "別々の行を、同時に処理できる", .response),
                ], startsNewPage: true),
                .init(caption: "取った行は、しばらく取り出せなくします。", events: [
                    .together([.text("run0", "9:05から", .note), .text("run1", "9:05から", .note)]),
                    .together([.text("job0", "1 処理中"), .text("job1", "2 処理中")]),
                    .text("note", "ロックが外れても、5分後まで取り出せない"),
                ]),
                .init(caption: "止まっても、時刻が来れば取り直せます。", events: [
                    .text("title", "ワーカーAが、途中で止まった場合"), .text("job0", "1 処理中"), .text("run0", "9:05から"),
                    .text("job1", "2 完了"), .text("run1", " "), .text("job2", "3 完了"), .text("run2", " "),
                    .text("a", "A 停止", .failure),
                    .text("now", "いま 9:05", .note),
                    .together([.link(from: "b", to: "job0", .response, label: "取り直す"), .mark(["job0", "run0"], .response)]),
                    .text("note", "行が残っているので、依頼は失われない", .response),
                ], startsNewPage: true),
            ]
        )
    }()
}
