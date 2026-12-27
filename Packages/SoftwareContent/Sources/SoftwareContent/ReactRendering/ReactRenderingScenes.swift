import KnowledgeUI
import SwiftUI

/// Reactの描画の記事に差し込むアニメーション。呼ばれる順番・回数・時間は、React 19.3.1 を Chrome 159 で動かした結果に合わせている
enum ReactRenderingScenes {
    static let all: [KnowledgeScene] = [
        why.scene(id: "react-why"),
        steps.scene(id: "react-steps"),
        tree.scene(id: "react-tree"),
        snapshot.scene(id: "react-snapshot"),
        batch.scene(id: "react-batch"),
        key.scene(id: "react-key"),
        effectOrder.scene(id: "react-effect-order"),
        effectLoop.scene(id: "react-effect-loop"),
        profile.scene(id: "react-profile"),
        memo.scene(id: "react-memo"),
        deferred.scene(id: "react-deferred"),
    ]

    private static let why = BlockDiagram(
        blocks: [
            .init(id: "title", text: "カートに1個足したとき：1か所ずつ書き換える場合", x: 0, width: 1, y: 0, style: .label),
            .init(id: "screen", text: "画面\n個数が3か所に出る", x: 0.6, width: 0.4, y: 26, style: .label, lines: 2),
            .init(id: "heading", text: "見出し：0個", x: 0.64, width: 0.36, y: 72),
            .init(id: "total", text: "合計：0個", x: 0.64, width: 0.36, y: 106),
            .init(id: "button", text: "ボタン：0個注文", x: 0.64, width: 0.36, y: 140),
            // 1か所ずつ書き換える場合
            .init(id: "codeName", text: "クリックの処理\n自分で書くコード", x: 0, width: 0.4, y: 26, style: .label, lines: 2),
            .init(id: "code1", text: "見出しを1個に", x: 0, width: 0.4, y: 72),
            .init(id: "code2", text: "合計を1個に", x: 0, width: 0.4, y: 106),
            .init(id: "code3", text: " ", x: 0, width: 0.4, y: 140),
            // Reactの場合
            .init(id: "stateName", text: "", x: 0, width: 0.26, y: 60, style: .label, lines: 2),
            .init(id: "state", text: "", x: 0, width: 0.26, y: 106),
            .init(id: "stateNote", text: "", x: 0, width: 0.26, y: 138, style: .note, lines: 2),
            .init(id: "cartName", text: "", x: 0.31, width: 0.28, y: 60, style: .label, lines: 2),
            .init(id: "cart", text: "", x: 0.36, width: 0.18, y: 106),
            .init(id: "cartNote", text: "", x: 0.32, width: 0.26, y: 138, style: .note, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 190, style: .note),
        ],
        steps: [
            .init(caption: "個数が出る場所の数だけ、書き換えるコードが要ります。", events: [
                .together([.link(from: "code1", to: "heading", .request, label: "書き換える"), .text("heading", "見出し：1個", .request)]),
                .together([.link(from: "code2", to: "total", .request, label: "書き換える"), .text("total", "合計：1個", .request)]),
                .text("code3", "書き忘れ", .failure),
                .mark(["button"], .failure),
                .text("result", "ボタンだけ、古い「0個」のまま残る", .failure),
            ]),
            .init(caption: "Reactでは、元になる値を1か所だけ変えます。", events: [
                .text("title", "カートに1個足したとき：Reactを使う場合"),
                .text("codeName", ""), .text("code1", ""), .text("code2", ""), .text("code3", ""),
                .text("stateName", "state\n画面の元の値"), .text("state", "count = 0"),
                .text("cartName", "コンポーネント\n画面を返す関数"), .text("cart", "Cart()"),
                .text("state", "count = 1", .request),
                .text("stateNote", "変えるのは\nここだけ", .request),
                .together([.link(from: "state", to: "cart", .request), .mark(["cart"], .request)]),
                .text("cartNote", "Reactが\nもう一度呼ぶ", .request),
            ], startsNewPage: true),
            .init(caption: "関数の結果から、画面の全体がそろいます。", events: [
                .together([.link(from: "cart", to: "heading", .response), .text("heading", "見出し：1個", .response)]),
                .together([.link(from: "cart", to: "total", .response), .text("total", "合計：1個", .response)]),
                .together([.link(from: "cart", to: "button", .response), .text("button", "ボタン：1個注文", .response)]),
                .text("result", "どこを書き換えるかは、書かなくてよい", .response),
            ]),
        ]
    )

