import KnowledgeUI
import SwiftUI

/// 形式手法の記事に差し込むアニメーション。期限付きロックと再試行の動作は、TLA+ の検査ツール TLC の結果に合わせている
enum FormalMethodsScenes {
    static let all: [KnowledgeScene] = [
        benefit.scene(id: "fm-benefit"),
        interleavings.scene(id: "fm-interleavings"),
        levels.scene(id: "fm-levels"),
        model.scene(id: "fm-model"),
        specification.scene(id: "fm-specification"),
        exploration.scene(id: "fm-exploration"),
        counterexample.scene(id: "fm-counterexample"),
        fencing.scene(id: "fm-fencing"),
        proof.scene(id: "fm-proof"),
        liveness.scene(id: "fm-liveness"),
        stateCount.scene(id: "fm-state-count"),
    ]

    private static let benefit: BlockDiagram = {
        let phases = ["設計", "実装", "テスト", "本番"]
        func box(_ row: String, _ index: Int) -> String { "\(row)\(index)" }
        func row(_ name: String, y: CGFloat) -> [BlockDiagram.Block] {
            phases.indices.map { .init(id: box(name, $0), text: phases[$0], x: Double($0) * 0.265, width: 0.2, y: y) }
        }
        func links(_ row: String, from start: Int) -> [BlockDiagram.Event] {
            (start ..< 3).map { .link(from: box(row, $0), to: box(row, $0 + 1), .request) }
        }
        return BlockDiagram(
            blocks: [.init(id: "title1", text: "レビューとテストだけ", x: 0, width: 1, y: 0, style: .label)]
                + row("a", y: 30)
                + [.init(id: "result1", text: "", x: 0, width: 1, y: 60, style: .label),
                   .init(id: "title2", text: "設計で、すべての順序を調べる", x: 0, width: 1, y: 106, style: .label)]
                + row("b", y: 136)
                + [.init(id: "result2", text: "", x: 0, width: 1, y: 166, style: .label)],
            steps: [
                .init(caption: "設計に、まれな順序でだけ起きる誤りがあります。レビューでは、だれも気付きませんでした。", events: [
                    .mark([box("a", 0)], .note),
                    .text("result1", "設計に誤りが1つ"),
                ]),
                .init(caption: "テストでも、その順序を試さなければ成功します。誤りは本番環境まで残り、障害になって初めて見つかります。", events:
                    links("a", from: 0) + [
                        .mark([box("a", 2)], .response),
                        .mark([box("a", 3)], .failure),
                        .text("result1", "障害が起きてから見つかる"),
                        .mark(["result1"], .failure),
                    ]),
                .init(caption: "形式手法では、設計の段階で、起こりうる順序をツールがすべて調べます。誤りと、そこに至る手順が分かります。", events: [
                    .mark([box("b", 0)], .failure),
                    .text("result2", "コードを書く前に見つかる"),
                    .mark(["result2"], .failure),
                ]),
                .init(caption: "設計を直して、もう一度調べます。違反がなくなってから、実装に進みます。", events: [
                    .mark([box("b", 0)], .response),
                    .text("result2", "直した設計で作り始める"),
                    .mark(["result2"], .response),
                ] + links("b", from: 0) + [.mark((1 ..< 4).map { box("b", $0) }, .response)]),
            ]
        )
    }()

