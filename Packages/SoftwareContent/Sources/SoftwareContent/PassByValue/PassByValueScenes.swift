import KnowledgeUI
import SwiftUI

/// 値渡しと参照渡しの記事に差し込むアニメーション。値は、図のコードを動かした結果
enum PassByValueScenes {
    static let all: [KnowledgeScene] = [
        share.scene(id: "pass-share"),
        reassign.scene(id: "pass-reassign"),
        byReference.scene(id: "pass-by-ref"),
        defaultValue.scene(id: "pass-default"),
        copy.scene(id: "pass-copy"),
        equality.scene(id: "pass-equality"),
        react.scene(id: "pass-react"),
        sort.scene(id: "pass-sort"),
    ]

    /// コードの行や、オブジェクトの項目を並べた四角。`ID＋行の番号` で、1行ずつ色と文字を変えられる
    private static func panel(_ id: String, _ rows: [String], x: Double, width: Double, y: CGFloat, isShown: Bool = true) -> [BlockDiagram.Block] {
        let rowsHeight = 18 * CGFloat(rows.count)
        let lines = max(1, Int(((rowsHeight - 8) / 14).rounded(.up)))
        let frame = BlockDiagram.Block(id: id, text: isShown ? " " : "", x: x, width: width, y: y, lines: lines)
        let top = y + (frame.height - rowsHeight) / 2
        return [frame] + rows.indices.map { index in
            .init(
                id: "\(id)\(index)", text: isShown ? rows[index] : "",
                x: x + 0.012, width: width - 0.024, y: top + 18 * CGFloat(index), style: .line
            )
        }
    }

    /// 隠しておいた `panel` を表示する動き
    private static func show(_ id: String, _ rows: [String], _ tone: DiagramTone? = nil) -> [BlockDiagram.Event] {
        [.text(id, " ", tone)] + rows.indices.map { .text("\(id)\($0)", rows[$0]) }
    }

    private static func run(_ code: [String], _ line: Int) -> BlockDiagram.Event {
        .run("code\(line)", text: code[line].trimmingCharacters(in: .whitespaces))
    }

    private static let share: RegionDiagram = {
        let code = ["const price = quote(order);", "function quote(o) {", "  o.amount -= 500;", "  return o.amount;", "}"]
        let texts: [BlockDiagram.Block] = [
            .init(id: "purpose", text: "500円引きの\n見積もりを\n計算する関数", x: 0.69, width: 0.31, y: 21, style: .note, lines: 3),
            .init(id: "order", text: "order", x: 0.05, width: 0.34, y: 130),
            .init(id: "o", text: "", x: 0.05, width: 0.34, y: 196),
            .init(id: "name", text: "注文（オブジェクト）", x: 0.56, width: 0.44, y: 106, style: .label),
            .init(id: "note", text: "", x: 0.52, width: 0.48, y: 190, style: .note, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 258, style: .note),
        ]
        return RegionDiagram(
            regions: [
                .init(title: "呼び出し元", x: 0, width: 0.44, y: 108, height: 54),
                .init(title: "関数 quote の中", x: 0, width: 0.44, y: 190, height: 56, steps: 1 ... 2, isTitleAtBottom: true),
            ],
            blocks: BlockDiagram(
                blocks: panel("code", code, x: 0, width: 0.66, y: 0) + panel("item", ["id: 1001", "amount: 3000"], x: 0.56, width: 0.44, y: 132) + texts,
                steps: [
                    .init(caption: "変数には、注文を指す値が入っています。", events: [
                        .together([.point(from: "order", to: "item"), .text("note", "参照＝どの注文を\n指すかという値")]),
                    ]),
                    .init(caption: "関数に渡すと、参照だけがコピーされます。", events: [
                        run(code, 0),
                        .together([.link(from: "order", to: "o", .request, label: "参照をコピー"), .text("o", "o")]),
                        .together([.point(from: "o", to: "item"), .text("note", "注文はコピーされず\n1つのまま")]),
                    ]),
                    .init(caption: "中身を変えると、呼び出し元からも変わって見えます。", events: [
                        run(code, 2),
                        .together([.point(from: "o", to: "item", .failure), .text("item1", "amount: 2500", .failure)]),
                        .together([.point(from: "order", to: "item", .failure), .text("note", "order.amount も\n2,500円になる", .failure)]),
                        .text("result", "見積もりのつもりが、元の注文の金額も変わった", .failure),
                    ]),
                ]
            )
        )
    }()