    private static let steps: BlockDiagram = {
        func column(_ name: String, x: Double, texts: [String]) -> [BlockDiagram.Block] {
            texts.indices.map { .init(id: "\(name)\($0)", text: texts[$0], x: x, width: 0.27, y: 154 + CGFloat($0) * 34) }
        }
        let before = ["h1 カート", "p 合計 0個", "button 足す"]
        return BlockDiagram(
            blocks: [
                .init(id: "click", text: "クリック", x: 0, width: 0.24, y: 7),
                .init(id: "set", text: "setCount(1)", x: 0.35, width: 0.3, y: 7),
                .init(id: "setNote", text: "", x: 0.67, width: 0.33, y: 0, style: .note, lines: 2),
                .init(id: "render", text: "", x: 0, width: 0.32, y: 55, style: .label, lines: 2),
                .init(id: "cart", text: "Cart()", x: 0.35, width: 0.3, y: 62),
                .init(id: "cartNote", text: "", x: 0.67, width: 0.33, y: 55, style: .note, lines: 2),
                .init(id: "prevName", text: "前回の結果\n画面のデータ", x: 0, width: 0.32, y: 112, style: .label, lines: 2),
                .init(id: "nextName", text: "", x: 0.34, width: 0.32, y: 112, style: .label, lines: 2),
                .init(id: "domName", text: "DOM\n画面の要素", x: 0.7, width: 0.3, y: 112, style: .label, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 258, style: .note, lines: 2),
            ] + column("prev", x: 0, texts: before) + column("next", x: 0.365, texts: ["", "", ""]) + column("dom", x: 0.73, texts: before),
            steps: [
                .init(caption: "setCountを呼んだだけでは、画面は変わりません。", events: [
                    .mark(["click"], .request),
                    .together([.link(from: "click", to: "set", .request), .mark(["set"], .request)]),
                    .text("setNote", "更新の予約だけ\n画面はまだ0個"),
                ]),
                .init(caption: "Reactが関数を呼び、新しい結果を受け取ります。", events: [
                    .text("cartNote", "クリックの処理が\n終わってから"),
                    .together([.link(from: "set", to: "cart", .request), .mark(["cart"], .request), .text("render", "レンダー\nReactが関数を呼ぶ", .request)]),
                    .together([
                        .link(from: "cart", to: "nextName", .request), .text("nextName", "今回の結果\n画面のデータ"),
                        .text("next0", before[0]), .text("next1", "p 合計 1個"), .text("next2", before[2]),
                    ]),
                ]),
                .init(caption: "前回と今回の結果を比べ、違いを探します。", events: [
                    .link(from: "prev0", to: "next0", .waiting, label: "同じ"),
                    .together([.link(from: "prev1", to: "next1", .note, label: "違う"), .mark(["prev1", "next1"], .note)]),
                    .link(from: "prev2", to: "next2", .waiting, label: "同じ"),
                ]),
                .init(caption: "違うところだけが、画面に届きます。", events: [
                    .together([.link(from: "next1", to: "dom1", .response, label: "反映"), .text("dom1", "p 合計 1個", .response)]),
                    .text("result", "コミット：違うところだけDOMを変える\nこの後、ブラウザが画面を描き直す", .response),
                ]),
            ]
        )
    }()