    private static let levels = BlockDiagram(
        blocks: [
            .init(id: "l3", text: "3 証明する", x: 0.72, width: 0.28, y: 0),
            .init(id: "l3a", text: "", x: 0.72, width: 0.28, y: 26, style: .label),
            .init(id: "l2", text: "2 調べる", x: 0.36, width: 0.28, y: 62),
            .init(id: "l2a", text: "", x: 0.36, width: 0.4, y: 88, style: .label),
            .init(id: "l1", text: "1 書く", x: 0, width: 0.28, y: 124),
            .init(id: "l1a", text: "", x: 0, width: 0.4, y: 150, style: .label),
        ],
        steps: [
            .init(caption: "段階1では、設計を、状態・操作・性質に分けて書きます。書くだけでも、決めていないことに気付きます。", events: [
                .mark(["l1"], .request),
                .text("l1a", "設計の抜けが分かる"),
            ]),
            .init(caption: "段階2では、書いた設計をツールに渡します。決めた範囲で、起こりうるすべての場合を自動で調べます。", events: [
                .link(from: "l1", to: "l2", .request),
                .mark(["l2"], .request),
                .text("l2a", "まれな誤りが分かる"),
            ]),
            .init(caption: "段階3では、範囲を決めずに、いつでも正しいことを証明します。最も確かですが、手間も最も大きくなります。", events: [
                .link(from: "l2", to: "l3", .request),
                .mark(["l3"], .request),
                .text("l3a", "いつでも正しい"),
            ]),
            .init(caption: "すべての段階を行う必要はありません。段階1だけでも役に立ちます。この後は、1つの例で順に進めます。", events: [
                .mark(["l1", "l1a"], .response),
                .mark(["l2", "l2a"], .response),
            ]),
        ]
    )

    private static let model: BlockDiagram = {
        func column(_ index: Int) -> (x: Double, width: Double) { (Double(index) * 0.34, 0.32) }
        let names = ["持ち主", "最後の番号", "保存済み"]
        return BlockDiagram(
            blocks: [.init(id: "head", text: "状態", x: 0, width: 1, y: 0, style: .label)]
                + names.indices.map { .init(id: "name\($0)", text: names[$0], x: column($0).x, width: column($0).width, y: 24, style: .label) }
                + [
                    .init(id: "holder", text: "なし", x: column(0).x, width: column(0).width, y: 50),
                    .init(id: "token", text: "0", x: column(1).x, width: column(1).width, y: 50),
                    .init(id: "stored", text: "0", x: column(2).x, width: column(2).width, y: 50),
                    .init(id: "operationHead", text: "", x: 0, width: 1, y: 92, style: .label),
                    .init(id: "operation", text: "", x: 0.2, width: 0.6, y: 118),
                    .init(id: "propertyHead", text: "", x: 0, width: 1, y: 160, style: .label),
                    .init(id: "property", text: "", x: 0, width: 1, y: 186),
                ],
            steps: [
                .init(caption: "状態は、ある時点の値の組です。この例では、ロックの持ち主、最後に発行した番号、保存済みの結果の番号の3つです。", events: [
                    .mark(["holder"], .request), .mark(["token"], .request), .mark(["stored"], .request),
                ]),
                .init(caption: "操作は、状態を変える出来事です。処理Aがロックを取ると、持ち主と番号が変わります。", events: [
                    .text("operationHead", "操作"),
                    .text("operation", "Aが取得"),
                    .mark(["operation"], .note),
                    .text("holder", "A"), .mark(["holder"], .note),
                    .text("token", "1"), .mark(["token"], .note),
                ], secondsPerEvent: 0.4),
                .init(caption: "期限切れも、操作として書きます。続けて処理Bが取得して保存すると、保存済みの番号が2になります。", events: [
                    .mark(["holder", "token"], .request),
                    .text("operation", "期限切れ"), .text("holder", "なし"), .mark(["holder"], .note),
                    .text("operation", "Bが取得"), .text("holder", "B"), .text("token", "2"), .mark(["token"], .note),
                    .text("operation", "Bが保存"), .text("stored", "2"), .mark(["stored"], .note),
                ], secondsPerEvent: 0.4),
                .init(caption: "性質は、どの操作の後でも守りたいことです。新しい結果を古い結果で上書きしないことを、番号の大小で表します。", events: [
                    .text("propertyHead", "性質"),
                    .text("property", "保存済みの番号は、小さくならない"),
                    .mark(["property"], .response),
                ]),
            ]
        )
    }()

