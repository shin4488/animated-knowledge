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
            .init(id: "title-a", text: "画面を、1か所ずつ書き換える", x: 0, width: 1, y: 0, style: .label),
            .init(id: "click", text: "1個足す", x: 0, width: 0.25, y: 64),
            .init(id: "a1", text: "見出し：0個", x: 0.6, width: 0.4, y: 30),
            .init(id: "a2", text: "合計：0個", x: 0.6, width: 0.4, y: 64),
            .init(id: "a3", text: "ボタン：0個注文", x: 0.6, width: 0.4, y: 98),
            .init(id: "title-b", text: "stateから、画面を作る", x: 0, width: 1, y: 144, style: .label),
            .init(id: "state", text: "count = 0", x: 0, width: 0.25, y: 208),
            .init(id: "cart", text: "Cart()", x: 0.32, width: 0.2, y: 208),
            .init(id: "b1", text: "見出し：0個", x: 0.6, width: 0.4, y: 174),
            .init(id: "b2", text: "合計：0個", x: 0.6, width: 0.4, y: 208),
            .init(id: "b3", text: "ボタン：0個注文", x: 0.6, width: 0.4, y: 242),
        ],
        steps: [
            .init(caption: "カートの個数は、画面の3か所に出ます。1か所ずつ書き換えるコードでは、書き忘れたところだけ、古い値が残ります。", events: [
                .mark(["click"], .request),
                .link(from: "click", to: "a1", .request), .text("a1", "見出し：1個"),
                .link(from: "click", to: "a2", .request), .text("a2", "合計：1個"),
                .mark(["a3"], .failure),
            ]),
            .init(caption: "Reactでは、個数をstateに1つだけ持ちます。コンポーネントは、stateから画面の全体を返す関数です。", events: [
                .mark(["state"], .request),
                .link(from: "state", to: "cart", .request),
                .mark(["cart"], .request),
            ]),
            .init(caption: "個数を変えると、Reactが関数をもう一度呼び、3か所をそろえます。どこを書き換えるかを、書く必要はありません。", events: [
                .text("state", "count = 1"),
                .link(from: "cart", to: "b1", .response), .text("b1", "見出し：1個"),
                .link(from: "cart", to: "b2", .response), .text("b2", "合計：1個"),
                .link(from: "cart", to: "b3", .response), .text("b3", "ボタン：1個注文"),
                .mark(["b1", "b2", "b3"], .response),
            ]),
        ]
    )

    private static let steps: BlockDiagram = {
        func column(_ name: String, x: Double, texts: [String]) -> [BlockDiagram.Block] {
            texts.indices.map { .init(id: "\(name)\($0)", text: texts[$0], x: x, width: 0.28, y: 74 + CGFloat($0) * 34) }
        }
        let before = ["h1 カート", "p 合計 0個", "button 足す"]
        return BlockDiagram(
            blocks: [
                .init(id: "click", text: "クリック", x: 0, width: 0.24, y: 0),
                .init(id: "set", text: "setCount(1)", x: 0.33, width: 0.32, y: 0),
                .init(id: "call", text: "Cart()", x: 0.74, width: 0.26, y: 0),
                .init(id: "title-prev", text: "前回の結果", x: 0, width: 0.28, y: 46, style: .label),
                .init(id: "title-next", text: "", x: 0.36, width: 0.28, y: 46, style: .label),
                .init(id: "title-dom", text: "DOM（画面）", x: 0.72, width: 0.28, y: 46, style: .label),
            ] + column("prev", x: 0, texts: before) + column("next", x: 0.36, texts: ["", "", ""]) + column("dom", x: 0.72, texts: before),
            steps: [
                .init(caption: "クリックの処理で、setCount(1) を呼びました。更新を予約するだけで、画面はまだ変わりません。", events: [
                    .mark(["click"], .request),
                    .link(from: "click", to: "set", .request),
                    .mark(["set"], .note),
                ]),
                .init(caption: "クリックの処理が終わると、ReactがCartを呼びます。返ってくるのは、画面に何を出すかを書いたデータです。", events: [
                    .link(from: "set", to: "call", .request),
                    .mark(["call"], .request),
                    .text("title-next", "今回の結果"),
                    .text("next0", "h1 カート"), .text("next1", "p 合計 1個"), .text("next2", "button 足す"),
                ], secondsPerEvent: 0.5),
                .init(caption: "前回の結果と比べ、違うところを探します。ここでは、合計の文字だけが違います。", events: [
                    .link(from: "prev0", to: "next0", .waiting),
                    .link(from: "prev1", to: "next1", .note),
                    .mark(["prev1", "next1"], .note),
                    .link(from: "prev2", to: "next2", .waiting),
                ]),
                .init(caption: "違うところだけを、DOMに反映します。その後で、ブラウザが画面を描き直します。", events: [
                    .link(from: "next1", to: "dom1", .response),
                    .text("dom1", "p 合計 1個"),
                    .mark(["dom1"], .response),
                ]),
            ]
        )
    }()

    private static let tree: BlockDiagram = {
        let called = ["cart", "list", "row1", "row2", "total"]
        return BlockDiagram(
            blocks: [
                .init(id: "app", text: "App", x: 0.3, width: 0.2, y: 0),
                .init(id: "header", text: "Header", x: 0.04, width: 0.26, y: 50),
                .init(id: "cart", text: "Cart：0個", x: 0.5, width: 0.3, y: 50),
                .init(id: "list", text: "CartList", x: 0.28, width: 0.28, y: 100),
                .init(id: "total", text: "Total：0個", x: 0.68, width: 0.32, y: 100),
                .init(id: "row1", text: "Item りんご", x: 0.08, width: 0.32, y: 150),
                .init(id: "row2", text: "Item みかん", x: 0.44, width: 0.32, y: 150),
                .init(id: "legend-called", text: "青：呼ばれた", x: 0, width: 0.32, y: 190, style: .label),
                .init(id: "legend-dom", text: "緑：DOMも変わった", x: 0.36, width: 0.44, y: 190, style: .label),
            ],
            lines: [
                ("app", "header"), ("app", "cart"), ("cart", "list"), ("cart", "total"), ("list", "row1"), ("list", "row2"),
            ],
            steps: [
                .init(caption: "最初の表示では、いちばん上のAppから順に、すべてのコンポーネントが呼ばれます。", events: [
                    .mark(["legend-called"], .request),
                    .mark(["app"], .request), .mark(["header"], .request), .mark(["cart"], .request),
                    .mark(["list"], .request), .mark(["row1"], .request), .mark(["row2"], .request), .mark(["total"], .request),
                ], secondsPerEvent: 0.35),
                .init(caption: "Cartのstateを、0個から1個に変えました。呼ばれるのは、Cartと、その下だけです。Appと、隣のHeaderは呼ばれません。", events: [
                    .text("cart", "Cart：1個"),
                    .mark(["legend-called"], .request),
                    .mark(["cart"], .request),
                    .mark(["list"], .request), .mark(["row1"], .request), .mark(["row2"], .request), .mark(["total"], .request),
                ], startsNewPage: true, secondsPerEvent: 0.5),
                .init(caption: "Itemに渡した商品名は、前回と同じです。それでも、親が呼ばれると、子も呼ばれます。", events: [
                    .link(from: "list", to: "row1", .request),
                    .link(from: "list", to: "row2", .request),
                ]),
                .init(caption: "DOMが変わったのは、結果が違ったTotalだけです。残りの\(called.count - 1)つは、呼ばれても、画面を変えていません。", events: [
                    .text("total", "Total：1個"),
                    .mark(["total", "legend-dom"], .response),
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
            .init(caption: "Counterが呼ばれ、countは0になりました。この値は、この呼び出しの間、ずっと変わりません。", code: [
                "function Counter() {",
                "  const [count, setCount] = useState(0);",
                "  function add() {",
                "    setCount(count + 1);",
                "    console.log(count);",
                "  }",
                "  return <button onClick={add}>{count}…",
            ], frames: [
                .init(line: 1, values: [["0"], [], [], []]),
                .init(line: 6, values: [["0"], [], [], ["0"]]),
            ]),
            .init(caption: "ボタンを押しました。setCountは、「次の呼び出しでは1にする」と予約するだけです。次の行で読むcountは、0のままです。", frames: [
                .init(line: 3, values: [["0"], ["1にする"], [], ["0"]]),
                .init(line: 4, values: [["0"], ["1にする"], ["0"], ["0"]]),
            ]),
            .init(caption: "addが終わると、ReactがCounterをもう一度呼びます。新しいcountは1で、画面も1に変わります。", frames: [
                .init(line: 1, values: [["1"], [], ["0"], ["0"]]),
                .init(line: 6, values: [["1"], [], ["0"], ["1"]]),
            ]),
        ]
    )

    private static let batch: CodeStateDiagram = {
        let replace: CodeStateDiagram.Value = "1にする", add: CodeStateDiagram.Value = "1を足す"
        return CodeStateDiagram(
            lanes: [
                .init(name: "count", tone: .request),
                .init(name: "予約した更新", tone: .note),
                .init(name: "次のcount", tone: .response),
            ],
            steps: [
                .init(caption: "3回続けて足しました。countは、どの行でも0です。「1にする」という予約が、3つ並びます。", code: [
                    "setCount(count + 1);",
                    "setCount(count + 1);",
                    "setCount(count + 1);",
                ], frames: [
                    .init(line: 0, values: [["0"], [replace], []]),
                    .init(line: 1, values: [["0"], [replace, replace], []]),
                    .init(line: 2, values: [["0"], [replace, replace, replace], []]),
                ]),
                .init(caption: "Reactは、処理が終わってから、予約をまとめて反映します。コンポーネントが呼ばれるのは1回で、countは1になります。", frames: [
                    .init(values: [["0"], [replace, replace], [.init("1", .failure)]]),
                    .init(values: [["0"], [replace], [.init("1", .failure)]]),
                    .init(values: [["0"], [], [.init("1", .failure)]]),
                ]),
                .init(caption: "関数を渡すと、「前の値に1を足す」という予約になります。", code: [
                    "setCount(c => c + 1);",
                    "setCount(c => c + 1);",
                    "setCount(c => c + 1);",
                ], frames: [
                    .init(line: 0, values: [["0"], [add], []]),
                    .init(line: 1, values: [["0"], [add, add], []]),
                    .init(line: 2, values: [["0"], [add, add, add], []]),
                ]),
                .init(caption: "予約は、並んだ順に、前の結果に対して行われます。0、1、2と進み、3になります。", frames: [
                    .init(values: [["0"], [add, add], ["1"]]),
                    .init(values: [["0"], [add], ["2"]]),
                    .init(values: [["0"], [], ["3"]]),
                ]),
            ]
        )
    }()

    private static let key: KeyedListDiagram = {
        let byIndex = "items.map((x, i) => <Row key={i} … />)", byID = "items.map(x => <Row key={x.id} … />)"
        return KeyedListDiagram(steps: [
            .init(caption: "配列の番号を、keyにした一覧です。りんごの入力欄に、「2個」と書きました。", code: byIndex, rows: [
                .init(key: "0", name: "りんご", input: "2個"), .init(key: "1", name: "みかん"), .init(key: "2", name: "バナナ"),
            ]),
            .init(caption: "並びを逆にしても、keyは上から0、1、2のままです。Reactは、同じ行の名前が変わったと判断します。「2個」は、バナナの行に残ります。", code: byIndex, rows: [
                .init(key: "0", name: "バナナ", input: "2個", tone: .failure), .init(key: "1", name: "みかん"), .init(key: "2", name: "りんご"),
            ]),
            .init(caption: "商品のIDをkeyにすると、並びが変わっても、同じ商品には同じkeyが付きます。", code: byID, rows: [
                .init(key: "a", name: "りんご", input: "2個"), .init(key: "b", name: "みかん"), .init(key: "c", name: "バナナ"),
            ], startsNewPage: true),
            .init(caption: "並びを逆にすると、入力欄を含む行が、そのまま移動します。「2個」は、りんごに付いたままです。", code: byID, rows: [
                .init(key: "c", name: "バナナ"), .init(key: "b", name: "みかん"), .init(key: "a", name: "りんご", input: "2個", tone: .response),
            ]),
        ])
    }()

    private static let effectOrder = SequenceDiagram(
        participants: ["DOM", "React", "サーバー"],
        steps: [
            .init(caption: "チャットの部屋Aを開きました。DOMに反映した後で、useEffectの関数が動き、サーバーに接続します。", events: [
                .message(from: 1, to: 0, "部屋Aを表示", tone: .response),
                .message(from: 1, to: 2, "Aに接続", tone: .request),
            ]),
            .init(caption: "部屋をBに変えると、DOMに反映した後、まず前の回の後始末が動きます。Aから切断してから、Bに接続します。", events: [
                .message(from: 1, to: 0, "部屋Bを表示", tone: .response),
                .message(from: 1, to: 2, "Aから切断", tone: .note),
                .message(from: 1, to: 2, "Bに接続", tone: .request),
            ]),
            .init(caption: "ほかのstateが変わって呼ばれても、依存に書いた部屋が同じなら、useEffectの関数は動きません。", events: [
                .note(at: 1, "部屋はBのまま：動かない", tone: .waiting),
            ]),
            .init(caption: "チャットを閉じるときにも、後始末が動きます。書き忘れると、閉じた後も接続が残ります。", events: [
                .message(from: 1, to: 0, "チャットを消す", tone: .response),
                .message(from: 1, to: 2, "Bから切断", tone: .note),
            ]),
        ]
    )

    private static let effectLoop = CodeStateDiagram(
        lanes: [
            .init(name: "options", tone: .note),
            .init(name: "前回との比較", tone: .failure),
            .init(name: "届いた通信", tone: .request),
        ],
        steps: [
            .init(caption: "一覧を取得するuseEffectの依存に、呼び出しの中で作ったoptionsを書きました。最初の表示で、通信を1回送ります。", code: [
                "const [items, setItems] = useState([]);",
                "const options = { sort: \"name\" };",
                "",
                "useEffect(() => {",
                "  getItems(options).then(setItems);",
                "}, [options]);",
            ], frames: [
                .init(line: 1, values: [["1つ目"], [], []]),
                .init(line: 4, values: [["1つ目"], [], ["1回"]]),
            ]),
            .init(caption: "応答をsetItemsに渡すと、もう一度呼ばれます。optionsは、中身が同じでも、新しく作った別のものです。違うと判定され、また通信します。", frames: [
                .init(line: 1, values: [["2つ目"], [], ["1回"]]),
                .init(line: 5, values: [["2つ目"], ["違う"], ["1回"]]),
                .init(line: 4, values: [["2つ目"], ["違う"], ["2回"]]),
            ]),
            .init(caption: "これが、止まらずに続きます。手元のサーバーで試すと、1秒間に約500回の通信が届きました。", frames: [
                .init(line: 1, values: [["3つ目"], ["違う"], ["3回"]]),
                .init(line: 4, values: [["4つ目"], ["違う"], ["4回"]]),
                .init(line: 4, values: [["約500個目"], ["違う"], [.init("約500回", .failure)]]),
            ]),
            .init(caption: "optionsを関数の中で作ると、依存から外せます。依存が空の配列なら、動くのは最初の表示の後だけです。", code: [
                "const [items, setItems] = useState([]);",
                "",
                "useEffect(() => {",
                "  const options = { sort: \"name\" };",
                "  getItems(options).then(setItems);",
                "}, []);",
            ], frames: [
                .init(line: 3, values: [["1つ目"], [], []]),
                .init(line: 4, values: [["1つ目"], [], ["1回"]]),
                .init(line: 5, values: [["1つ目"], [.init("変わらない", .response)], ["1回"]]),
            ]),
        ]
    )

    private static let profile: RenderProfileDiagram = {
        func bars(appTime: String, appTone: DiagramTone, listTime: String) -> [RenderProfileDiagram.Bar] {
            [
                .init(name: "App", time: appTime, level: 0, x: 0, width: 1, tone: appTone),
                .init(name: "List", time: listTime, level: 1, x: 0.02, width: 0.98),
            ] + (0 ..< 5).map { .init(name: $0 < 4 ? "Row" : "…", level: 2, x: 0.02 + Double($0) * 0.196, width: 0.196) }
        }
        return RenderProfileDiagram(
            records: [
                .init(title: "1文字打ったときの記録", bars: bars(appTime: "35ミリ秒", appTone: .note, listTime: "35ミリ秒"), latency: 100),
                .init(title: "Listを省けるようにした後の記録", bars: bars(appTime: "0.1ミリ秒", appTone: .request, listTime: "呼ばれない"), skipped: Set(1 ... 6), latency: 35),
            ],
            steps: [
                .init(caption: "入力欄と、5,000行の表がある画面です。1文字打つと、呼び出しに35ミリ秒かかりました。上の段が親で、帯の幅は、下の段を含む時間です。", record: 0),
                .init(caption: "ほとんどは、Listの時間です。選ぶと、呼ばれた理由が「親が呼ばれたから」と分かります。表の内容は、変わっていません。", record: 0, selection: (1, "The parent component rendered.")),
                .init(caption: "Listを省けるようにして、同じ操作をもう一度記録します。Listと行は、呼ばれなかったことを示す灰色になりました。", record: 1, startsNewPage: true),
            ],
            maxLatency: 150
        )
    }()

    private static let memo: BlockDiagram = {
        let rows = ["row1", "row2", "row3", "row4"]
        return BlockDiagram(
            blocks: [
                .init(id: "title-prev", text: "前回のprops", x: 0, width: 0.42, y: 0, style: .label),
                .init(id: "title-next", text: "今回のprops", x: 0.58, width: 0.42, y: 0, style: .label),
                .init(id: "prev-items", text: "items：配列A", x: 0, width: 0.42, y: 28),
                .init(id: "next-items", text: "items：配列A", x: 0.58, width: 0.42, y: 28),
                .init(id: "prev-fn", text: "", x: 0, width: 0.42, y: 62),
                .init(id: "next-fn", text: "", x: 0.58, width: 0.42, y: 62),
                .init(id: "list", text: "List", x: 0.2, width: 0.6, y: 112),
                .init(id: "row1", text: "1行目", x: 0, width: 0.22, y: 162),
                .init(id: "row2", text: "2行目", x: 0.25, width: 0.22, y: 162),
                .init(id: "row3", text: "…", x: 0.5, width: 0.1, y: 162),
                .init(id: "row4", text: "5,000行目", x: 0.65, width: 0.35, y: 162),
            ],
            lines: rows.map { ("list", $0) },
            steps: [
                .init(caption: "入力欄のstateがAppにあると、1文字ごとに、AppとListと5,000行が呼ばれます。Listに渡したitemsは、前回と同じ配列です。", events: [
                    .mark(["list"], .request),
                    .mark(rows, .request),
                ]),
                .init(caption: "Listをmemoで包むと、呼ぶ前に、propsを前回と比べます。すべて同じなら、Listと、その下を省きます。", events: [
                    .text("list", "memo(List)"),
                    .link(from: "prev-items", to: "next-items", .response),
                    .text("list", "memo(List)：省く"),
                    .mark(["list"] + rows, .waiting),
                ], startsNewPage: true),
                .init(caption: "Appの中で作った関数を渡すと、毎回、別のものになります。1つでも違えば、省けません。", events: [
                    .text("list", "memo(List)"), .text("prev-fn", "onSelect：関数1"), .text("next-fn", "onSelect：関数2"),
                    .link(from: "prev-items", to: "next-items", .response),
                    .link(from: "prev-fn", to: "next-fn", .failure),
                    .text("list", "memo(List)：呼ぶ"),
                    .mark(["list"] + rows, .request),
                ], startsNewPage: true),
                .init(caption: "関数をuseCallbackで包むと、前回と同じ関数が渡り、省けます。React Compilerを使えば、この書き換えは、ふつうは要りません。", events: [
                    .text("list", "memo(List)"), .text("prev-fn", "onSelect：関数1"), .text("next-fn", "onSelect：関数1"),
                    .link(from: "prev-items", to: "next-items", .response),
                    .link(from: "prev-fn", to: "next-fn", .response),
                    .text("list", "memo(List)：省く"),
                    .mark(["list"] + rows, .waiting),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let deferred: TimelineDiagram = {
        let busy = DiagramTone.note.color, shown = DiagramTone.response.color, waiting = DiagramTone.waiting.color
        return TimelineDiagram(
            groups: [
                .init(title: "一緒に描く", lanes: [
                    .init(name: "一覧", segments: [
                        .init(start: 5, end: 205, label: "「t」の一覧", color: busy),
                        .init(start: 206, end: 405, label: "「to」の一覧", color: busy),
                    ]),
                    .init(name: "入力欄", segments: [
                        .init(start: 0, end: 408, label: "打った文字が出ない", color: waiting, style: .waiting),
                        .init(start: 408, end: 440, label: "to", color: shown),
                    ]),
                ], result: "文字が出るまで約400ミリ秒"),
                .init(title: "一覧を後に回す", lanes: [
                    .init(name: "一覧", segments: [
                        .init(start: 20, end: 105, label: "途中で捨てる", color: waiting, style: .waiting),
                        .init(start: 112, end: 308, label: "「to」の一覧", color: busy),
                    ]),
                    .init(name: "入力欄", segments: [
                        .init(start: 20, end: 52, label: "t", color: shown),
                        .init(start: 111, end: 143, label: "to", color: shown),
                    ]),
                ], result: "文字が出るまで約20ミリ秒"),
            ],
            steps: [
                .init(caption: "1行に1ミリ秒かかる一覧を、200行描く例です。「t」を打っても、一覧を描き終わるまで、入力欄に文字が出ません。", group: 0, until: 205, motion: 2),
                .init(caption: "0.1秒後に打った「o」も待たされます。「to」と表示されたのは、最初に打ってから約400ミリ秒後でした。", group: 0, until: 440, motion: 2),
                .init(caption: "useDeferredValueを使うと、先に入力欄だけを描きます。約20ミリ秒で文字が出て、一覧は、その後で描き始めます。", group: 1, until: 100, motion: 1.5),
                .init(caption: "描いている途中で次の文字が入ると、途中までの一覧を捨てます。入力欄を先に描き、最新の文字で描き直します。", group: 1, until: 440, motion: 2),
            ],
            end: 445,
            axisLabel: "最初の文字を打ってからの時間"
        )
    }()
}