    private static let tree: BlockDiagram = {
        func call(_ parent: String, _ child: String) -> BlockDiagram.Event {
            .together([.link(from: parent, to: child, .request), .mark([child], .request)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "app", text: "App", x: 0.33, width: 0.18, y: 7),
                .init(id: "appNote", text: "", x: 0.02, width: 0.26, y: 7, style: .note),
                .init(id: "header", text: "Header", x: 0.02, width: 0.26, y: 60),
                .init(id: "headerNote", text: "", x: 0.02, width: 0.26, y: 90, style: .note),
                .init(id: "cart", text: "Cart：0個", x: 0.5, width: 0.3, y: 60),
                .init(id: "cartNote", text: "", x: 0.6, width: 0.4, y: 0, style: .note, lines: 2),
                .init(id: "list", text: "CartList", x: 0.3, width: 0.28, y: 116),
                .init(id: "total", text: "Total：0個", x: 0.68, width: 0.32, y: 116),
                .init(id: "totalNote", text: "", x: 0.68, width: 0.32, y: 146, style: .note, lines: 2),
                .init(id: "row1", text: "Item りんご", x: 0.02, width: 0.3, y: 172),
                .init(id: "row2", text: "Item みかん", x: 0.35, width: 0.3, y: 172),
                .init(id: "rowsNote", text: "", x: 0.02, width: 0.63, y: 202, style: .note, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 254, style: .note),
            ],
            lines: [
                ("app", "header"), ("app", "cart"), ("cart", "list"), ("cart", "total"), ("list", "row1"), ("list", "row2"),
            ],
            steps: [
                .init(caption: "いちばん上のAppから、順に呼ばれます。", events: [
                    .mark(["app"], .request),
                    call("app", "header"), call("app", "cart"), call("cart", "list"),
                    call("list", "row1"), call("list", "row2"), call("cart", "total"),
                    .text("result", "最初の表示：親から子へ、全部を呼ぶ", .request),
                ]),
                .init(caption: "次からは、変わったところから下だけです。", events: [
                    .together([.text("cart", "Cart：1個", .request), .text("cartNote", "Cartのstateを\n0個から1個に変えた", .request)]),
                    call("cart", "list"), call("list", "row1"), call("list", "row2"), call("cart", "total"),
                    .together([.text("appNote", "呼ばれない", .waiting), .text("headerNote", "呼ばれない", .waiting)]),
                    .text("result", "Cartと、その下だけを呼ぶ", .request),
                ], startsNewPage: true),
                .init(caption: "渡す値が同じでも、子は呼ばれます。", events: [
                    .together([.link(from: "list", to: "row1", .note), .link(from: "list", to: "row2", .note), .mark(["row1", "row2"], .note)]),
                    .text("rowsNote", "渡した商品名は、前回と同じ\nそれでも、親と一緒に呼ばれる"),
                ]),
                .init(caption: "呼ばれても、画面が変わるとは限りません。", events: [
                    .text("rowsNote", "返した結果が、前回と同じ\nDOM（画面）は変わらない", .waiting),
                    .together([.text("total", "Total：1個", .response), .text("totalNote", "結果が違う\nDOMが変わる", .response)]),
                    .text("result", "5つ呼ばれて、画面が変わるのはTotalだけ", .response),
                ]),
            ]
        )
    }()

    private static let snapshot = CodeStateDiagram(
        lanes: [
            .init(name: "count", tone: .request),
            .init(name: "予約した更新", tone: .note),
            .init(name: "コンソール", tone: .waiting),
            .init(name: "画面", tone: .response),
        ],
        steps: [
            .init(caption: "countの値は、呼び出しごとに決まります。", title: "1回目の呼び出し（最初の表示）", code: [
                "function Counter() {",
                "  const [count, setCount] = useState(0);",
                "  function add() {",
                "    setCount(count + 1);",
                "    console.log(count);",
                "  }",
                "  return <button onClick={add}>{count}…",
            ], frames: [
                .init(line: 1, values: [["0"], [], [], []], laneNotes: [0: .init("この呼び出しの間は変わらない", .request)]),
                .init(line: 6, values: [["0"], [], [], ["0"]], laneNotes: [0: .init("この呼び出しの間は変わらない", .request)]),
            ]),
            .init(caption: "setCountの直後に読むと、古い値が見えます。", title: "ボタンを押す → addが動く", frames: [
                .init(line: 3, values: [["0"], ["1にする"], [], ["0"]], lineNote: .init("予約するだけ"), laneNotes: [1: .init("次の呼び出しで使う")]),
                .init(
                    line: 4, values: [["0"], ["1にする"], ["0"], ["0"]], lineNote: .init("1回目のcountを読む", .request),
                    laneNotes: [0: .init("まだ0のまま", .request), 1: .init("次の呼び出しで使う"), 2: .init("1ではなく、0が出る", .failure)]
                ),
            ]),
            .init(caption: "次の呼び出しで、新しい値に変わります。", title: "2回目の呼び出し（addが終わった後）", frames: [
                .init(line: 1, values: [["1"], [], ["0"], ["0"]], source: 1, laneNotes: [0: .init("予約した1に変わる", .response)]),
                .init(line: 6, values: [["1"], [], ["0"], ["1"]], laneNotes: [0: .init("予約した1に変わる", .response), 3: .init("画面も、ここで1になる", .response)]),
            ]),
        ]
    )