    private static let proof: BlockDiagram = {
        let rows = [("取得", "変わらない"), ("期限切れ", "変わらない"), ("保存", "記録以上の番号だけ")]
        return BlockDiagram(
            blocks: [
                .init(id: "range", text: "処理の数", x: 0, width: 0.3, y: 0, style: .label),
                .init(id: "two", text: "2つ", x: 0.32, width: 0.2, y: 0),
                .init(id: "five", text: "5つ", x: 0.56, width: 0.2, y: 0),
                .init(id: "many", text: "6つ以上", x: 0.8, width: 0.2, y: 0),
                .init(id: "operationHead", text: "操作", x: 0, width: 0.3, y: 44, style: .label),
                .init(id: "valueHead", text: "保存済みの番号は", x: 0.32, width: 0.44, y: 44, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 72 + CGFloat(index) * 34
                return [
                    .init(id: "operation\(index)", text: rows[index].0, x: 0, width: 0.3, y: y),
                    .init(id: "value\(index)", text: "", x: 0.32, width: 0.44, y: y),
                    .init(id: "check\(index)", text: "", x: 0.8, width: 0.2, y: y, style: .label),
                ]
            } + [.init(id: "result", text: "", x: 0, width: 1, y: 180)],
            steps: [
                .init(caption: "段階2で調べたのは、処理が5つまでの範囲です。6つ以上でも正しいとは、まだ言えません。", events: [
                    .mark(["two"], .response), .mark(["five"], .response), .mark(["many"], .note),
                ]),
                .init(caption: "証明では、処理の数ではなく、操作を1つずつ見ます。取得と期限切れは、保存済みの番号を変えません。", events: [
                    .text("value0", rows[0].1), .text("check0", "減らない"), .mark(["value0", "check0"], .response),
                    .text("value1", rows[1].1), .text("check1", "減らない"), .mark(["value1", "check1"], .response),
                ], secondsPerEvent: 0.5),
                .init(caption: "保存は、記録以上の番号だけを受け付けます。そのため、保存でも番号は小さくなりません。", events: [
                    .text("value2", rows[2].1), .text("check2", "減らない"), .mark(["value2", "check2"], .response),
                ]),
                .init(caption: "どの操作でも小さくならないので、何回行っても、処理がいくつあっても、小さくなりません。すべての場合を示せました。", events: [
                    .text("result", "処理がいくつでも正しい"),
                    .mark(["result"], .response),
                    .mark(["many"], .response),
                ]),
            ]
        )
    }()

    private static let stateCount: BlockDiagram = {
        // 番号の比較を足した仕様を、TLC で調べたときの状態の数
        let results = [("2つ・3回", 81), ("3つ・4回", 625), ("4つ・5回", 5_393), ("5つ・6回", 52_271)]
        let widest = 0.42
        func events(_ indices: Range<Int>) -> [BlockDiagram.Event] {
            indices.flatMap { index -> [BlockDiagram.Event] in
                [.text("bar\(index)", " "), .mark(["bar\(index)"], .request), .text("count\(index)", results[index].1.formatted())]
            }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "head", text: "処理の数・取得の上限", x: 0, width: 0.45, y: 0, style: .label),
                .init(id: "countHead", text: "状態の数", x: 0.62, width: 0.38, y: 0, style: .label),
            ] + results.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 30 + CGFloat(index) * 36
                let width = max(widest * Double(results[index].1) / Double(results.last!.1), 0.006)
                return [
                    .init(id: "name\(index)", text: results[index].0, x: 0, width: 0.29, y: y),
                    .init(id: "bar\(index)", text: "", x: 0.32, width: width, y: y),
                    .init(id: "count\(index)", text: "", x: 0.78, width: 0.22, y: y, style: .label),
                ]
            },
            steps: [
                .init(caption: "処理が2つ、ロックの取得が3回までなら、状態は81です。ツールは一瞬で調べ終わります。", events: events(0 ..< 1)),
                .init(caption: "処理と回数を1つずつ増やすと、状態は8倍から10倍に増えていきます。", events: events(1 ..< 4), secondsPerEvent: 0.35),
                .init(caption: "そのため、小さい範囲から始めます。2つの処理だけでも、この記事の上書きの誤りは見つかりました。", events: [
                    .mark(["name0", "bar0", "count0"], .response),
                ]),
            ]
        )
    }()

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
