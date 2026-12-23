import KnowledgeUI
import SwiftUI

/// 形式手法の記事に差し込むアニメーション。期限付きロックと再試行の動作は、TLA+ の検査ツール TLC の結果に合わせている
enum FormalMethodsScenes {
    static let all: [KnowledgeScene] = [
        interleavings.scene(id: "fm-interleavings"),
        exploration.scene(id: "fm-exploration"),
        specification.scene(id: "fm-specification"),
        counterexample.scene(id: "fm-counterexample"),
        fencing.scene(id: "fm-fencing"),
        liveness.scene(id: "fm-liveness"),
    ]

    private static let interleavings: BlockDiagram = {
        let orders = [
            (["A読", "A書", "B読", "B書"], "2"), (["B読", "B書", "A読", "A書"], "2"),
            (["A読", "B読", "A書", "B書"], "1"), (["A読", "B読", "B書", "A書"], "1"),
            (["B読", "A読", "A書", "B書"], "1"), (["B読", "A読", "B書", "A書"], "1"),
        ]
        func cell(_ row: Int, _ column: Int) -> String { "cell\(row)-\(column)" }
        func result(_ row: Int) -> String { "result\(row)" }
        func run(_ row: Int) -> [BlockDiagram.Event] {
            let isCorrect = orders[row].1 == "2"
            return [
                .mark((0 ..< 4).map { cell(row, $0) }, isCorrect ? .response : .failure),
                .text(result(row), "結果 \(orders[row].1)"),
                .mark([result(row)], isCorrect ? .response : .failure),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "head", text: "実行の順序（左から右）", x: 0, width: 0.72, y: 0, style: .label),
            ] + orders.indices.flatMap { row -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(row) * 32
                return (0 ..< 4).map { column in
                    .init(id: cell(row, column), text: orders[row].0[column], x: Double(column) * 0.185, width: 0.17, y: y)
                } + [.init(id: result(row), text: "", x: 0.76, width: 0.24, y: y, style: .label)]
            },
            steps: [
                .init(caption: "値0のカウンターに、AとBが1ずつ足します。それぞれ、今の値を読み、1を足して書きます。片方が終わってからもう片方が動けば、2になります。", events: run(0) + run(1), secondsPerEvent: 0.35),
                .init(caption: "読んでから書くまでの間に、もう片方が読むと、どちらも0を読んで1を書きます。4つの操作でも順序は6通りあり、4通りで結果が誤ります。", events: (2 ..< 6).flatMap(run), secondsPerEvent: 0.25),
                .init(caption: "順番に呼び出すだけのテストは、上の2通りしか試しません。操作や処理の数が増えると、順序の数は急に増えます。", events: [
                    .mark((0 ..< 2).flatMap { row in (0 ..< 4).map { cell(row, $0) } }, .request),
                    .text("head", "テストで試した順序は、上の2行だけ"),
                ]),
            ]
        )
    }()

    private static let exploration = BlockDiagram(
        blocks: [
            .init(id: "s0", text: "最初の状態", x: 0.3, width: 0.4, y: 0),
            .init(id: "a", text: "Aが取得", x: 0, width: 0.45, y: 54),
            .init(id: "b", text: "Bが取得", x: 0.55, width: 0.45, y: 54),
            .init(id: "ae", text: "期限切れ", x: 0, width: 0.45, y: 108),
            .init(id: "be", text: "期限切れ", x: 0.55, width: 0.45, y: 108),
            .init(id: "ab", text: "Bが取得", x: 0, width: 0.45, y: 162),
            .init(id: "ba", text: "Aが取得", x: 0.55, width: 0.45, y: 162),
            .init(id: "abb", text: "Bが保存", x: 0, width: 0.45, y: 216),
            .init(id: "baa", text: "Aが保存", x: 0.55, width: 0.45, y: 216),
            .init(id: "bad", text: "Aが保存", x: 0, width: 0.45, y: 270),
            .init(id: "note", text: "", x: 0.5, width: 0.5, y: 270, style: .label),
        ],
        lines: [("s0", "a"), ("s0", "b"), ("a", "ae"), ("b", "be"), ("ae", "ab"), ("be", "ba"), ("ab", "abb"), ("ba", "baa"), ("abb", "bad")],
        steps: [
            .init(caption: "検査ツールは、最初の状態から、次に起こりうる操作をすべて調べます。ここでは、AとBのどちらがロックを取る場合もあります。", events: [
                .mark(["s0"], .request),
                .link(from: "s0", to: "a", .request), .mark(["a"], .request),
                .link(from: "s0", to: "b", .request), .mark(["b"], .request),
            ]),
            .init(caption: "たどり着いた状態のそれぞれから、同じことを繰り返します。一度調べた状態は記録し、二度は調べません。図では、一部だけを示します。", events: [
                .mark(["ae", "be"], .request),
                .mark(["ab", "ba"], .request),
                .mark(["abb", "baa"], .request),
            ]),
            .init(caption: "守るべき性質を破る操作が見つかると、そこまでの操作の列を示します。浅い順に調べるため、短い手順で見つかります。", events: [
                .mark(["bad"], .failure),
                .text("note", "性質に違反"),
                .mark(["note"], .failure),
                .mark(["s0", "a", "ae", "ab", "abb", "bad"], .failure),
            ]),
        ]
    )

    private static let specification = MessageDiagram(
        messages: [
            .init(title: "期限付きロックの仕様（抜粋）", parts: [
                .init(name: "状態", lines: ["VARIABLES holder, token,", "          mine, stored"], color: .blue),
                .init(name: "操作の条件", lines: ["Acquire(w) ==", "  /\\ holder = \"none\"", "  /\\ token < MaxToken"], color: .orange),
                .init(name: "操作の結果", lines: ["  /\\ holder' = w", "  /\\ token' = token + 1"], color: .green),
                .init(name: "起こりうる操作", lines: ["Next == \\/ Expire", "  \\/ \\E w \\in Workers :", "    Acquire(w) \\/ Write(w)"], color: .purple),
                .init(name: "性質", lines: ["NoStaleWrite ==", "  [][stored' >= stored]_vars"], color: .red),
            ]),
        ],
        steps: [
            .init(caption: "状態を変数で表します。holderはロックの持ち主、tokenは発行した最後の番号、mineは各自の番号、storedは保存済みの番号です。", message: 0, parts: [0]),
            .init(caption: "操作には、実行できる条件を書きます。ロックを取れるのは、持ち主がいないときに限ります。", message: 0, parts: [1]),
            .init(caption: "変数名に ' を付けると、操作の後の値を表します。ロックを取るたびに、番号を1つ増やします。", message: 0, parts: [2]),
            .init(caption: "起こりうる操作を「または」で並べます。順序は書きません。どの操作がいつ起きるかは、検査ツールがすべて試します。", message: 0, parts: [3]),
            .init(caption: "最後に、守るべき性質を書きます。保存済みの番号は、どの操作でも小さくなりません。つまり、古い持ち主が新しい結果を上書きしません。", message: 0, parts: [4]),
        ]
    )

    private static let counterexample = SequenceDiagram(
        participants: ["処理A", "ロック", "処理B", "保存先"],
        steps: [
            .init(caption: "処理Aがロックを取り、番号1を受け取ります。計算の途中で処理が長く止まり、その間にロックの期限が切れます。", events: [
                .message(from: 0, to: 1, "取得", tone: .request),
                .message(from: 1, to: 0, "番号 1", tone: .response),
                .note(at: 0, "停止", tone: .waiting),
                .note(at: 1, "期限切れ"),
            ]),
            .init(caption: "処理Bがロックを取り、番号2を受け取って結果を保存します。ここまでは、想定した動作です。", events: [
                .message(from: 2, to: 1, "取得", tone: .request),
                .message(from: 1, to: 2, "番号 2", tone: .response),
                .message(from: 2, to: 3, "保存", tone: .request),
            ]),
            .init(caption: "処理Aが再開します。期限切れに気付かないまま保存し、処理Bの新しい結果を古い結果で上書きします。", events: [
                .message(from: 0, to: 3, "古い結果を保存", tone: .failure),
                .note(at: 3, "2 → 1", tone: .failure),
            ]),
        ]
    )

    private static let fencing = SequenceDiagram(
        participants: ["処理A", "ロック", "処理B", "保存先"],
        steps: [
            .init(caption: "保存するときに、ロックの番号も送ります。保存先は、受け付けた最大の番号を記録します。処理Bの保存で、記録は2になります。", events: [
                .note(at: 0, "番号 1 で停止", tone: .waiting),
                .message(from: 2, to: 3, "番号 2", tone: .request),
                .note(at: 3, "記録 2", tone: .response),
            ]),
            .init(caption: "処理Aが、番号1で保存しようとします。記録した2より小さいため、保存先が拒否します。", events: [
                .message(from: 0, to: 3, "番号 1", tone: .request),
                .note(at: 3, "1 < 2 で拒否"),
                .message(from: 3, to: 0, "エラー", tone: .failure),
            ]),
            .init(caption: "仕様にこの条件を1行足して検査し直します。処理が2つ、ロック取得が3回までの範囲では、起こりうる81状態のすべてで違反がありませんでした。", events: [
                .note(at: 3, "違反なし", tone: .response),
            ]),
        ]
    )

    private static let liveness = BlockDiagram(
        blocks: [
            .init(id: "done", text: "完了", x: 0.6, width: 0.4, y: 0),
            .init(id: "waiting", text: "待機", x: 0, width: 0.4, y: 70),
            .init(id: "running", text: "実行中", x: 0.6, width: 0.4, y: 70),
            .init(id: "retry", text: "失敗 0回", x: 0.3, width: 0.4, y: 140),
            .init(id: "failed", text: "", x: 0.6, width: 0.4, y: 210),
            .init(id: "result", text: "", x: 0, width: 0.55, y: 210, style: .label),
        ],
        steps: [
            .init(caption: "失敗したら待機に戻って再試行する処理があります。どの状態にも誤りはなく、「悪いことが起きない」という性質は満たしています。", events: [
                .link(from: "waiting", to: "running", .request),
                .mark(["running"], .request),
                .link(from: "running", to: "done", .response),
                .mark(["done"], .response),
            ]),
            .init(caption: "「いつか完了する」という性質を検査すると、違反が見つかります。失敗し続けると、待機と実行中を繰り返し、終わりません。", events: [
                .link(from: "waiting", to: "running", .failure),
                .link(from: "running", to: "retry", .failure),
                .text("retry", "失敗 1回"),
                .link(from: "retry", to: "waiting", .failure),
                .text("retry", "失敗 2回"),
                .text("retry", "失敗 3回…"),
                .text("result", "終わらない"),
                .mark(["waiting", "running", "retry", "result"], .failure),
            ], startsNewPage: true),
            .init(caption: "3回失敗したら、「失敗」として終えます。検査では、必ず完了か失敗のどちらかに進むことを確かめられました。", events: [
                .link(from: "waiting", to: "running", .request),
                .link(from: "running", to: "done", .response),
                .link(from: "running", to: "retry", .note),
                .text("retry", "失敗 3回"),
                .text("failed", "失敗として終了"),
                .link(from: "retry", to: "failed", .note),
                .mark(["failed"], .note),
                .mark(["done"], .response),
                .text("result", "必ず終わる"),
                .mark(["result"], .response),
            ], startsNewPage: true, secondsPerEvent: 0.4),
        ]
    )
}
