import KnowledgeUI
import SwiftUI

/// セマンティックレイヤーの記事に差し込むアニメーション。注文は説明のための例で、集計の結果は PostgreSQL 16 で確かめたもの
enum SemanticLayerScenes {
    static let all: [KnowledgeScene] = [
        mismatch.scene(id: "semantic-mismatch"),
        definition.scene(id: "semantic-definition"),
        fanout.scene(id: "semantic-fanout"),
        fanoutFix.scene(id: "semantic-fanout-fix"),
        additive.scene(id: "semantic-additive"),
        consumers.scene(id: "semantic-consumers"),
        assistant.scene(id: "semantic-ai"),
        choose.scene(id: "semantic-choose"),
    ]

    private static let mismatch: BlockDiagram = {
        let columns: [(id: String, name: String, x: Double, width: Double)] = [
            ("id", "注文", 0, 0.16), ("amount", "金額", 0.18, 0.2), ("ordered", "注文日", 0.4, 0.17), ("shipped", "出荷日", 0.59, 0.17), ("status", "状態", 0.78, 0.22),
        ]
        let rows: [[String]] = [
            ["1001", "3,000円", "11/10", "11/12", "出荷済み"],
            ["1002", "2,000円", "11/28", "12/2", "出荷済み"],
            ["1003", "2,000円", "11/29", "11/30", "返品"],
        ]
        let heads: [BlockDiagram.Block] = columns.map { .init(id: $0.id, text: $0.name, x: $0.x, width: $0.width, y: 22, style: .label) }
        let cells: [BlockDiagram.Block] = rows.indices.flatMap { row in
            columns.indices.map { column in
                let place = columns[column]
                return .init(id: "\(place.id)\(row)", text: rows[row][column], x: place.x, width: place.width, y: 46 + CGFloat(row) * 30)
            }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "12月に「11月の売上は？」と聞く", x: 0, width: 1, y: 0, style: .label),
                .init(id: "sales", text: "", x: 0, width: 1, y: 144, style: .note, lines: 2),
                .init(id: "goods", text: "", x: 0, width: 1, y: 190, style: .note, lines: 2),
                .init(id: "accounting", text: "", x: 0, width: 1, y: 236, style: .note, lines: 2),
                .init(id: "verdict", text: "", x: 0, width: 1, y: 290, style: .note, lines: 2),
            ] + heads + cells,
            steps: [
                .init(caption: "営業部は、受けた注文をすべて数えます。", events: [
                    .mark(["ordered0", "ordered1", "ordered2"], .request),
                    .together([
                        .mark(["amount0", "amount1", "amount2"], .request),
                        .text("sales", "営業部：7,000円\n注文日が11月の注文を、すべて足す", .request),
                    ]),
                ]),
                .init(caption: "商品部は、返品を数えません。", events: [
                    .mark(["status2"], .note),
                    .together([.mark(["amount2"], .waiting), .text("goods", "商品部：5,000円\n返品の2,000円を除いて足す")]),
                ]),
                .init(caption: "経理部は、出荷した月で数えます。", events: [
                    .mark(["shipped1"], .response),
                    .together([
                        .mark(["amount1"], .waiting),
                        .text("accounting", "経理部：3,000円\n返品を除き、出荷日が11月の注文だけを足す", .response),
                    ]),
                ]),
                .init(caption: "条件をそろえないと、数字は合いません。", events: [
                    .text("verdict", "どの部署も、足し算は合っている\n→ 「売上」に数える条件が違う", .failure),
                ]),
            ]
        )
    }()

    /// 左に定義、右にその定義から作られるSQLを、同じ高さに並べる
    private static let definition: BlockDiagram = {
        func definition(_ id: String, _ y: CGFloat, lines: Int = 2) -> BlockDiagram.Block {
            .init(id: id, text: "", x: 0, width: 0.29, y: y, lines: lines)
        }
        func sql(_ id: String, _ y: CGFloat, width: Double = 0.62, lines: Int = 1) -> BlockDiagram.Block {
            .init(id: id, text: "", x: 0.38, width: width, y: y, lines: lines)
        }
        func meaning(_ id: String, _ y: CGFloat) -> BlockDiagram.Block {
            .init(id: id, text: "", x: 0.38, width: 0.62, y: y, style: .note)
        }
        func same(_ id: String, _ y: CGFloat) -> BlockDiagram.Block {
            .init(id: id, text: "", x: 0.77, width: 0.23, y: y, style: .note)
        }
        func build(_ from: String, _ to: String, _ text: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.link(from: from, to: to, tone), .text(to, text, tone)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "数え方を、先にセマンティックレイヤーに書く", x: 0, width: 1, y: 0, style: .label),
                .init(id: "request", text: "", x: 0, width: 1, y: 0),
                .init(id: "definitionHead", text: "定義", x: 0, width: 0.29, y: 28, style: .label),
                .init(id: "sqlHead", text: "", x: 0.38, width: 0.62, y: 28, style: .label),
                definition("month", 52), definition("region", 98, lines: 1), definition("sum", 130), definition("join", 208), definition("filter", 254),
                sql("sqlMonth", 52, lines: 2), sql("sqlRegion", 98), sql("sqlSum", 137, width: 0.37), sql("sqlFrom", 176),
                sql("sqlJoin", 208, lines: 2), sql("sqlFilter", 254, width: 0.37, lines: 2), sql("sqlGroup", 300),
                meaning("dimensionNote", 75), meaning("metricNote", 137), meaning("joinNote", 215), meaning("filterNote", 261),
                same("sameSum", 137), same("sameFilter", 261),
                .init(id: "result", text: "", x: 0, width: 1, y: 334, lines: 2),
            ],
            steps: [
                .init(caption: "計算と分け方に、名前を付けておきます。", events: [
                    .together([
                        .text("sum", "指標：売上\n金額の合計", .request), .text("filter", "指標：売上\n返品を除く", .request),
                        .text("metricNote", "指標＝計算する数字", .request), .text("filterNote", "数える条件も書く", .request),
                    ]),
                    .together([
                        .text("month", "切り口：月\n注文日→月", .note), .text("region", "切り口：地域", .note),
                        .text("dimensionNote", "切り口＝数字を分ける単位", .note),
                    ]),
                    .together([.text("join", "つながり\n注文→利用者", .response), .text("joinNote", "つながり＝テーブルどうしを結ぶ列", .response)]),
                ]),
                .init(caption: "名前で頼むと、SQLが組み立てられます。", events: [
                    .together([
                        .text("title", ""), .text("request", "依頼「売上を、月ごとに」"), .text("sqlHead", "セマンティックレイヤーが作るSQL"),
                        .text("dimensionNote", ""), .text("metricNote", ""), .text("joinNote", ""), .text("filterNote", ""),
                    ]),
                    build("month", "sqlMonth", "SELECT date_trunc(\n'month', ordered_at),", .note),
                    build("sum", "sqlSum", "SUM(amount)", .request),
                    build("filter", "sqlFilter", "WHERE status\n<> 'returned'", .request),
                    .together([.text("sqlFrom", "FROM orders"), .text("sqlGroup", "GROUP BY 1（1列目）")]),
                ]),
                .init(caption: "データベースが、作られたSQLを実行します。", events: [
                    .text("result", "PostgreSQLで実行した結果\n10月 6,000円、11月 5,000円"),
                ]),
                .init(caption: "地域を足しても、売上の計算は同じです。", events: [
                    .together([.text("request", "依頼「売上を、月と地域ごとに」"), .text("result", "")]),
                    build("region", "sqlRegion", "region,", .note),
                    build("join", "sqlJoin", "LEFT JOIN users\nON users.id = user_id", .response),
                    .together([.text("sameSum", "変わらない", .request), .text("sameFilter", "変わらない", .request)]),
                    .together([.text("sqlGroup", "GROUP BY 1, 2"), .text("result", "10月 東京 6,000円\n11月 東京 3,000円、大阪 2,000円")]),
                ]),
            ]
        )
    }()

    private static let fanout: BlockDiagram = {
        let items: [(text: String, quantity: String, amount: String)] = [
            ("注文1001\n本 1個", "1個", "3,000円"), ("注文1001\nペン 2個", "2個", "3,000円"), ("注文1002\n靴 1個", "1個", "2,000円"),
        ]
        func join(_ index: Int) -> BlockDiagram.Event {
            .together([
                .link(from: "item\(index)", to: "quantity\(index)", .request),
                .text("quantity\(index)", items[index].quantity), .text("amount\(index)", items[index].amount),
            ])
        }
        let rows: [BlockDiagram.Block] = items.indices.flatMap { index -> [BlockDiagram.Block] in
            let y = 68 + CGFloat(index) * 46
            return [
                .init(id: "item\(index)", text: items[index].text, x: 0.31, width: 0.26, y: y, lines: 2),
                .init(id: "quantity\(index)", text: "", x: 0.64, width: 0.13, y: y + 7),
                .init(id: "amount\(index)", text: "", x: 0.78, width: 0.22, y: y + 7),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "11月の売上と、売れた個数を一緒に出したい", x: 0, width: 1, y: 0, style: .label),
                .init(id: "orderHead", text: "注文\norders", x: 0, width: 0.24, y: 24, style: .label, lines: 2),
                .init(id: "itemHead", text: "明細\norder_items", x: 0.31, width: 0.26, y: 24, style: .label, lines: 2),
                .init(id: "joinedHead", text: "", x: 0.64, width: 0.36, y: 24, style: .label),
                .init(id: "quantityHead", text: "", x: 0.64, width: 0.13, y: 40, style: .label),
                .init(id: "amountHead", text: "", x: 0.78, width: 0.22, y: 40, style: .label),
                .init(id: "order0", text: "1001\n3,000円", x: 0, width: 0.24, y: 91, lines: 2),
                .init(id: "order1", text: "1002\n2,000円", x: 0, width: 0.24, y: 160, lines: 2),
                .init(id: "many", text: "", x: 0.64, width: 0.36, y: 91, style: .note, lines: 2),
                .init(id: "twice", text: "", x: 0.31, width: 0.69, y: 206, style: .note),
                .init(id: "sumHead", text: "", x: 0.31, width: 0.26, y: 240, style: .label),
                .init(id: "quantitySum", text: "", x: 0.64, width: 0.13, y: 240),
                .init(id: "amountSum", text: "", x: 0.78, width: 0.22, y: 240),
                .init(id: "result", text: "", x: 0, width: 1, y: 274, style: .note, lines: 3),
            ] + rows,
            steps: [
                .init(caption: "1つの注文に、複数の明細があります。", events: [
                    .together([
                        .link(from: "order0", to: "item0", .request), .link(from: "order0", to: "item1", .request),
                        .mark(["order0", "item0", "item1"], .request), .text("many", "注文1001には\n明細が2行ある", .request),
                    ]),
                    .together([.link(from: "order1", to: "item2", .waiting), .mark(["order1", "item2"], .waiting)]),
                ]),
                .init(caption: "JOINでつなぐと、金額が明細の数だけ並びます。", events: [
                    .together([
                        .text("many", ""), .text("joinedHead", "つないだ結果"), .text("quantityHead", "個数"), .text("amountHead", "金額"),
                    ]),
                    join(0), join(1), join(2),
                    .together([.mark(["amount0", "amount1"], .failure), .text("twice", "注文1001の3,000円が、2回並んだ", .failure)]),
                ]),
                .init(caption: "そのまま足すと、売上が多くなります。", events: [
                    .together([.text("sumHead", "足した結果"), .text("quantitySum", "4個", .response)]),
                    .text("amountSum", "8,000円", .failure),
                    .text("result", "個数は合うが、売上は正しい5,000円より多い\nfan-out（ファンアウト）\n＝つなぐ相手の行の数だけ、元の行が増えること", .failure),
                ]),
            ]
        )
    }()

    private static let fanoutFix: BlockDiagram = {
        let items: [(formula: String, amount: String)] = [("本 1個×2,000円", "2,000円"), ("ペン 2個×500円", "1,000円"), ("靴 1個×2,000円", "2,000円")]
        let rows: [BlockDiagram.Block] = items.indices.flatMap { index -> [BlockDiagram.Block] in
            let y = 110 + CGFloat(index) * 30
            return [
                .init(id: "formula\(index)", text: "", x: 0, width: 0.52, y: y),
                .init(id: "price\(index)", text: "", x: 0.7, width: 0.3, y: y),
            ]
        }
        let multiplied: [BlockDiagram.Event] = items.indices.map { index in
            .together([.link(from: "formula\(index)", to: "price\(index)", .response), .text("price\(index)", items[index].amount, .response)])
        }
        let formulas: [BlockDiagram.Event] = items.indices.map { .text("formula\($0)", items[$0].formula) }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "11月の売上と、売れた個数を一緒に出したい", x: 0, width: 1, y: 0, style: .label),
                .init(id: "orderHead", text: "注文", x: 0, width: 0.46, y: 22, style: .label),
                .init(id: "itemHead", text: "明細", x: 0.54, width: 0.46, y: 22, style: .label),
                .init(id: "orders", text: "1001 3,000円\n1002 2,000円", x: 0, width: 0.46, y: 46, lines: 3),
                .init(id: "items", text: "1001 本 1個\n1001 ペン 2個\n1002 靴 1個", x: 0.54, width: 0.46, y: 46, lines: 3),
                .init(id: "sales", text: "", x: 0, width: 0.46, y: 146),
                .init(id: "quantity", text: "", x: 0.54, width: 0.46, y: 146),
                .init(id: "single", text: "", x: 0.38, width: 0.24, y: 176, style: .note),
                .init(id: "joined", text: "", x: 0.15, width: 0.7, y: 238),
                .init(id: "result", text: "", x: 0, width: 1, y: 272, style: .note),
                .init(id: "order", text: "", x: 0, width: 0.32, y: 26, lines: 2),
                .init(id: "products", text: "", x: 0.62, width: 0.38, y: 26, lines: 2),
                .init(id: "formulaHead", text: "", x: 0, width: 1, y: 86, style: .label),
                .init(id: "totalHead", text: "", x: 0, width: 0.68, y: 204, style: .label),
                .init(id: "total", text: "", x: 0.7, width: 0.3, y: 204),
                .init(id: "match", text: "", x: 0, width: 1, y: 238, style: .note),
            ] + rows,
            steps: [
                .init(caption: "売上と個数を、別々に合計します。", events: [
                    .together([.link(from: "orders", to: "sales", .request, label: "金額を足す"), .text("sales", "11月 5,000円", .request)]),
                    .together([.link(from: "items", to: "quantity", .request, label: "個数を足す"), .text("quantity", "11月 4個", .request)]),
                    .text("single", "どちらも1行", .request),
                ]),
                .init(caption: "合計した後なら、つないでも行は増えません。", events: [
                    .together([
                        .link(from: "sales", to: "joined", .response), .link(from: "quantity", to: "joined", .response),
                        .text("joined", "11月 5,000円 4個", .response),
                    ]),
                    .text("result", "1行と1行を月でつなぐので、5,000円は1回だけ", .response),
                ]),
                .init(caption: "商品別の売上は、明細の金額で計算します。", events: [
                    .text("title", "商品ごとの売上を出したい"), .text("orderHead", ""), .text("itemHead", ""), .text("orders", ""), .text("items", ""),
                    .text("order", "注文1001\n3,000円"), .text("products", "本はいくら？\nペンはいくら？"),
                    .link(from: "order", to: "products", .failure, label: "分けられない", isBlocked: true),
                    .together([.text("formulaHead", "明細には、商品ごとの個数と単価がある")] + formulas),
                ] + multiplied + [
                    .together([.text("totalHead", "3つの商品の合計"), .text("total", "5,000円", .response)]),
                    .text("match", "商品で分けても、11月の売上と合う", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let additive: RegionDiagram = {
        let months: [[(user: String, amount: String)]] = [
            [("利用者42", "2,000円"), ("利用者15", "1,000円"), ("利用者15", "3,000円")],
            [("利用者42", "3,000円"), ("利用者77", "2,000円")],
        ]
        let cells: [BlockDiagram.Block] = months.indices.flatMap { month in
            months[month].indices.flatMap { row -> [BlockDiagram.Block] in
                let x = 0.52 * Double(month), y = 46 + CGFloat(row) * 30
                return [
                    .init(id: "user\(month)\(row)", text: months[month][row].user, x: x + 0.015, width: 0.225, y: y),
                    .init(id: "amount\(month)\(row)", text: months[month][row].amount, x: x + 0.25, width: 0.215, y: y),
                ]
            }
        }
        func total(_ text: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.link(from: "month0", to: "total", tone), .link(from: "month1", to: "total", tone), .text("total", text, tone)])
        }
        return RegionDiagram(
            regions: [
                .init(title: "10月の注文", x: 0, width: 0.48, y: 22, height: 118),
                .init(title: "11月の注文（返品を除く）", x: 0.52, width: 0.48, y: 22, height: 118),
            ],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "title", text: "2か月の売上を出す", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "month0", text: "", x: 0.02, width: 0.44, y: 150),
                    .init(id: "month1", text: "", x: 0.54, width: 0.44, y: 150),
                    .init(id: "total", text: "", x: 0.15, width: 0.7, y: 210),
                    .init(id: "reason", text: "", x: 0, width: 1, y: 246, style: .note, lines: 2),
                ] + cells,
                steps: [
                    .init(caption: "売上は、月の値を足せます。", events: [
                        .together([.mark(["amount00", "amount01", "amount02"], .request), .text("month0", "6,000円", .request)]),
                        .together([.mark(["amount10", "amount11"], .request), .text("month1", "5,000円", .request)]),
                        total("6,000＋5,000＝11,000円", .response),
                        .text("reason", "1件の注文は、1つの月にだけ入る\n→ 足しても、同じ注文を2回数えない", .response),
                    ]),
                    .init(caption: "利用者数は、月の値を足せません。", events: [
                        .text("title", "2か月の利用者数（重複を除いた人数）を出す"),
                        .together([.mark(["user00", "user01", "user02"], .request), .text("month0", "15、42 → 2人", .request)]),
                        .together([.mark(["user10", "user11"], .request), .text("month1", "42、77 → 2人", .request)]),
                        total("2人＋2人＝4人", .failure),
                        .together([.mark(["user00", "user10"], .failure), .text("reason", "利用者42は、どちらの月でも買っている\n→ 同じ人を2回数えた", .failure)]),
                    ], startsNewPage: true),
                    .init(caption: "人数は、元の行から数え直します。", events: [
                        .text("title", "2か月の注文の行に戻って、数え直す"),
                        .together([.mark(["user00", "user01"], .response), .mark(["user02"], .waiting), .text("month0", "15、42", .response)]),
                        .together([.mark(["user11"], .response), .mark(["user10"], .waiting), .text("month1", "77（42は重複）", .response)]),
                        total("15、42、77 → 3人", .response),
                        .text("reason", "月の人数だけを保存していると\n2か月や1年の人数は出せない", .note),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let consumers: BlockDiagram = {
        let names: [String] = ["BI\n表やグラフで見る", "アプリ\n管理画面", "AI\n質問に答える"]
        func answer(_ value: String, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            names.indices.map { .text("user\($0)", names[$0] + "\n" + value, tone) }
        }
        func ask(_ tone: DiagramTone) -> [BlockDiagram.Event] {
            names.indices.map { .link(from: "user\($0)", to: "layer", tone) }
        }
        let users: [BlockDiagram.Block] = names.indices.map {
            .init(id: "user\($0)", text: names[$0], x: 0, width: 0.34, y: 24 + CGFloat($0) * 62, lines: 3)
        }
        return BlockDiagram(
            blocks: users + [
                .init(id: "title", text: "3か所から「11月の売上」を問い合わせる", x: 0, width: 1, y: 0, style: .label),
                .init(id: "old", text: "", x: 0, width: 0.6, y: 220, lines: 2),
                .init(id: "once", text: "", x: 0.43, width: 0.29, y: 60, style: .note, lines: 2),
                .init(id: "layer", text: "セマンティック\nレイヤー\n注文日で数え\n返品を除く", x: 0.43, width: 0.29, y: 108, lines: 4),
                .init(id: "database", text: "データ\nベース\n注文の\nテーブル", x: 0.82, width: 0.18, y: 24, lines: 16),
                .init(id: "result", text: "", x: 0, width: 1, y: 270, style: .note),
            ],
            steps: [
                .init(caption: "どこから問い合わせても、同じ定義で数えます。", events: [
                    .together(ask(.request) + [.mark(["layer"], .request)]),
                    .together([.link(from: "layer", to: "database", .request, label: "SQL"), .mark(["database"], .request)]),
                    .together(answer("5,000円", .response)),
                ]),
                .init(caption: "定義を直すと、3つとも変わります。", events: [
                    .together([.text("layer", "セマンティック\nレイヤー\n出荷日で数え\n返品を除く", .note), .text("once", "直すのは\nここだけ")]),
                    .together(ask(.note)),
                    .link(from: "layer", to: "database", .note, label: "SQL"),
                    .together(answer("3,000円", .note)),
                ]),
                .init(caption: "独自のSQLを使う画面は、変わりません。", events: [
                    .text("old", "前からある画面（独自のSQL）", .waiting),
                    .together([.link(from: "old", to: "database", .failure), .text("old", "前からある画面（独自のSQL）\n5,000円のまま", .failure)]),
                    .text("result", "セマンティックレイヤーを通らないSQLは、そのまま", .failure),
                ]),
            ]
        )
    }()

    private static let assistant = SequenceDiagram(
        participants: ["AIのモデル\n質問を読む", "問い合わせ先\n数字を返す"],
        steps: [
            .init(caption: "AIは数え方が分からないまま、SQLを書きます。", events: [
                .marker("列の名前だけを渡す場合の例"),
                .message(from: 1, to: 0, "ordersの列の名前", detail: "amount、status、\nordered_at", tone: .request),
                .note(at: 0, "「11月の売上は？」\n返品を除くかは、書かれていない\n→ 推測で決める", tone: .waiting),
                .message(from: 0, to: 1, "SUM(amount)", detail: "11月の注文を、すべて足す", tone: .request),
                .message(from: 1, to: 0, "7,000円", detail: "返品の2,000円を含む", tone: .failure),
            ]),
            .init(caption: "AIが選ぶのは、指標の名前と期間です。", events: [
                .marker("指標の定義を渡す場合の例"),
                .message(from: 1, to: 0, "使える指標の一覧", detail: "売上：返品を除き\n注文日で数える", tone: .request),
                .note(at: 0, "「11月の売上は？」\n→ 指標「売上」を選ぶ", tone: .note),
                .message(from: 0, to: 1, "売上、11月", tone: .request),
                .note(at: 1, "セマンティックレイヤーが\n定義からSQLを作る"),
                .message(from: 1, to: 0, "5,000円", tone: .response),
            ], startsNewPage: true),
            .init(caption: "数え方と期間も、答えに付けます。", events: [
                .note(at: 0, "「11月1日〜30日の売上は、5,000円です\n（返品を除き、注文日で数えた値）」", tone: .response),
                .note(at: 0, "指標や期間を選び間違えたとき、人が気付ける"),
            ]),
        ]
    )

    private static let choose: BlockDiagram = {
        func ask(_ target: String) -> [BlockDiagram.Event] {
            [.text("target", target), .together([.link(from: "target", to: "first", .request), .mark(["target", "first"], .request)])]
        }
        func answer(_ from: String, _ to: String, _ label: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.link(from: from, to: to, tone, label: label), .mark([to], tone)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "target", text: "", x: 0, width: 1, y: 0),
                .init(id: "first", text: "同じ指標を\n2か所以上で計算する？", x: 0, width: 0.46, y: 60, lines: 2),
                .init(id: "second", text: "使う切り口は\n決まっている？", x: 0, width: 0.46, y: 138, lines: 2),
                .init(id: "third", text: "使う道具は\nBI 1つだけ？", x: 0, width: 0.46, y: 216, lines: 2),
                .init(id: "query", text: "その画面のSQL", x: 0.64, width: 0.36, y: 67),
                .init(id: "view", text: "ビューか\n集計済みのテーブル", x: 0.64, width: 0.36, y: 138, lines: 2),
                .init(id: "bi", text: "そのBIの中の\n指標の定義", x: 0.64, width: 0.36, y: 216, lines: 2),
                .init(id: "layer", text: "セマンティック\nレイヤー", x: 0, width: 0.46, y: 294, lines: 2),
                .init(id: "reason", text: "", x: 0.5, width: 0.5, y: 287, style: .note, lines: 3),
            ],
            steps: [
                .init(caption: "使う場所が1つなら、画面のSQLで足ります。", events: ask("社内の画面1つに、月ごとの売上を出す") + [
                    answer("first", "query", "いいえ", .response),
                    .text("reason", "計算が1か所なら\n食い違わない", .response),
                ], startsNewPage: true),
                .init(caption: "切り口が決まっていれば、ビューで足ります。", events: ask("2つの画面に、月ごとの売上を出す") + [
                    answer("first", "second", "はい", .request),
                    answer("second", "view", "はい", .response),
                    .text("reason", "ビュー＝名前を付けたSQL\n集計済みのテーブル\n＝計算結果を保存したもの", .response),
                ], startsNewPage: true),
                .init(caption: "BIが1つなら、そのBIの中で定義します。", events: ask("BIで、月・地域・商品を組み合わせて見る") + [
                    answer("first", "second", "はい", .request),
                    answer("second", "third", "いいえ", .request),
                    answer("third", "bi", "はい", .response),
                    .text("reason", "指標と切り口を\n定義できるBIもある", .response),
                ], startsNewPage: true),
                .init(caption: "複数の道具で使うなら、定義をBIの外に置きます。", events: ask("BI・管理画面・AIで、切り口を変えて使う") + [
                    answer("first", "second", "はい", .request),
                    answer("second", "third", "いいえ", .request),
                    answer("third", "layer", "いいえ", .response),
                    .text("reason", "どの道具からも\n同じ定義を使える", .response),
                ], startsNewPage: true),
            ]
        )
    }()
}
