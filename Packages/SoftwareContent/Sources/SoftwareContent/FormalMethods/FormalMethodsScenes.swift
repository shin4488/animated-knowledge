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
        func row(_ name: String, y: CGFloat, texts: [String]) -> [BlockDiagram.Block] {
            texts.indices.map { .init(id: "\(name)\($0)", text: texts[$0], x: Double($0) * 0.265, width: 0.205, y: y, lines: 2) }
        }
        return BlockDiagram(
            blocks: [.init(id: "title1", text: "レビューとテストだけの場合", x: 0, width: 1, y: 0, style: .label)]
                + row("a", y: 26, texts: ["設計", "実装", "テスト", "本番"])
                + [
                    .init(id: "note0", text: "", x: 0, width: 0.46, y: 72, style: .note, lines: 2),
                    .init(id: "note2", text: "", x: 0.495, width: 0.24, y: 72, style: .note, lines: 2),
                    .init(id: "note3", text: "", x: 0.76, width: 0.24, y: 72, style: .note, lines: 2),
                    .init(id: "title2", text: "", x: 0, width: 1, y: 134, style: .label),
                ]
                + row("b", y: 160, texts: ["", "", "", ""])
                + [
                    .init(id: "check", text: "", x: 0, width: 0.46, y: 206, style: .note, lines: 2),
                    .init(id: "result", text: "", x: 0.495, width: 0.505, y: 206, style: .note, lines: 2),
                ],
            steps: [
                .init(caption: "設計に、見つけにくい誤りがあります。", events: [
                    .text("a0", "設計\n誤りあり", .note),
                    .text("note0", "まれな順序で動くと起きる\nレビューで気付かなかった", .note),
                ]),
                .init(caption: "テストに通り、誤りは本番まで残ります。", events: [
                    .together([.link(from: "a0", to: "a1", .note), .text("a1", "実装\n誤りあり", .note)]),
                    .together([.link(from: "a1", to: "a2", .note), .text("a2", "テスト\n成功", .response)]),
                    .text("note2", "その順序は\n試していない", .note),
                    .together([.link(from: "a2", to: "a3", .failure), .text("a3", "本番\n障害", .failure)]),
                    .text("note3", "障害で初めて\n見つかる", .failure),
                ]),
                .init(caption: "形式手法を使うと、設計の段階で見つかります。", events: [
                    .together([
                        .text("title2", "形式手法：設計の段階で、すべての順序をツールが試す"), .text("b0", "設計\n誤りあり", .note),
                        .text("b1", "実装"), .text("b2", "テスト"), .text("b3", "本番"),
                    ]),
                    .together([.text("b0", "設計\n誤り発見", .failure), .text("check", "誤りと、そこに至る手順が\n分かる", .failure)]),
                ]),
                .init(caption: "直した設計で、実装を始めます。", events: [
                    .text("b0", "設計\n直した", .response),
                    .text("check", "もう一度調べて\n誤りなし", .response),
                    .together([.link(from: "b0", to: "b1", .response), .mark(["b1"], .response)]),
                    .together([.link(from: "b1", to: "b2", .response), .mark(["b2"], .response)]),
                    .together([.link(from: "b2", to: "b3", .response), .mark(["b3"], .response)]),
                    .text("result", "コードを書く前に\n見つけて直せた", .response),
                ]),
            ]
        )
    }()

    private static let interleavings: BlockDiagram = {
        // 上2つは、片方が終わってからもう片方が動く順序
        let orders = [
            ["A読む", "A書く", "B読む", "B書く"], ["B読む", "B書く", "A読む", "A書く"],
            ["A読む", "B読む", "A書く", "B書く"], ["A読む", "B読む", "B書く", "A書く"],
            ["B読む", "A読む", "A書く", "B書く"], ["B読む", "A読む", "B書く", "A書く"],
        ]
        let correct = 0 ..< 2, wrong = 2 ..< 6
        func column(_ index: Int) -> Double { 0.21 + Double(index) * 0.2 }
        func cells(_ rows: Range<Int>) -> [String] { rows.flatMap { row in (0 ..< 4).map { "cell\(row)-\($0)" } } }
        func results(_ rows: Range<Int>) -> [String] { rows.map { "result\($0)" } }
        func result(_ rows: Range<Int>, _ text: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.mark(cells(rows), tone)] + results(rows).map { .text($0, text, tone) })
        }
        let names: [BlockDiagram.Event] = [.text("nameA", "処理A"), .text("nameCounter", "カウンター\nの値"), .text("nameB", "処理B")]
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "nameA", text: "", x: 0, width: 0.2, y: 28, style: .label),
                .init(id: "nameCounter", text: "", x: 0, width: 0.2, y: 81, style: .label, lines: 2),
                .init(id: "nameB", text: "", x: 0, width: 0.2, y: 148, style: .label),
                .init(id: "sum", text: "", x: 0, width: 1, y: 188, style: .note),
                .init(id: "tested", text: "", x: 0, width: 1, y: 92, style: .note),
                .init(id: "missed", text: "", x: 0, width: 1, y: 256, style: .note),
            ] + (0 ..< 4).flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "a\(index)", text: "", x: column(index), width: 0.185, y: 28),
                    .init(id: "value\(index)", text: "", x: column(index), width: 0.185, y: 88),
                    .init(id: "b\(index)", text: "", x: column(index), width: 0.185, y: 148),
                ]
            } + orders.indices.flatMap { row -> [BlockDiagram.Block] in
                let y = 26 + CGFloat(row) * 32 + (row < 2 ? 0 : 38)
                return (0 ..< 4).map { .init(id: "cell\(row)-\($0)", text: "", x: Double($0) * 0.18, width: 0.17, y: y) }
                    + [.init(id: "result\(row)", text: "", x: 0.73, width: 0.27, y: y, style: .label)]
            },
            steps: [
                .init(caption: "片方が終わってから動けば、正しく足せます。", events: [
                    .text("title", "AとBが1ずつ足す：Aが終わってから、Bが動く"),
                ] + names + [
                    .text("value0", "0"),
                    .together([.link(from: "value0", to: "a0", .request), .text("a0", "0を読む", .request)]),
                    .together([.text("a1", "1を書く", .request), .link(from: "a1", to: "value1", .request), .text("value1", "1", .request)]),
                    .together([.text("value2", "1"), .link(from: "value2", to: "b2", .response), .text("b2", "1を読む", .response)]),
                    .together([.text("b3", "2を書く", .response), .link(from: "b3", to: "value3", .response), .text("value3", "2", .response)]),
                    .text("sum", "2回足して2になる：正しい", .response),
                ], startsNewPage: true),
                .init(caption: "書く前に読まれると、1回分が消えます。", events: [
                    .text("title", "AとBが1ずつ足す：Aが書く前に、Bが読む"),
                ] + names + [
                    .text("value0", "0"),
                    .together([.link(from: "value0", to: "a0", .request), .text("a0", "0を読む", .request)]),
                    .together([.text("value1", "0"), .link(from: "value1", to: "b1", .failure), .text("b1", "0を読む", .failure)]),
                    .together([.text("a2", "1を書く", .request), .link(from: "a2", to: "value2", .request), .text("value2", "1", .request)]),
                    .together([.text("b3", "1を書く", .failure), .link(from: "b3", to: "value3", .failure), .text("value3", "1", .failure)]),
                    .text("sum", "2回足したのに1のまま：誤り", .failure),
                ], startsNewPage: true),
                .init(caption: "4つの操作だけでも、順序は6通りあります。", events: [
                    .text("title", "起こりうる順序は6通り（左から順に動く）"),
                ] + orders.indices.flatMap { row in (0 ..< 4).map { .text("cell\(row)-\($0)", orders[row][$0]) } } + [
                    result(correct, "結果2：正しい", .response),
                    result(wrong, "結果1：誤り", .failure),
                    .text("missed", "処理が3つなら90通り、4つなら2,520通り", .note),
                ], startsNewPage: true),
                .init(caption: "形式手法は、6通りすべてを調べます。", events: [
                    .together([.mark(cells(correct), .request), .text("tested", "順番に呼び出すテストが試すのは、上の2つだけ", .request)]),
                    .text("missed", "形式手法は残りの4つも調べ、誤りを見つける", .response),
                ]),
            ]
        )
    }()

    private static let levels: BlockDiagram = {
        func row(_ index: Int, _ name: String, y: CGFloat) -> [BlockDiagram.Block] {
            [
                .init(id: "level\(index)", text: name, x: 0, width: 0.27, y: y, lines: 2),
                .init(id: "work\(index)", text: "", x: 0.31, width: 0.37, y: y, lines: 2),
                .init(id: "gain\(index)", text: "", x: 0.71, width: 0.29, y: y, style: .note, lines: 2),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "levelHead", text: "段階", x: 0, width: 0.27, y: 0, style: .label),
                .init(id: "workHead", text: "すること", x: 0.31, width: 0.37, y: 0, style: .label),
                .init(id: "gainHead", text: "得られること", x: 0.71, width: 0.29, y: 0, style: .label),
            ] + row(1, "1 書く", y: 26) + row(2, "2 調べる", y: 104) + row(3, "3 証明する", y: 182)
                + [.init(id: "result", text: "", x: 0, width: 1, y: 240, style: .note)],
            steps: [
                .init(caption: "書くだけでも、決めていないことに気付きます。", events: [
                    .text("level1", "1 書く\n手間：小", .request),
                    .text("work1", "設計を状態・操作・\n性質に分けて書く", .request),
                    .text("gain1", "設計の抜けに\n気付く", .response),
                ]),
                .init(caption: "書いた設計を、ツールが自動で調べます。", events: [
                    .together([.link(from: "level1", to: "level2", .request, label: "設計を渡す"), .text("level2", "2 調べる\n手間：中", .request)]),
                    .text("work2", "決めた範囲の場合を\nツールがすべて試す", .request),
                    .text("gain2", "まれな誤りが\n見つかる", .response),
                ]),
                .init(caption: "証明は最も確かで、手間も最も大きいです。", events: [
                    .together([.link(from: "level2", to: "level3", .request, label: "さらに確かに"), .text("level3", "3 証明する\n手間：大", .request)]),
                    .text("work3", "範囲を決めずに\n正しいことを示す", .request),
                    .text("gain3", "設計がいつでも\n正しいと言える", .response),
                ]),
                .init(caption: "すべての段階を行わなくてもかまいません。", events: [
                    .mark(["level1", "work1"], .response),
                    .text("result", "段階1だけで止めても、役に立つ", .response),
                ]),
            ]
        )
    }()

    private static let model: BlockDiagram = {
        let values = [("ロックの持ち主", "なし", "今、ロックを持つ処理"), ("最後の番号", "0", "取るたびに1つ増える"), ("保存済みの番号", "0", "保存した結果に付く番号")]
        let history = [("最初", "なし", "0", "0"), ("Aが取得", "A", "1", "0"), ("期限切れ", "なし", "1", "0"), ("Bが取得", "B", "2", "0"), ("Bが保存", "B", "2", "2")]
        /// 操作と、変わった値だけに色を付ける
        func operation(_ row: Int, changes: [Int]) -> [BlockDiagram.Event] {
            let cells = [history[row].1, history[row].2, history[row].3]
            return [
                .text("operation\(row)", history[row].0, .request),
                .together(cells.indices.map { .text("cell\(row)-\($0)", cells[$0], changes.contains($0) ? .note : nil) }),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "example", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "lock", text: "", x: 0, width: 1, y: 24, style: .note),
                .init(id: "expiry", text: "", x: 0, width: 1, y: 56, style: .note),
                .init(id: "stateHead", text: "", x: 0, width: 1, y: 98, style: .label),
                .init(id: "tableHead", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "operationHead", text: "", x: 0, width: 0.27, y: 22, style: .label, lines: 2),
                .init(id: "propertyHead", text: "", x: 0, width: 1, y: 242, style: .label),
                .init(id: "property", text: "", x: 0, width: 1, y: 266, style: .note, lines: 2),
            ] + values.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 124 + CGFloat(index) * 34
                return [
                    .init(id: "name\(index)", text: "", x: 0, width: 0.32, y: y),
                    .init(id: "value\(index)", text: "", x: 0.34, width: 0.15, y: y),
                    .init(id: "meaning\(index)", text: "", x: 0.52, width: 0.48, y: y, style: .note),
                    .init(id: "head\(index)", text: "", x: 0.3 + Double(index) * 0.24, width: 0.22, y: 22, style: .label, lines: 2),
                ]
            } + history.indices.flatMap { row -> [BlockDiagram.Block] in
                let y = 68 + CGFloat(row) * 34
                return [.init(id: "operation\(row)", text: "", x: 0, width: 0.27, y: y)]
                    + (0 ..< 3).map { .init(id: "cell\(row)-\($0)", text: "", x: 0.3 + Double($0) * 0.24, width: 0.22, y: y) }
            },
            steps: [
                .init(caption: "ロックの状態を、3つの値で表します。", events: [
                    .text("example", "例：期限付きのロック（1つずつ使わせる仕組み）"),
                    .text("lock", "同じ集計を、先にロックを取った処理だけが行う"),
                    .text("expiry", "処理が止まっても残らないよう、期限で切れる"),
                    .text("stateHead", "状態：ある時点の値の組"),
                ] + values.indices.map { index in
                    .together([.text("name\(index)", values[index].0, .request), .text("value\(index)", values[index].1, .request), .text("meaning\(index)", values[index].2)])
                }, startsNewPage: true),
                .init(caption: "操作が起きるたびに、値が変わります。", events: [
                    .text("tableHead", "処理AとBが、同じロックを使う"), .text("operationHead", "操作\n状態を変える"),
                    .text("head0", "ロックの\n持ち主"), .text("head1", "最後の\n番号"), .text("head2", "保存済みの\n番号"),
                    .text("operation0", "最初"), .text("cell0-0", "なし"), .text("cell0-1", "0"), .text("cell0-2", "0"),
                ] + operation(1, changes: [0, 1]), startsNewPage: true),
                .init(caption: "期限切れも、操作として書きます。", events: operation(2, changes: [0]) + operation(3, changes: [0, 1]) + operation(4, changes: [2])),
                .init(caption: "最後に、いつも守りたいことを書きます。", events: [
                    .text("propertyHead", "性質：どの操作の後でも守ること"),
                    .together([
                        .mark(history.indices.map { "cell\($0)-2" }, .response),
                        .text("property", "保存済みの番号は、小さくならない\n（新しい結果を、古い結果で上書きしない）", .response),
                    ]),
                ]),
            ]
        )
    }()

    /// `\*` から後ろは、TLA+ のコメント。`/\` と `\/` は、等幅でない文字だと重なって読めないため、細い空白を挟む
    private static let specification = MessageDiagram(
        messages: [
            .init(title: #"設計を書く言語TLA+の例（抜粋、\* はコメント）"#, parts: [
                .init(name: "状態", lines: [
                    #"VARIABLES holder,  \* ロックの持ち主"#,
                    #"          token,   \* 最後の番号"#,
                    #"          mine,    \* 各処理が持つ番号"#,
                    #"          stored   \* 保存済みの番号"#,
                ], color: .blue),
                .init(name: "操作", lines: [
                    #"Acquire(w) ==  \* 処理wがロックを取る"#,
                    #"  /\ holder = "none"   \* 持ち主なし"#,
                    #"  /\ token < MaxToken  \* かつ、番号が上限未満"#,
                ], color: .orange, note: #"== は定義、/\#u{2009}\ は「かつ」。そろったときだけ取れる"#),
                .init(name: "結果", lines: [
                    #"  /\ holder' = w         \* 持ち主はw"#,
                    #"  /\ token' = token + 1  \* 1増やす"#,
                ], color: .green, note: "' を付けた名前は、操作の後の値"),
                .init(name: "次の操作", lines: [
                    #"Next == \/ Expire        \* 期限切れ"#,
                    #"  \/ \E w \in Workers : \* どれかの処理"#,
                    #"    Acquire(w) \/ Write(w) \* 取得か保存"#,
                ], color: .purple, note: #"\\#u{2009}/ は「または」。ツールがすべての順序を試す"#),
                .init(name: "性質", lines: [
                    "NoStaleWrite ==",
                    "  [][stored' >= stored]_vars",
                ], color: .red, note: "保存済みの番号は、どの操作でも小さくならない"),
            ]),
        ],
        steps: [
            .init(caption: "各処理が持つ番号を足し、4つの変数で表します。", message: 0, parts: [0]),
            .init(caption: "操作には、実行できる条件を書きます。", message: 0, parts: [1]),
            .init(caption: "続けて、操作の後の値を書きます。", message: 0, parts: [2]),
            .init(caption: "起こりうる操作を「または」で並べます。", message: 0, parts: [3]),
            .init(caption: "最後に、守るべき性質を書きます。", message: 0, parts: [4]),
        ]
    )

    private static let exploration: BlockDiagram = {
        let path = [("a", "1 Aが取得"), ("expired", "2 期限切れ"), ("b2", "3 Bが取得"), ("saved", "4 Bが保存"), ("stale", "5 Aが保存")]
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "モデル検査：起こりうる操作を、すべて試す（一部）", x: 0, width: 1, y: 0, style: .label),
                .init(id: "start", text: "最初の状態", x: 0.5, width: 0.335, y: 26),
                .init(id: "a", text: "", x: 0.34, width: 0.27, y: 78),
                .init(id: "b", text: "", x: 0.72, width: 0.28, y: 78),
                .init(id: "written", text: "", x: 0, width: 0.27, y: 130),
                .init(id: "expired", text: "", x: 0.34, width: 0.27, y: 130),
                .init(id: "other", text: "", x: 0.66, width: 0.34, y: 130, style: .note, lines: 2),
                .init(id: "same", text: "", x: 0, width: 0.27, y: 190),
                .init(id: "b2", text: "", x: 0.34, width: 0.27, y: 190),
                .init(id: "sameNote", text: "", x: 0, width: 0.31, y: 222, style: .note, lines: 3),
                .init(id: "saved", text: "", x: 0.34, width: 0.27, y: 242),
                .init(id: "savedNote", text: "", x: 0.66, width: 0.34, y: 242, style: .note),
                .init(id: "stale", text: "", x: 0.34, width: 0.27, y: 294),
                .init(id: "staleNote", text: "", x: 0.66, width: 0.34, y: 287, style: .note, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 336, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "どちらが先にロックを取る場合も調べます。", events: [
                    .mark(["start"], .request),
                    .together([
                        .link(from: "start", to: "a", .request), .text("a", "Aが取得", .request),
                        .link(from: "start", to: "b", .request), .text("b", "Bが取得", .request),
                    ]),
                    .text("other", "Bが先の場合も\n同じように続ける"),
                ]),
                .init(caption: "着いた状態から、また全部の操作を試します。", events: [
                    .together([
                        .link(from: "a", to: "written", .request), .text("written", "Aが保存", .request),
                        .link(from: "a", to: "expired", .request), .text("expired", "期限切れ", .request),
                    ]),
                    .together([.link(from: "written", to: "same", .request), .text("same", "期限切れ", .request)]),
                    .together([.link(from: "expired", to: "same", .waiting, label: "Aが保存"), .mark(["same"], .waiting)]),
                    .text("sameNote", "どちらから来ても\n同じ状態なので\n二度は調べない", .waiting),
                    .together([.link(from: "expired", to: "b2", .request), .text("b2", "Bが取得", .request)]),
                ]),
                .init(caption: "性質を破る操作が、見つかりました。", events: [
                    .together([.link(from: "b2", to: "saved", .request), .text("saved", "Bが保存", .request)]),
                    .text("savedNote", "保存済みの番号は2", .request),
                    .together([.link(from: "saved", to: "stale", .failure), .text("stale", "Aが保存", .failure)]),
                    .text("staleNote", "2から1に減る\n性質に違反", .failure),
                ]),
                .init(caption: "どうすれば違反が起きるのかも分かります。", events: [
                    .together([.mark(["start"], .failure)] + path.map { .text($0.0, $0.1, .failure) }),
                    .text("result", "違反に至る1から5の手順（反例）を、ツールが示す\n浅い順に調べるので、手順は短い", .failure),
                ]),
            ]
        )
    }()

    private static let counterexample = SequenceDiagram(
        participants: ["処理A\n集計する", "ロック\n番号を渡す", "処理B\n集計する", "保存先\n結果を持つ"],
        steps: [
            .init(caption: "処理Aが止まり、ロックの期限が切れます。", events: [
                .marker("ツールが見つけた反例（違反に至る手順）"),
                .message(from: 0, to: 1, "取得", detail: "使いたい", tone: .request),
                .message(from: 1, to: 0, "番号 1", detail: "使ってよい", tone: .response),
                .note(at: 0, "集計の途中で\n長く止まる", tone: .waiting),
                .note(at: 1, "期限切れ\nほかの処理が取れる"),
            ]),
            .init(caption: "処理Bが、新しい結果を保存します。", events: [
                .marker("Aが止まっている間に"),
                .message(from: 2, to: 1, "取得", detail: "使いたい", tone: .request),
                .message(from: 1, to: 2, "番号 2", detail: "使ってよい", tone: .response),
                .message(from: 2, to: 3, "保存", detail: "番号2の結果", tone: .request),
                .note(at: 3, "番号2の\n新しい結果", tone: .response),
            ], startsNewPage: true),
            .init(caption: "処理Aが、古い結果で上書きします。", events: [
                .note(at: 0, "動き出す\n期限切れに気付かない", tone: .failure),
                .message(from: 0, to: 3, "保存", detail: "番号1の古い結果", tone: .failure),
                .note(at: 3, "番号1の古い結果に\n戻ってしまう", tone: .failure),
            ]),
        ]
    )

    private static let fencing = SequenceDiagram(
        participants: ["処理A\n番号1を持つ", "保存先\n番号を比べる", "処理B\n番号2を持つ"],
        steps: [
            .init(caption: "保存先が、受け付けた番号を覚えます。", events: [
                .marker("直した設計：保存のときに、番号も送る"),
                .note(at: 0, "長く止まっている", tone: .waiting),
                .message(from: 2, to: 1, "結果を保存", detail: "番号2", tone: .request),
                .note(at: 1, "保存して\n最大の番号「2」を記録", tone: .response),
            ]),
            .init(caption: "番号が古い保存は、拒否されます。", events: [
                .note(at: 0, "動き出す", tone: .waiting),
                .message(from: 0, to: 1, "結果を保存", detail: "番号1", tone: .request),
                .note(at: 1, "1は、記録した2より小さい\n→ 保存しない"),
                .message(from: 1, to: 0, "エラー", detail: "番号が古い", tone: .failure),
                .note(at: 1, "Bの新しい結果が残る", tone: .response),
            ]),
            .init(caption: "直した設計を、もう一度調べます。", events: [
                .marker("この条件を仕様に足す"),
                .note(at: 1, "記録した番号以上のときだけ\n保存できる", tone: .request),
                .marker("ツールで、すべての順序を調べ直す"),
                .note(at: 1, "81の状態すべてで、違反なし\n（処理が2つ、取得が3回までの範囲）", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let proof: BlockDiagram = {
        let rows = [("取得", "n", "番号を\n変えない"), ("期限切れ", "n", "番号を\n変えない"), ("保存", "n以上", "記録した番号\n以上だけ保存")]
        func check(_ index: Int) -> [BlockDiagram.Event] {
            [
                .together([.mark(["operation\(index)"], .request), .text("before\(index)", "n")]),
                .text("reason\(index)", rows[index].2, .response),
                .together([.link(from: "before\(index)", to: "after\(index)", .response), .text("after\(index)", rows[index].1, .response)]),
            ]
        }
        // 1つの式にまとめると、型の推論に時間がかかり、コンパイルできないことがある
        var ranges = [BlockDiagram.Block(id: "rangeHead", text: "処理の数がいくつなら、正しいと言えるか", x: 0, width: 1, y: 0, style: .label)]
        for index in 0 ..< 4 {
            ranges.append(.init(id: "count\(index)", text: "\(index + 2)つ", x: Double(index) * 0.165, width: 0.15, y: 24))
        }
        let proofRows = rows.indices.flatMap { index -> [BlockDiagram.Block] in
            let y = 160 + CGFloat(index) * 45
            return [
                .init(id: "operation\(index)", text: "", x: 0, width: 0.25, y: y + 7),
                .init(id: "before\(index)", text: "", x: 0.28, width: 0.15, y: y + 7),
                .init(id: "after\(index)", text: "", x: 0.53, width: 0.16, y: y + 7),
                .init(id: "reason\(index)", text: "", x: 0.72, width: 0.28, y: y, style: .note, lines: 2),
            ]
        }
        return BlockDiagram(
            blocks: ranges + [
                .init(id: "many", text: "6つ以上", x: 0.7, width: 0.3, y: 24),
                .init(id: "checked", text: "", x: 0, width: 0.645, y: 54, style: .note),
                .init(id: "unchecked", text: "", x: 0.7, width: 0.3, y: 54, style: .note),
                .init(id: "proofHead", text: "", x: 0, width: 1, y: 96, style: .label),
                .init(id: "operationHead", text: "", x: 0, width: 0.25, y: 125, style: .label),
                .init(id: "beforeHead", text: "", x: 0.28, width: 0.41, y: 118, style: .label, lines: 2),
                .init(id: "reasonHead", text: "", x: 0.72, width: 0.28, y: 125, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 300, style: .note, lines: 2),
                .init(id: "tool", text: "", x: 0, width: 1, y: 346, style: .note),
            ] + proofRows,
            steps: [
                .init(caption: "ツールが調べられるのは、決めた範囲だけです。", events: [
                    .together([.mark((0 ..< 4).map { "count\($0)" }, .response), .text("checked", "取得の回数を限って調べ、違反なし", .response)]),
                    .together([.mark(["many"], .note), .text("unchecked", "調べていない", .note)]),
                ]),
                .init(caption: "証明では、処理の数ではなく操作を見ます。", events: [
                    .together([
                        .text("proofHead", "証明：操作を1つずつ見る"),
                        .text("operationHead", "操作"), .text("beforeHead", "保存済みの番号\n前 → 後"), .text("reasonHead", "理由"),
                        .text("operation0", rows[0].0), .text("operation1", rows[1].0), .text("operation2", rows[2].0),
                    ]),
                ] + check(0) + check(1)),
                .init(caption: "保存でも、番号は小さくなりません。", events: check(2)),
                .init(caption: "数えなくても、すべての場合を示せました。", events: [
                    .text("result", "どの操作でも、番号は小さくならない\n→ 何回行っても、処理がいくつでも同じ", .response),
                    .together([.mark(["many"], .response), .text("unchecked", "証明できた", .response)]),
                    .text("tool", "証明に抜けがないかは、LeanやRocqが確かめる"),
                ]),
            ]
        )
    }()

    private static let liveness = BlockDiagram(
        blocks: [
            .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
            .init(id: "done", text: "完了", x: 0.64, width: 0.36, y: 28),
            .init(id: "waiting", text: "待機", x: 0, width: 0.32, y: 98),
            .init(id: "running", text: "実行中", x: 0.64, width: 0.36, y: 98),
            .init(id: "retry", text: "", x: 0.3, width: 0.32, y: 168),
            .init(id: "failed", text: "", x: 0.6, width: 0.4, y: 230),
            .init(id: "result", text: "", x: 0, width: 0.56, y: 223, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "失敗しても、誤った状態にはなりません。", events: [
                .text("title", "失敗したら、待機に戻ってやり直す処理"),
                .together([.link(from: "waiting", to: "running", .request, label: "始める"), .mark(["running"], .request)]),
                .together([.link(from: "running", to: "done", .response, label: "成功"), .mark(["done"], .response)]),
                .together([.link(from: "running", to: "retry", .note, label: "失敗"), .text("retry", "失敗 1回", .note)]),
                .link(from: "retry", to: "waiting", .note, label: "やり直す"),
                .text("result", "悪いことは起きない\n→ 安全性は満たす", .response),
            ], startsNewPage: true),
            .init(caption: "失敗し続けると、同じ動きを繰り返します。", events: [
                .text("title", "「いつか終わる」（活性）を調べると、違反"),
                .together([.link(from: "waiting", to: "running", .failure, label: "始める"), .mark(["running"], .failure)]),
                .together([.link(from: "running", to: "retry", .failure, label: "失敗"), .text("retry", "失敗 1回", .failure)]),
                .together([.link(from: "retry", to: "waiting", .failure, label: "やり直す"), .mark(["waiting"], .failure)]),
                .link(from: "waiting", to: "running", .failure, label: "始める"),
                .together([.link(from: "running", to: "retry", .failure, label: "失敗"), .text("retry", "失敗 2回", .failure)]),
                .link(from: "retry", to: "waiting", .failure, label: "やり直す"),
                .text("retry", "失敗 3回…", .failure),
                .text("result", "安全性を満たしていても\nいつまでも終わらない", .failure),
            ], startsNewPage: true),
            .init(caption: "上限を決めると、必ずどちらかで終わります。", events: [
                .together([.text("title", "3回失敗したらやめる設計に直す"), .text("retry", "失敗 1回")]),
                .link(from: "waiting", to: "running", .request, label: "始める"),
                .together([.link(from: "running", to: "done", .response, label: "成功"), .mark(["done"], .response)]),
                .together([.link(from: "running", to: "retry", .waiting, label: "失敗"), .text("retry", "失敗 2回", .waiting)]),
                .link(from: "retry", to: "waiting", .waiting, label: "やり直す"),
                .together([.link(from: "running", to: "retry", .note, label: "失敗"), .text("retry", "失敗 3回", .note)]),
                .together([.link(from: "retry", to: "failed", .note, label: "やめる"), .text("failed", "失敗として終了", .note)]),
                .text("result", "必ず完了か失敗で終わる\n→ 活性も満たす", .response),
            ], startsNewPage: true),
        ]
    )

    private static let stateCount: BlockDiagram = {
        // 番号の比較を足した仕様を、TLC で調べたときの状態の数
        let results = [("処理2つ・取得3回", 81), ("処理3つ・取得4回", 625), ("処理4つ・取得5回", 5_393), ("処理5つ・取得6回", 52_271)]
        let widest = 0.4
        func bar(_ index: Int) -> BlockDiagram.Event {
            .together([.text("bar\(index)", " ", .request), .text("count\(index)", results[index].1.formatted(), .request)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "head", text: "調べる範囲（上限）", x: 0, width: 0.36, y: 0, style: .label),
                .init(id: "countHead", text: "ツールが調べる状態の数", x: 0.4, width: 0.6, y: 0, style: .label),
                .init(id: "fast", text: "", x: 0.43, width: 0.36, y: 26, style: .note),
                .init(id: "result", text: "", x: 0, width: 1, y: 216, style: .note, lines: 2),
            ] + results.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 26 + CGFloat(index) * 48
                let width = max(widest * Double(results[index].1) / Double(results.last!.1), 0.025)
                return [
                    .init(id: "name\(index)", text: results[index].0, x: 0, width: 0.36, y: y),
                    .init(id: "bar\(index)", text: "", x: 0.39, width: width, y: y),
                    .init(id: "count\(index)", text: "", x: 0.8, width: 0.2, y: y, style: .label),
                    .init(id: "growth\(index)", text: "", x: 0.8, width: 0.2, y: y - 24, style: .label),
                ]
            },
            steps: [
                .init(caption: "小さい範囲なら、すぐに調べ終わります。", events: [
                    bar(0), .text("fast", "一瞬で調べ終わる", .response),
                ]),
                .init(caption: "1つずつ増やすだけで、急に増えます。", events: [
                    bar(1), .text("growth1", "↓ 約8倍", .failure),
                    bar(2), .text("growth2", "↓ 約9倍", .failure),
                    bar(3), .text("growth3", "↓ 約10倍", .failure),
                ]),
                .init(caption: "そのため、小さい範囲から始めます。", events: [
                    .mark(["name0", "bar0", "count0"], .response),
                    .text("result", "上書きの誤りは、処理2つでも見つかった\n→ 小さい範囲でも役に立つ", .response),
                ]),
            ]
        )
    }()
}