    private static let reassign: RegionDiagram = {
        let code = ["o = { ...o, amount: 2500 };"], numberCode = ["a -= 500;"]
        let texts: [BlockDiagram.Block] = [
            .init(id: "title", text: "変数 o に、別の注文を入れる", x: 0, width: 1, y: 0, style: .label),
            .init(id: "syntax", text: "", x: 0, width: 1, y: 56, style: .note, lines: 2),
            .init(id: "outer", text: "order", x: 0.04, width: 0.36, y: 130),
            .init(id: "inner", text: "o", x: 0.04, width: 0.36, y: 198),
            .init(id: "oldName", text: "元の注文", x: 0.56, width: 0.44, y: 104, style: .label),
            .init(id: "newName", text: "", x: 0.56, width: 0.44, y: 168, style: .label),
            .init(id: "note", text: "", x: 0.5, width: 0.5, y: 191, style: .note, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 260, style: .note),
        ]
        return RegionDiagram(
            regions: [
                .init(title: "呼び出し元", x: 0, width: 0.44, y: 108, height: 54),
                .init(title: "関数の中", x: 0, width: 0.44, y: 192, height: 56, isTitleAtBottom: true),
            ],
            blocks: BlockDiagram(
                blocks: panel("code", code, x: 0, width: 1, y: 24)
                    + panel("old", ["id: 1001", "amount: 3000"], x: 0.56, width: 0.44, y: 128)
                    + panel("new", ["id: 1001", "amount: 2500"], x: 0.56, width: 0.44, y: 192, isShown: false) + texts,
                steps: [
                    .init(caption: "変わるのは、関数の中の変数だけです。", events: [
                        .point(from: "outer", to: "old"), .point(from: "inner", to: "old"),
                        run(code, 0),
                        .text("syntax", "{ ...o, amount: 2500 }＝o の項目をコピーし\n金額だけを変えた、新しい注文を作る", .note),
                        .together(show("new", ["id: 1001", "amount: 2500"], .request) + [.text("newName", "新しい注文")]),
                        .point(from: "inner", to: "new", .request),
                        .together([.point(from: "outer", to: "old", .response), .text("result", "order は元の注文を指したまま → 3,000円", .response)]),
                    ], startsNewPage: true),
                    .init(caption: "数値や文字列は、変数に入れ直すことしかできません。", events: [
                        .text("title", "数値を渡して、関数の中で500を引く"),
                        .text("code0", numberCode[0]), .text("outer", "amount = 3000"), .text("inner", ""),
                        .text("old", ""), .text("old0", ""), .text("old1", ""), .text("oldName", ""),
                        .together([.link(from: "outer", to: "inner", .request, label: "3000をコピー"), .text("inner", "a = 3000")]),
                        run(numberCode, 0),
                        .together([.text("inner", "a = 2500", .request), .text("note", "3000は書き換えず\n2500を入れ直す", .request)]),
                        .together([.mark(["outer"], .response), .text("result", "amount は、3,000円のまま", .response)]),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let byReference: RegionDiagram = {
        let code = ["Replace(order);", "void Replace(Order o) {", "  o = new Order(1002, 2000);", "}"]
        let refCode = ["Replace(ref order);", "void Replace(ref Order o) {", "  o = new Order(1002, 2000);", "}"]
        let texts: [BlockDiagram.Block] = [
            .init(id: "title", text: "値渡し：変数の中の値をコピーして渡す", x: 0, width: 1, y: 0, style: .label),
            .init(id: "purpose", text: "C#の例\no に、別の\n注文を入れる", x: 0.69, width: 0.31, y: 38, style: .note, lines: 3),
            .init(id: "order", text: "order", x: 0.05, width: 0.34, y: 138),
            .init(id: "o", text: "", x: 0.05, width: 0.34, y: 202),
            .init(id: "alias", text: "", x: 0.03, width: 0.38, y: 199, style: .note, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 270, style: .note),
        ]
        let blocks: [BlockDiagram.Block] = panel("code", code, x: 0, width: 0.66, y: 24)
            + panel("old", ["id: 1001", "amount: 3000"], x: 0.56, width: 0.44, y: 131)
            + panel("new", ["id: 1002", "amount: 2000"], x: 0.56, width: 0.44, y: 195, isShown: false) + texts
        return RegionDiagram(
            regions: [
                .init(title: "呼び出し元", x: 0, width: 0.44, y: 116, height: 54),
                .init(title: "関数 Replace の中", x: 0, width: 0.44, y: 194, height: 66, isTitleAtBottom: true),
            ],
            blocks: BlockDiagram(blocks: blocks, steps: [
                .init(caption: "そのまま渡すと、order の指す先は変わりません。", events: [
                    .point(from: "order", to: "old"),
                    run(code, 0),
                    .together([.link(from: "order", to: "o", .request, label: "参照をコピー"), .text("o", "o")]),
                    .point(from: "o", to: "old"),
                    run(code, 2),
                    .together(show("new", ["id: 1002", "amount: 2000"], .request)),
                    .point(from: "o", to: "new", .request),
                    .together([.point(from: "order", to: "old", .response), .text("result", "order は、注文1001を指したまま", .response)]),
                ], startsNewPage: true),
                .init(caption: "refを付けると、o は order の別名になります。", events: [
                    .text("title", "参照渡し：変数そのものを渡す"),
                ] + refCode.indices.map { .text("code\($0)", refCode[$0]) } + [
                    .point(from: "order", to: "old"),
                    run(refCode, 0),
                    .text("order", "order（別名 o）", .request),
                    .text("alias", "新しい変数は\n作られない", .request),
                ], startsNewPage: true),
                .init(caption: "o に別の注文を入れると、order に入れたことになります。", events: [
                    run(refCode, 2),
                    .together(show("new", ["id: 1002", "amount: 2000"], .request)),
                    .point(from: "order", to: "new", .failure),
                    .text("result", "order が、注文1002を指すように変わった", .failure),
                ]),
            ])
        )
    }()

    private static let defaultValue: BlockDiagram = {
        let code = ["def add_item(item, items=[]):", "    items.append(item)", "    return items"]
        let fixedCode = ["def add_item(item, items=None):", "    if items is None:", "        items = []", "    items.append(item)", "    return items"]
        // 直した後のコードは行が増えるため、下の四角を、前のページとは別に置く
        let fixed: [BlockDiagram.Block] = panel("fixed", fixedCode, x: 0, width: 0.74, y: 0, isShown: false) + [
            .init(id: "fixedNote", text: "", x: 0.76, width: 0.24, y: 21, style: .note, lines: 3),
            .init(id: "fixedName1", text: "", x: 0, width: 0.42, y: 104, style: .label),
            .init(id: "fixedCall1", text: "", x: 0, width: 0.42, y: 128),
            .init(id: "fixedName2", text: "", x: 0, width: 0.42, y: 162, style: .label),
            .init(id: "fixedCall2", text: "", x: 0, width: 0.42, y: 186),
            .init(id: "fixedList1", text: "", x: 0.56, width: 0.44, y: 128),
            .init(id: "fixedList2", text: "", x: 0.56, width: 0.44, y: 186),
            .init(id: "fixedResult", text: "", x: 0, width: 1, y: 226, style: .note),
        ]
        return BlockDiagram(
            blocks: panel("code", code, x: 0, width: 0.68, y: 0) + [
                .init(id: "purpose", text: "注文の明細に\n商品を足す\n関数", x: 0.7, width: 0.3, y: 7, style: .note, lines: 3),
                .init(id: "listName", text: "", x: 0.56, width: 0.44, y: 76, style: .label),
                .init(id: "list", text: "", x: 0.56, width: 0.44, y: 100),
                .init(id: "note", text: "", x: 0.52, width: 0.48, y: 136, style: .note, lines: 2),
                .init(id: "name1", text: "", x: 0, width: 0.42, y: 76, style: .label),
                .init(id: "call1", text: "", x: 0, width: 0.42, y: 100),
                .init(id: "name2", text: "", x: 0, width: 0.42, y: 134, style: .label),
                .init(id: "call2", text: "", x: 0, width: 0.42, y: 158),
                .init(id: "result", text: "", x: 0, width: 1, y: 198, style: .note),
            ] + fixed,
            steps: [
                .init(caption: "既定値は、関数を定義したときに作られます。", events: [
                    run(code, 0),
                    .together([.text("listName", "既定値のlist"), .text("list", "[]", .request), .text("note", "defを実行したときに\n1つだけ作る")]),
                ]),
                .init(caption: "1回目の呼び出しで、listに「本」が入ります。", events: [
                    .together([.text("name1", "注文1001"), .text("call1", "add_item(\"本\")")]),
                    .together([.point(from: "call1", to: "list"), .text("note", "itemsを省いたので\n既定値のlistを使う")]),
                    run(code, 1),
                    .text("list", "[\"本\"]", .response),
                ]),
                .init(caption: "次の呼び出しも、同じlistに追加します。", events: [
                    .together([.text("name2", "注文1002"), .text("call2", "add_item(\"ペン\")")]),
                    .together([.point(from: "call2", to: "list", .failure), .text("note", "空のlistではなく\n「本」が残っている", .failure)]),
                    .text("list", "[\"本\", \"ペン\"]", .failure),
                    .text("result", "注文1002の明細に、注文1001の「本」が混ざった", .failure),
                ]),
                .init(caption: "関数の中で作れば、呼ぶたびに新しいlistになります。", events: [
                    .text("code", ""), .text("code0", ""), .text("code1", ""), .text("code2", ""), .text("purpose", ""),
                    .text("fixedNote", "None＝\n値がない\nという印"),
                ] + show("fixed", fixedCode) + [
                    .together([.text("fixedName1", "注文1001"), .text("fixedCall1", "add_item(\"本\")")]),
                    .run("fixed2", text: "items = []"),
                    .together([.point(from: "fixedCall1", to: "fixedList1", .response), .text("fixedList1", "[\"本\"]", .response)]),
                    .together([.text("fixedName2", "注文1002"), .text("fixedCall2", "add_item(\"ペン\")")]),
                    .together([.point(from: "fixedCall2", to: "fixedList2", .response), .text("fixedList2", "[\"ペン\"]", .response)]),
                    .text("fixedResult", "呼び出しごとに、別のlistを使う", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let copy: BlockDiagram = {
        let code = ["const copy = { ...order };", "copy.status = \"returned\";", "copy.items[0].quantity = 2;"]
        let deepCode = ["const copy =", "  structuredClone(order);", "copy.items[0].quantity = 2;"]
        let order = ["status: paid", "items"], items = ["本 1個", "ペン 2個"]
        let blocks: [BlockDiagram.Block] = panel("code", code, x: 0, width: 1, y: 24)
            + panel("order", order, x: 0, width: 0.44, y: 122) + panel("copy", order, x: 0, width: 0.44, y: 206, isShown: false)
            + panel("items", items, x: 0.6, width: 0.4, y: 122) + panel("newItems", items, x: 0.6, width: 0.4, y: 206, isShown: false) + [
                .init(id: "title", text: "浅いコピーを作る", x: 0, width: 1, y: 0, style: .label),
                .init(id: "orderName", text: "元の注文 order", x: 0, width: 0.44, y: 96, style: .label),
                .init(id: "itemsName", text: "明細の配列", x: 0.6, width: 0.4, y: 96, style: .label),
                .init(id: "copyName", text: "", x: 0, width: 0.44, y: 246, style: .label),
                .init(id: "newItemsName", text: "", x: 0.6, width: 0.4, y: 246, style: .label),
                .init(id: "note", text: "", x: 0.56, width: 0.44, y: 206, style: .note, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 276, style: .note),
            ]
        return BlockDiagram(blocks: blocks, steps: [
            .init(caption: "浅いコピーで新しくなるのは、外側の1段だけです。", events: [
                .point(from: "order1", to: "items"),
                run(code, 0),
                .together([.link(from: "order", to: "copy", .request, label: "外側だけコピー"), .text("copyName", "コピーした注文 copy")] + show("copy", order)),
                .together([.point(from: "copy1", to: "items"), .text("note", "明細はコピーされず\n同じ配列を指す")]),
            ], startsNewPage: true),
            .init(caption: "外側の項目は、別々に変えられます。", events: [
                run(code, 1),
                .text("copy0", "status: returned", .response),
                .together([.mark(["order0"], .response), .text("note", "元の注文は\npaid のまま", .response)]),
            ]),
            .init(caption: "中の明細を変えると、元の注文も変わります。", events: [
                run(code, 2),
                .together([.point(from: "copy1", to: "items", .failure), .text("items0", "本 2個", .failure)]),
                .together([.point(from: "order1", to: "items", .failure), .text("note", "元の注文の「本」も\n2個に変わった", .failure)]),
            ]),
            .init(caption: "深いコピーは、中の配列も新しく作ります。", events: [
                .text("title", "深いコピーを作る"), .text("code0", deepCode[0]), .text("code1", deepCode[1]), .text("code2", deepCode[2]),
                .point(from: "order1", to: "items"),
                run(deepCode, 1),
                .together([.link(from: "order", to: "copy", .request, label: "中までコピー"), .text("copyName", "コピーした注文 copy")] + show("copy", order)),
                .together([.point(from: "copy1", to: "newItems"), .text("newItemsName", "新しい配列")] + show("newItems", items)),
                run(deepCode, 2),
                .text("newItems0", "本 2個", .response),
                .together([.mark(["items0"], .response), .text("result", "元の注文の「本」は、1個のまま", .response)]),
            ], startsNewPage: true),
        ])
    }()

    private static let equality: BlockDiagram = {
        let order = ["id: 1001", "amount: 3000"]
        func compare(_ row: Int, _ expression: String, _ value: String, _ reason: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.text("expression\(row)", expression), .text("value\(row)", value, tone), .text("reason\(row)", reason, tone)])
        }
        let pointers: [BlockDiagram.Event] = [
            .text("c", "c = a"), .point(from: "a", to: "first"), .point(from: "c", to: "first"), .point(from: "b", to: "second"),
        ]
        let texts: [BlockDiagram.Block] = [
            .init(id: "title", text: "変数 a、b、c が指す注文", x: 0, width: 1, y: 0, style: .label),
            .init(id: "a", text: "a", x: 0, width: 0.28, y: 32),
            .init(id: "c", text: "", x: 0, width: 0.28, y: 64),
            .init(id: "b", text: "b", x: 0, width: 0.28, y: 115),
            .init(id: "between", text: "", x: 0.5, width: 0.5, y: 77, style: .note),
            .init(id: "memo", text: "", x: 0, width: 1, y: 164, style: .note),
        ]
        let rows: [BlockDiagram.Block] = [0, 1].flatMap { row -> [BlockDiagram.Block] in
            let y = 164 + CGFloat(row) * 34
            return [
                .init(id: "expression\(row)", text: "", x: 0, width: 0.3, y: y),
                .init(id: "value\(row)", text: "", x: 0.33, width: 0.2, y: y),
                .init(id: "reason\(row)", text: "", x: 0.56, width: 0.44, y: y, style: .note),
            ]
        }
        return BlockDiagram(
            blocks: panel("first", order, x: 0.5, width: 0.5, y: 31) + panel("second", order, x: 0.5, width: 0.5, y: 109) + texts + rows,
            steps: [
                .init(caption: "a と b は、中身が同じでも別の注文です。", events: [
                    .point(from: "a", to: "first"),
                    .together([.point(from: "b", to: "second"), .text("between", "中身は同じ、注文は2つ")]),
                    .text("c", "c = a"),
                    .together([.point(from: "c", to: "first"), .text("memo", "c に a を入れると、c も同じ注文を指す")]),
                ]),
                .init(caption: "=== は、同じ注文を指しているかを調べます。", events: [.text("title", "JavaScriptの ===")] + pointers + [
                    .together([.point(from: "a", to: "first", .request), .point(from: "b", to: "second", .request)]),
                    compare(0, "a === b", "false", "指す先が違う", .waiting),
                    .together([.point(from: "b", to: "second"), .point(from: "a", to: "first", .response), .point(from: "c", to: "first", .response)]),
                    compare(1, "a === c", "true", "指す先が同じ", .response),
                ], startsNewPage: true),
                .init(caption: "Pythonの == は中身を、is は指す先を比べます。", events: [.text("title", "Pythonの == と is")] + pointers + [
                    .mark(["first0", "second0"], .response),
                    .mark(["first1", "second1"], .response),
                    compare(0, "a == b", "True", "中身が同じ", .response),
                    .together([.point(from: "a", to: "first", .request), .point(from: "b", to: "second", .request)]),
                    compare(1, "a is b", "False", "指す先が違う", .waiting),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let react: RegionDiagram = {
        let code = ["orders.push(order);", "setOrders(orders);"], newCode = ["const next = [...orders, order];", "setOrders(next);"]
        let texts: [BlockDiagram.Block] = [
            .init(id: "previous", text: "前の値", x: 0.05, width: 0.32, y: 77),
            .init(id: "next", text: "", x: 0.05, width: 0.32, y: 143),
            .init(id: "arrayName", text: "配列A", x: 0.56, width: 0.44, y: 46, style: .label),
            .init(id: "newName", text: "", x: 0.56, width: 0.44, y: 112, style: .label),
            .init(id: "note", text: "", x: 0.5, width: 0.5, y: 136, style: .note, lines: 2),
            .init(id: "setter", text: "表示する値を、Reactに渡す", x: 0.48, width: 0.51, y: 16, style: .label),
            .init(id: "judge", text: "", x: 0, width: 0.56, y: 212, style: .note, lines: 2),
            .init(id: "screenName", text: "画面", x: 0.72, width: 0.28, y: 188, style: .label),
            .init(id: "result", text: "", x: 0, width: 1, y: 262, style: .note),
        ]
        let blocks: [BlockDiagram.Block] = panel("code", code, x: 0, width: 1, y: 0)
            + panel("array", ["注文1001", ""], x: 0.56, width: 0.44, y: 70)
            + panel("new", ["注文1001", "注文1002"], x: 0.56, width: 0.44, y: 136, isShown: false)
            + panel("screen", ["注文1001", ""], x: 0.72, width: 0.28, y: 212) + texts
        return RegionDiagram(
            regions: [.init(title: "Reactが比べる値", x: 0, width: 0.42, y: 48, height: 134)],
            blocks: BlockDiagram(blocks: blocks, steps: [
                .init(caption: "push は、同じ配列の中身を変えます。", events: [
                    .point(from: "previous", to: "array"),
                    run(code, 0),
                    .together([.text("array1", "注文1002", .request), .text("note", "配列はAのまま\n中身だけ2件になる", .request)]),
                ], startsNewPage: true),
                .init(caption: "同じ配列なので、Reactは変わっていないと判断します。", events: [
                    run(code, 1),
                    .text("next", "新しい値"),
                    .together([.point(from: "next", to: "array", .failure), .point(from: "previous", to: "array", .failure)]),
                    .text("judge", "同じものか（Object.is）\n→ true：変更なし", .failure),
                    .together([.link(from: "judge", to: "screen", .failure, isBlocked: true), .text("result", "描き直さない → 画面は1件のまま", .failure)]),
                ]),
                .init(caption: "新しい配列を渡すと、画面を描き直します。", events: newCode.indices.map { .text("code\($0)", newCode[$0]) } + [
                    .point(from: "previous", to: "array"),
                    run(newCode, 0),
                    .together([.text("newName", "配列B（新しい配列）")] + show("new", ["注文1001", "注文1002"], .request)),
                    run(newCode, 1),
                    .text("next", "新しい値"),
                    .together([.point(from: "next", to: "new", .response), .point(from: "previous", to: "array", .response)]),
                    .text("judge", "同じものか（Object.is）\n→ false：変更あり", .response),
                    .together([.link(from: "judge", to: "screen", .response), .text("screen1", "注文1002", .response), .text("result", "描き直して、2件になる", .response)]),
                ], startsNewPage: true),
            ])
        )
    }()

    private static let sort: BlockDiagram = {
        let code = "const sorted = orders.sort(byAmount);"
        let newCode = "const sorted = orders.toSorted(byAmount);"
        let pythonCode = "result = orders.sort(key=by_amount)"
        let before = ["1001：3,000円", "1002：2,000円"], after = ["1002：2,000円", "1001：3,000円"]
        let texts: [BlockDiagram.Block] = [
            .init(id: "title", text: "sort()：元の配列を並べ替え、それを返す", x: 0, width: 1, y: 0, style: .label),
            .init(id: "key", text: "byAmount＝金額の小さい順にする関数", x: 0, width: 1, y: 52, style: .label),
            .init(id: "orders", text: "orders", x: 0, width: 0.4, y: 91),
            .init(id: "sorted", text: "", x: 0, width: 0.4, y: 149),
            .init(id: "note", text: "", x: 0.5, width: 0.5, y: 142, style: .note, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 196, style: .note),
        ]
        func swap(_ note: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together(after.indices.map { .text("array\($0)", after[$0], tone) } + [.text("note", note, tone)])
        }
        return BlockDiagram(
            blocks: panel("code", [code], x: 0, width: 1, y: 24) + panel("array", before, x: 0.54, width: 0.46, y: 84)
                + panel("new", after, x: 0.54, width: 0.46, y: 142, isShown: false) + texts,
            steps: [
                .init(caption: "sort() は、元の配列の並びも変えます。", events: [
                    .point(from: "orders", to: "array"),
                    run([code], 0),
                    swap("元の配列の中で\n並び順が変わる", .failure),
                    .text("sorted", "sorted"),
                    .together([.point(from: "sorted", to: "array", .failure), .text("note", "同じ配列を指す\n元の並びは残らない", .failure)]),
                    .together([.point(from: "orders", to: "array", .failure), .text("result", "orders の並びも、金額の順に変わった", .failure)]),
                ], startsNewPage: true),
                .init(caption: "toSorted() は、新しい配列を返します。", events: [
                    .text("title", "toSorted()：並べ替えた新しい配列を返す"), .text("code0", newCode),
                    .point(from: "orders", to: "array"),
                    run([newCode], 0),
                    .together(show("new", after, .request)),
                    .text("sorted", "sorted"),
                    .point(from: "sorted", to: "new", .request),
                    .together([.point(from: "orders", to: "array", .response), .text("result", "orders の並びは、元のまま", .response)]),
                ], startsNewPage: true),
                .init(caption: "何も返さないのは、元のlistを変える関数だからです。", events: [
                    .text("title", "Pythonの sort()：listを並べ替え、何も返さない"),
                    .text("code0", pythonCode), .text("key", "by_amount＝金額を返す関数"),
                    .point(from: "orders", to: "array"),
                    run([pythonCode], 0),
                    swap("元のlistの中で\n並び順が変わる", .request),
                    .together([.text("sorted", "result = None", .note), .text("note", "None＝値がないという印\nlistは返ってこない", .note)]),
                    .text("result", "listが入るはずの result が None → 間違いに気付ける", .response),
                ], startsNewPage: true),
            ]
        )
    }()
}