    private static let batch: CodeStateDiagram = {
        let replace = "1にする", add = "1を足す"
        func reserving(_ value: String, note: String) -> [CodeStateDiagram.Frame] {
            [.init(values: [["0"], [], []], laneNotes: [0: .init("今の値", .request)])] + (0 ..< 3).map { line in
                .init(
                    line: line, values: [["0"], Array(repeating: value, count: line + 1), []], lineNote: .init(note),
                    laneNotes: [0: line == 0 ? .init("今の値", .request) : .init("どの行でも0", .request)]
                )
            }
        }
        func applying(_ value: String, results: [String], final: CodeStateDiagram.Note) -> [CodeStateDiagram.Frame] {
            results.indices.map { index in
                .init(
                    values: [["0"], Array(repeating: value, count: 3), Array(results[...index])], source: 1,
                    result: index == results.count - 1 ? final : nil
                )
            }
        }
        return CodeStateDiagram(
            lanes: [
                .init(name: "count", tone: .request),
                .init(name: "予約した更新", tone: .note, valueWidth: 58),
                .init(name: "順に反映", tone: .response, valueWidth: 58),
            ],
            steps: [
                .init(caption: "同じ予約が、3つ並びます。", title: "今のcountに1を足して、3回更新する", code: [
                    "setCount(count + 1);",
                    "setCount(count + 1);",
                    "setCount(count + 1);",
                ], frames: reserving(replace, note: "0 + 1 → 1にする予約")),
                .init(
                    caption: "まとめて反映しても、1にしかなりません。", title: "処理の後、コンポーネントを1回呼び、まとめて反映",
                    frames: applying(replace, results: ["0 → 1", "1 → 1", "1 → 1"], final: .init("3回足したのに、次のcountは1", .failure))
                ),
                .init(caption: "関数を渡すと、予約の中身が変わります。", title: "前の値を受け取る関数を渡して、3回更新する", code: [
                    "setCount(c => c + 1);",
                    "setCount(c => c + 1);",
                    "setCount(c => c + 1);",
                ], frames: reserving(add, note: "前の値に1を足す予約")),
                .init(
                    caption: "前の結果に、順に足していきます。", title: "処理の後、コンポーネントを1回呼び、まとめて反映",
                    frames: applying(add, results: ["0 → 1", "1 → 2", "2 → 3"], final: .init("3回とも足されて、次のcountは3", .response))
                ),
            ]
        )
    }()

    private static let key: BlockDiagram = {
        func table(_ name: String, x: Double, keys: [String], items: [String]) -> [BlockDiagram.Block] {
            [
                .init(id: "\(name)KeyName", text: "key", x: x, width: 0.09, y: 80, style: .label),
                .init(id: "\(name)ItemName", text: "商品", x: x + 0.1, width: 0.17, y: 80, style: .label),
                .init(id: "\(name)InputName", text: "入力欄", x: x + 0.27, width: 0.16, y: 80, style: .label),
            ] + (0 ..< 3).flatMap { row -> [BlockDiagram.Block] in
                let y = 106 + CGFloat(row) * 34
                return [
                    .init(id: "\(name)Key\(row)", text: keys[row], x: x, width: 0.09, y: y),
                    .init(id: "\(name)Item\(row)", text: items[row], x: x + 0.1, width: 0.17, y: y),
                    .init(id: "\(name)Input\(row)", text: " ", x: x + 0.28, width: 0.14, y: y),
                ]
            }
        }
        func texts(_ name: String, _ column: String, _ values: [String]) -> [BlockDiagram.Event] {
            values.indices.map { .text("\(name)\(column)\($0)", values[$0]) }
        }
        let apple = "りんご", orange = "みかん", banana = "バナナ"
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "行を見分けるkeyに、配列の番号を使う場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "code", text: "items.map((x, i) => <Row key={i} … />)", x: 0, width: 1, y: 26),
                .init(id: "prevName", text: "前回の一覧", x: 0, width: 0.42, y: 60, style: .label),
                .init(id: "nextName", text: "今回の一覧", x: 0.58, width: 0.42, y: 60, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 212, style: .note, lines: 2),
            ] + table("prev", x: 0, keys: ["0", "1", "2"], items: [apple, orange, banana])
                + table("next", x: 0.58, keys: [" ", " ", " "], items: [" ", " ", " "]),
            steps: [
                .init(caption: "一覧の1行目に、個数を入力します。", events: [
                    .text("prevInput0", "2個", .request),
                    .text("result", "りんごの入力欄に「2個」と書いた", .request),
                ]),
                .init(caption: "並びを逆にすると、入力が別の商品に付きます。", events: [
                    .together([.text("nextName", "今回：逆に並べた")] + texts("next", "Item", [banana, orange, apple])),
                    .together(texts("next", "Key", ["0", "1", "2"]) + [.text("result", "番号なので、keyは上から0、1、2のまま", .note)]),
                    .together([.link(from: "prevInput0", to: "nextKey0", .failure, label: "同じkey"), .mark(["prevKey0", "nextKey0"], .failure)]),
                    .text("nextInput0", "2個", .failure),
                    .text("result", "keyが同じなので、Reactは同じ行とみなす\nりんごの「2個」が、バナナに付いた（stateも同じ）", .failure),
                ]),
                .init(caption: "商品ごとに決まった値を、keyにします。", events: [
                    .text("title", "行を見分けるkeyに、商品のIDを使う場合"), .text("code", "items.map(x => <Row key={x.id} … />)"),
                    .text("prevKey0", " "), .text("prevKey1", " "), .text("prevKey2", " "), .text("prevInput0", "2個"),
                    .together(texts("prev", "Key", ["a", "b", "c"]) + [.mark(["prevKey0", "prevKey1", "prevKey2"], .request)]),
                    .text("result", "りんごのkeyは、いつもa", .request),
                ], startsNewPage: true),
                .init(caption: "並びを変えても、入力は同じ商品に付きます。", events: [
                    .together([.text("nextName", "今回：逆に並べた")] + texts("next", "Item", [banana, orange, apple])),
                    .together(texts("next", "Key", ["c", "b", "a"]) + [.text("result", "keyも、商品と一緒に動く", .request)]),
                    .together([.link(from: "prevInput0", to: "nextKey2", .response, label: "同じkey"), .mark(["prevKey0", "nextKey2"], .response)]),
                    .text("nextInput2", "2個", .response),
                    .text("result", "行がそのまま動き、\n「2個」は、りんごに付いたまま", .response),
                ]),
            ]
        )
    }()

    private static let effectOrder = SequenceDiagram(
        participants: ["DOM\n画面の要素", "React\n画面を作る側", "チャット\nサーバー"],
        steps: [
            .init(caption: "DOMを変えた後で、外部とつなぎます。", events: [
                .marker("部屋Aを開く"),
                .message(from: 1, to: 0, "部屋Aを表示", detail: "先にDOMを変える", tone: .response),
                .message(from: 1, to: 2, "Aに接続", detail: "useEffectの関数\nDOMの後で動く", tone: .request),
            ]),
            .init(caption: "つなぎ直す前に、前の接続を片付けます。", events: [
                .marker("部屋をBに変える"),
                .message(from: 1, to: 0, "部屋Bを表示", tone: .response),
                .note(at: 1, "依存：前回と比べる、2つ目の引数の値\n部屋がAからBに変わった → 動く"),
                .message(from: 1, to: 2, "Aから切断", detail: "前の回の後始末", tone: .note),
                .message(from: 1, to: 2, "Bに接続", detail: "useEffectの関数", tone: .request),
            ]),
            .init(caption: "部屋が変わらなければ、つなぎ直しません。", events: [
                .marker("部屋はBのまま、ほかのstateが変わる"),
                .note(at: 1, "依存の部屋が、前回と同じ\n→ useEffectの関数は動かない", tone: .waiting),
            ], startsNewPage: true),
            .init(caption: "画面から消えるときにも、片付けます。", events: [
                .marker("チャットを閉じる"),
                .message(from: 1, to: 0, "チャットを消す", tone: .response),
                .message(from: 1, to: 2, "Bから切断", detail: "後始末", tone: .note),
                .note(at: 2, "後始末を書き忘れると\n閉じた後も接続が残る", tone: .failure),
            ]),
        ]
    )

    private static let effectLoop = BlockDiagram(
        blocks: [
            .init(id: "title", text: "options（並び順の指定）を、呼び出しの中で作る場合", x: 0, width: 1, y: 0, style: .label),
            .init(id: "callName", text: "コンポーネント", x: 0, width: 0.42, y: 26, style: .label),
            .init(id: "dependencyName", text: "依存：前回と比べる値", x: 0.54, width: 0.46, y: 26, style: .label),
            .init(id: "call", text: "呼び出し 1回目\noptionsを作る", x: 0, width: 0.42, y: 52, lines: 2),
            .init(id: "dependency", text: "依存 [options]\n ", x: 0.58, width: 0.42, y: 52, lines: 2),
            .init(id: "effect", text: "useEffectの関数\n一覧を取る通信", x: 0.58, width: 0.42, y: 142, lines: 2),
            .init(id: "set", text: "setItems(応答)\nstateが変わる", x: 0, width: 0.42, y: 142, lines: 2),
            .init(id: "count", text: "サーバーに届いた通信：0回", x: 0.06, width: 0.88, y: 200),
            .init(id: "result", text: "", x: 0, width: 1, y: 236, style: .note),
        ],
        steps: [
            .init(caption: "最初の表示の後に、一覧を取得します。", events: [
                .mark(["call"], .request),
                .together([.link(from: "call", to: "dependency", .request), .text("dependency", "依存 [options]\n1つ目のoptions", .request)]),
                .together([.link(from: "dependency", to: "effect", .request, label: "最初なので動く"), .mark(["effect"], .request)]),
                .text("count", "サーバーに届いた通信：1回", .request),
            ]),
            .init(caption: "応答が届くと、もう一度通信してしまいます。", events: [
                .together([.link(from: "effect", to: "set", .request, label: "応答"), .mark(["set"], .request)]),
                .together([.link(from: "set", to: "call", .request, label: "もう一度呼ぶ"), .text("call", "呼び出し 2回目\noptionsを作る", .request)]),
                .together([.link(from: "call", to: "dependency", .request), .text("dependency", "依存 [options]\n2つ目のoptions", .note)]),
                .text("result", "中身が同じでも、作り直すと別のもの"),
                .together([.link(from: "dependency", to: "effect", .failure, label: "1つ目と違うので動く"), .mark(["effect"], .failure)]),
                .text("count", "サーバーに届いた通信：2回", .failure),
            ]),
            .init(caption: "同じことが、止まらずに続きます。", events: [
                .together([.link(from: "effect", to: "set", .failure, label: "応答"), .mark(["set"], .failure)]),
                .together([.link(from: "set", to: "call", .failure, label: "もう一度呼ぶ"), .text("call", "呼び出し 3回目\noptionsを作る", .failure)]),
                .together([.link(from: "call", to: "dependency", .failure), .text("dependency", "依存 [options]\n3つ目のoptions", .failure)]),
                .link(from: "dependency", to: "effect", .failure, label: "2つ目と違うので動く"),
                .text("count", "サーバーに届いた通信：1秒間に約500回（例）", .failure),
                .text("result", "毎回作り直すので、終わらない", .failure),
            ]),
            .init(caption: "もう一度呼ばれても、通信は増えません。", events: [
                .text("title", "optionsを、useEffectの関数の中で作る場合"),
                .text("call", "呼び出し 1回目\noptionsは作らない"), .text("dependency", "依存 [ ]\n比べる値がない"),
                .text("effect", "optionsを作り\n一覧を取る通信"),
                .together([.link(from: "call", to: "dependency", .request), .mark(["call", "dependency"], .request)]),
                .together([.link(from: "dependency", to: "effect", .request, label: "最初なので動く"), .mark(["effect"], .request)]),
                .text("count", "サーバーに届いた通信：1回", .request),
                .together([.link(from: "effect", to: "set", .request, label: "応答"), .mark(["set"], .request)]),
                .together([.link(from: "set", to: "call", .request, label: "もう一度呼ぶ"), .text("call", "呼び出し 2回目\noptionsは作らない", .request)]),
                .together([.link(from: "call", to: "dependency", .request), .mark(["dependency"], .waiting)]),
                .link(from: "dependency", to: "effect", .waiting, label: "2回目は動かない", isBlocked: true),
                .text("result", "通信は、最初の1回だけで終わる", .response),
            ], startsNewPage: true),
        ]
    )

    private static let profile: RenderProfileDiagram = {
        func bars(app: String, tone: DiagramTone, list: String) -> [RenderProfileDiagram.Bar] {
            [
                .init(name: "App", role: "入力欄と表を持つ親", time: app, level: 0, x: 0, width: 1, tone: tone),
                .init(name: "List", role: "5,000行の表", time: list, level: 1, x: 0.02, width: 0.98),
            ] + (0 ..< 5).map { .init(name: $0 < 4 ? "行" : "…", level: 2, x: 0.02 + Double($0) * 0.196, width: 0.196) }
        }
        return RenderProfileDiagram(
            records: [
                .init(title: "Profilerで測った時間：1文字打ったとき", bars: bars(app: "35ミリ秒", tone: .note, list: "35ミリ秒")),
                .init(title: "Profilerで測った時間：Listを省けるようにした後", bars: bars(app: "0.1ミリ秒", tone: .request, list: "呼ばれない"), skipped: Set(1 ... 6)),
            ],
            latencyTitle: "文字を打ってから、画面に出るまで（描く時間も含む）",
            latencies: [(name: "直す前", value: 100), (name: "直した後", value: 35)],
            steps: [
                .init(caption: "1文字打つたびに、表まで呼ばれています。", record: 0, note: ["帯の幅は、呼び出しにかかった時間", "上の段が親で、下の段の時間を含む", "（処理速度を4分の1に落としたChromeの例）"]),
                .init(caption: "いちばん長いListを選び、理由を見ます。", record: 0, selection: 1, note: [
                    "Why did this render?（呼ばれた理由）", "The parent component rendered.", "＝親が呼ばれたから。表の内容は前回と同じ",
                ]),
                .init(caption: "Listを省くと、文字が早く出ます。", record: 1, note: ["灰色は、呼ばれなかったもの", "帯の幅は、前に呼ばれたときの時間のまま", "Appの呼び出しだけで済む"], startsNewPage: true),
            ],
            maxLatency: 150
        )
    }()

    private static let memo: BlockDiagram = {
        let rows = ["row1", "row2", "row3", "row4"]
        let calling: [BlockDiagram.Event] = [
            .together([.link(from: "type", to: "app", .request), .mark(["type", "app"], .request)]),
        ]
        let rowLinks: [BlockDiagram.Event] = rows.map { .link(from: "list", to: $0, .request) }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "memoを使わない場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "type", text: "1文字打つ", x: 0, width: 0.28, y: 26),
                .init(id: "app", text: "入力欄を持つ親Appが呼ばれる", x: 0.38, width: 0.62, y: 26),
                .init(id: "prevName", text: "前回のprops\n親から渡された値", x: 0, width: 0.4, y: 62, style: .label, lines: 2),
                .init(id: "nextName", text: "今回のprops\n親から渡された値", x: 0.6, width: 0.4, y: 62, style: .label, lines: 2),
                .init(id: "prevItems", text: "items：配列A", x: 0, width: 0.41, y: 106),
                .init(id: "nextItems", text: "items：配列A", x: 0.59, width: 0.41, y: 106),
                .init(id: "prevFunction", text: "", x: 0, width: 0.41, y: 138),
                .init(id: "nextFunction", text: "", x: 0.59, width: 0.41, y: 138),
                .init(id: "list", text: "List", x: 0.15, width: 0.7, y: 180),
                .init(id: "row1", text: "1行目", x: 0, width: 0.22, y: 232),
                .init(id: "row2", text: "2行目", x: 0.25, width: 0.22, y: 232),
                .init(id: "row3", text: "…", x: 0.5, width: 0.1, y: 232),
                .init(id: "row4", text: "5,000行目", x: 0.65, width: 0.35, y: 232),
                .init(id: "result", text: "", x: 0, width: 1, y: 268, style: .note),
            ],
            lines: rows.map { ("list", $0) },
            steps: [
                .init(caption: "1文字打つたびに、表の全体が呼ばれます。", events: calling + [
                    .text("list", "List：親と一緒に呼ばれる", .request),
                    .together(rowLinks + [.mark(rows, .request)]),
                    .text("result", "propsが前回と同じでも、全部呼ばれる", .failure),
                ]),
                .init(caption: "memoは、呼ぶ前にpropsを比べます。", events: [
                    .text("title", "Listをmemoで包む場合"), .text("list", "memo(List)"),
                ] + calling + [
                    .together([.link(from: "prevItems", to: "nextItems", .response, label: "同じ"), .mark(["prevItems", "nextItems"], .response)]),
                    .text("list", "memo(List)：呼ばずに省く", .waiting),
                    .together([.mark(rows, .waiting), .text("result", "propsがすべて同じなら、下の行も省ける", .response)]),
                ], startsNewPage: true),
                .init(caption: "関数を渡すと、省けなくなることがあります。", events: [
                    .text("title", "Appの中で作った関数も渡す場合"), .text("app", "親のAppが、関数を作り直す"), .text("list", "memo(List)"),
                    .text("prevFunction", "onSelect：関数1"), .text("nextFunction", " "),
                ] + calling + [
                    .text("nextFunction", "onSelect：関数2", .note),
                    .link(from: "prevItems", to: "nextItems", .response, label: "同じ"),
                    .together([.link(from: "prevFunction", to: "nextFunction", .failure, label: "違う"), .mark(["prevFunction", "nextFunction"], .failure)]),
                    .text("list", "memo(List)：呼ぶ", .request),
                    .together(rowLinks + [.mark(rows, .request)]),
                    .text("result", "1つでも違えば、全部呼ばれる", .failure),
                ], startsNewPage: true),
                .init(caption: "useCallbackは、前回と同じ関数を返します。", events: [
                    .text("title", "関数を、useCallbackで包む場合"), .text("app", "親のAppが、前回の関数を渡す"), .text("list", "memo(List)"),
                    .text("prevFunction", "onSelect：関数1"), .text("nextFunction", " "),
                ] + calling + [
                    .text("nextFunction", "onSelect：関数1", .response),
                    .link(from: "prevItems", to: "nextItems", .response, label: "同じ"),
                    .together([.link(from: "prevFunction", to: "nextFunction", .response, label: "同じ"), .mark(["prevFunction"], .response)]),
                    .text("list", "memo(List)：呼ばずに省く", .waiting),
                    .together([.mark(rows, .waiting), .text("result", "関数も同じになり、また省ける", .response)]),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let deferred: TimelineDiagram = {
        let busy = DiagramTone.note.color, shown = DiagramTone.response.color, waiting = DiagramTone.waiting.color
        let typing = TimelineDiagram.Lane(name: "打つ", segments: [
            .init(start: 0, end: 20, label: "t", color: DiagramTone.request.color),
            .init(start: 100, end: 120, label: "o", color: DiagramTone.request.color),
        ])
        return TimelineDiagram(
            groups: [
                .init(title: "入力欄と一覧を一緒に描く", lanes: [
                    typing,
                    .init(name: "一覧", segments: [
                        .init(start: 5, end: 205, label: "「t」の一覧を描く", color: busy),
                        .init(start: 206, end: 405, label: "「to」の一覧を描く", color: busy),
                    ]),
                    .init(name: "入力欄", segments: [
                        .init(start: 0, end: 205, label: "「t」が出ない", color: waiting, style: .waiting),
                        .init(start: 206, end: 408, label: "「to」も出ない", color: waiting, style: .waiting),
                        .init(start: 408, end: 440, label: "to", color: shown),
                    ]),
                ], result: "文字は約400ミリ秒で出る"),
                .init(title: "useDeferredValueで一覧を後回し", lanes: [
                    .init(name: typing.name, segments: typing.segments + [
                        .init(start: 120, end: 270, label: "前の一覧は捨てる", color: DiagramTone.failure.color, style: .text),
                    ]),
                    .init(name: "一覧", segments: [
                        .init(start: 20, end: 100, label: "描き始める", color: busy),
                        .init(start: 100, end: 111, color: DiagramTone.failure.color, style: .lost),
                        .init(start: 112, end: 308, label: "「to」の一覧を描く", color: busy),
                    ]),
                    .init(name: "入力欄", segments: [
                        .init(start: 20, end: 52, label: "t", color: shown),
                        .init(start: 111, end: 143, label: "to", color: shown),
                        .init(start: 143, end: 440, label: "一覧を待たずに、文字が出る", color: shown, style: .text),
                    ]),
                ], result: "約20ミリ秒で出る"),
            ],
            steps: [
                .init(caption: "200行の一覧を描く間、入力欄が止まります。", group: 0, until: 205),
                .init(caption: "次に打った文字も、待たされます。", group: 0, until: 440),
                .init(caption: "入力欄を先に描き、一覧は後で描き始めます。", group: 1, until: 100),
                .init(caption: "次の文字が来たら、最新の文字で描き直します。", group: 1, until: 440),
            ],
            end: 445,
            axisLabel: "1文字目からの時間（1行1ミリ秒、200行の例）"
        )
    }()
}
