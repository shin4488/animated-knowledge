import KnowledgeUI
import SwiftUI

/// ELTとdbt の記事に差し込むアニメーション。金額・行数・時間は、dbt が作る SQL と同じ内容の SQL を PostgreSQL 16 で動かして確かめた値
enum DBTScenes {
    static let all: [KnowledgeScene] = [
        why.scene(id: "dbt-why"),
        etlELT.scene(id: "dbt-etl-elt"),
        model.scene(id: "dbt-model"),
        order.scene(id: "dbt-order"),
        layers.scene(id: "dbt-layers"),
        test.scene(id: "dbt-test"),
        materialize.scene(id: "dbt-materialize"),
        late.scene(id: "dbt-late"),
        review.scene(id: "dbt-ci"),
        choose.scene(id: "dbt-choose"),
    ]

    private static let why = RegionDiagram(
        regions: [
            .init(title: "元のテーブル orders：11月の注文", x: 0, width: 1, y: 0, height: 70),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "row0", text: "1001\n3,000円", x: 0.02, width: 0.31, y: 24, lines: 2),
                .init(id: "row1", text: "1002\n2,000円", x: 0.345, width: 0.31, y: 24, lines: 2),
                .init(id: "row2", text: "1003 返品\n2,000円", x: 0.67, width: 0.31, y: 24, lines: 2),
                // テーブルの枠の下端から出る矢印の始点
                .init(id: "ordersLeft", text: "", x: 0, width: 0.46, y: 43),
                .init(id: "ordersRight", text: "", x: 0.54, width: 0.46, y: 43),
                .init(id: "ordersCenter", text: "", x: 0.2, width: 0.6, y: 43),
                .init(id: "sales", text: "", x: 0.2, width: 0.6, y: 124, lines: 2),
                .init(id: "boss", text: "経営者の画面", x: 0, width: 0.46, y: 212, lines: 2),
                .init(id: "shop", text: "店長の画面", x: 0.54, width: 0.46, y: 212, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 262, style: .note),
            ],
            steps: [
                .init(caption: "画面ごとに、元のテーブルから売上を計算しています。", events: [
                    .together([
                        .link(from: "ordersLeft", to: "boss", .request, label: "すべての行を足す"), .text("boss", "経営者の画面\n7,000円", .request),
                    ]),
                    .together([
                        .link(from: "ordersRight", to: "shop", .request, label: "返品を除いて足す"), .text("shop", "店長の画面\n5,000円", .request),
                    ]),
                    .text("result", "同じ11月の売上なのに、数字が違う", .failure),
                ]),
                .init(caption: "共通のテーブルを作るSQLに、計算を1回だけ書きます。", events: [
                    .mark(["row2"], .waiting),
                    .together([
                        .link(from: "ordersCenter", to: "sales", .request, label: "返品を除いて足す"),
                        .text("sales", "monthly_sales\n11月 5,000円", .response),
                    ]),
                    .text("result", "monthly_sales＝月ごとの売上を計算して入れるテーブル", .response),
                ], startsNewPage: true),
                .init(caption: "どちらの画面も、同じ数字になります。", events: [
                    .together([
                        .link(from: "sales", to: "boss", .response), .link(from: "sales", to: "shop", .response),
                        .text("boss", "経営者の画面\n5,000円", .response), .text("shop", "店長の画面\n5,000円", .response),
                    ]),
                    .text("result", "計算の条件を変えるときも、直すのは1か所", .response),
                ]),
            ]
        )
    )

    private static let etlELT = RegionDiagram(
        regions: [
            .init(title: "本番のDB", x: 0, width: 1, y: 22, height: 58),
            .init(title: "変換用のサーバー", x: 0, width: 1, y: 128, height: 72, steps: 0 ... 1),
            .init(title: "分析用のDB", x: 0, width: 1, y: 248, height: 58, steps: 0 ... 1),
            .init(title: "分析用のDB", x: 0, width: 1, y: 128, height: 170, steps: 2 ... 3),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "ETL：集計した結果だけを入れる例", x: 0, width: 1, y: 0, style: .label),
                .init(id: "orders", text: "orders 注文", x: 0.03, width: 0.45, y: 46),
                .init(id: "items", text: "order_items 明細", x: 0.52, width: 0.45, y: 46),
                .init(id: "transform", text: "", x: 0.1, width: 0.8, y: 152, lines: 2),
                .init(id: "total", text: "", x: 0.1, width: 0.8, y: 272),
                // 枠の端どうしを矢印で結ぶ
                .init(id: "sourceEdge", text: "", x: 0.4, width: 0.2, y: 54),
                .init(id: "middleTop", text: "", x: 0.4, width: 0.2, y: 129),
                .init(id: "middleBottom", text: "", x: 0.4, width: 0.2, y: 174),
                .init(id: "targetTop", text: "", x: 0.4, width: 0.2, y: 249),
                .init(id: "etlResult", text: "", x: 0, width: 1, y: 314, style: .note, lines: 2),
                .init(id: "rawOrders", text: "", x: 0.03, width: 0.45, y: 152),
                .init(id: "rawItems", text: "", x: 0.52, width: 0.45, y: 152),
                // 注文から、斜め下の商品ごとのテーブルへ向かう矢印の始点
                .init(id: "rawOrdersRight", text: "", x: 0.28, width: 0.26, y: 152),
                .init(id: "monthly", text: "", x: 0.03, width: 0.45, y: 236, lines: 3),
                .init(id: "product", text: "", x: 0.52, width: 0.45, y: 236, lines: 3),
                .init(id: "eltResult", text: "", x: 0, width: 1, y: 306, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "ETLは、変換してから入れます。", events: [
                    .together([
                        .link(from: "sourceEdge", to: "middleTop", .request, label: "E 取り出す（Extract）"),
                        .text("transform", "T 変換する（Transform）\n返品を除き、月ごとに足す", .request),
                    ]),
                    .together([
                        .link(from: "middleBottom", to: "targetTop", .request, label: "L 入れる（Load）"),
                        .text("total", "11月の売上 5,000円", .request),
                    ]),
                ]),
                .init(caption: "入れていない明細は、後から集計できません。", events: [
                    .text("etlResult", "商品ごとの売上も見たい\n→ 月の合計からは、分けられない", .failure),
                    .together([
                        .mark(["orders", "items", "transform"], .failure),
                        .text("etlResult", "変換を書き直して\n本番のDBから、もう一度取り出す", .failure),
                    ]),
                ]),
                .init(caption: "ELTは、先にそのまま入れます。", events: [
                    .text("title", "ELT：分析用のDBに入れてから、変換する"),
                    .together([
                        .link(from: "sourceEdge", to: "middleTop", .request, label: "E 取り出して、L 入れる"),
                        .text("rawOrders", "orders 注文", .request), .text("rawItems", "order_items 明細", .request),
                    ]),
                    .together([
                        .link(from: "rawOrders", to: "monthly", .request, label: "T SQLで変換"),
                        .text("monthly", "月ごとの売上\n11月 5,000円", .request),
                    ]),
                ], startsNewPage: true),
                .init(caption: "別の集計も、SQLを足すだけで作れます。", events: [
                    .together([
                        .link(from: "rawOrdersRight", to: "product", .response), .link(from: "rawItems", to: "product", .response, label: "商品ごとに足す"),
                        .text("product", "本 2,000円\n靴 2,000円\nペン 1,000円", .response),
                    ]),
                    .text("eltResult", "元の行が、分析用のDBに残っている\n→ 本番のDBから取り出し直さなくてよい", .response),
                ]),
            ]
        )
    )

    private static let model: RegionDiagram = {
        let sql: String = [
            "SELECT order_month,", "  sum(amount) AS sales", "FROM {{ ref('fct_orders') }}", "WHERE NOT is_returned", "GROUP BY order_month",
        ].joined(separator: "\n")
        return RegionDiagram(
            regions: [
                .init(title: "分析用のDB", x: 0, width: 1, y: 286, height: 72, tones: [2: .response]),
            ],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "name", text: "書くファイル：monthly_sales.sql", x: 0, width: 0.66, y: 0, style: .label),
                    .init(id: "file", text: sql, x: 0, width: 0.66, y: 24, lines: 5, alignment: .leading),
                    .init(id: "nameNote", text: "", x: 0.69, width: 0.31, y: 0, style: .note, lines: 3),
                    .init(id: "refNote", text: "", x: 0.69, width: 0.31, y: 60, style: .note, lines: 3),
                    .init(id: "dbt", text: "", x: 0, width: 0.66, y: 140, lines: 2),
                    .init(id: "sql", text: "", x: 0, width: 0.8, y: 212, lines: 2, alignment: .leading),
                    .init(id: "note", text: "", x: 0.69, width: 0.31, y: 122, style: .note, lines: 5),
                    // 縦にまっすぐな矢印の両端
                    .init(id: "sqlEdge", text: "", x: 0, width: 0.66, y: 212, lines: 2),
                    .init(id: "databaseEdge", text: "", x: 0, width: 0.66, y: 287),
                    .init(id: "source", text: "fct_orders\n注文のテーブル", x: 0.03, width: 0.34, y: 312, lines: 2),
                    .init(id: "result", text: "", x: 0.56, width: 0.41, y: 312, lines: 2),
                ],
                steps: [
                    .init(caption: "書くのは、SELECT文だけです。", events: [
                        .mark(["file"], .request),
                        .text("nameNote", "ファイルの名前が\nテーブルの\n名前になる"),
                        .text("refNote", "ref()は、別の\nファイルで作る\nテーブルを指す"),
                    ]),
                    .init(caption: "dbtが、テーブルを作るSQLに変えます。", events: [
                        .together([.link(from: "file", to: "dbt", .request), .text("dbt", "dbt\nSQLを組み立てて送るツール", .note)]),
                        .together([.link(from: "dbt", to: "sqlEdge", .note), .text("sql", "CREATE TABLE dw.monthly_sales AS\nSELECT … FROM dw.fct_orders …", .note)]),
                        .text("note", "ref()は、実際の\n名前に変わる\n（dw＝\nテーブルを入れる\n区切りの名前）"),
                    ]),
                    .init(caption: "計算するのは、分析用のデータベースです。", events: [
                        .link(from: "sqlEdge", to: "databaseEdge", .note, label: "SQLを送る"),
                        .together([
                            .link(from: "source", to: "result", .response, label: "計算する"),
                            .text("result", "monthly_sales\n11月 5,000円", .response),
                        ]),
                        .text("note", "注文の行は\nデータベースの\n外に出ない", .response),
                    ]),
                ]
            )
        )
    }()

    private static let order = BlockDiagram(
        blocks: [
            .init(id: "title", text: "ファイルの名前の順に作ると", x: 0, width: 1, y: 0, style: .label),
            .init(id: "orders", text: "", x: 0, width: 0.46, y: 24, lines: 2),
            .init(id: "users", text: "", x: 0.54, width: 0.46, y: 24, lines: 2),
            .init(id: "fact", text: "fct_orders", x: 0.17, width: 0.66, y: 116, lines: 3),
            .init(id: "sales", text: "", x: 0.17, width: 0.66, y: 218, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 268, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "使うテーブルがまだないと、作れません。", events: [
                .text("fact", "fct_orders\n1番目に作る", .request),
                .together([.link(from: "fact", to: "orders", .failure, isBlocked: true), .text("orders", "stg_orders\nまだない", .waiting)]),
                .text("result", "エラー：使うテーブルがない（PostgreSQLの例）\nrelation \"dw.stg_orders\" does not exist", .failure),
            ]),
            .init(caption: "ref()は、使うテーブルとのつながりを表します。", events: [
                .text("title", "SQLに書いた ref() を集めると"), .text("orders", "stg_orders\n整えた注文"), .text("users", "stg_users\n整えた利用者"),
                .text("fact", "fct_orders"), .text("sales", "monthly_sales"),
                .together([
                    .link(from: "orders", to: "fact", .request), .link(from: "users", to: "fact", .request),
                    .text("fact", "fct_orders\nref('stg_orders')\nref('stg_users')", .request),
                ]),
                .together([.link(from: "fact", to: "sales", .request), .text("sales", "monthly_sales\nref('fct_orders')", .request)]),
                .text("result", "矢印の向き＝使われるテーブルから、使うテーブルへ", .request),
            ], startsNewPage: true),
            .init(caption: "使われるテーブルから、順に作ります。", events: [
                .together([.text("orders", "stg_orders\n1番目", .response), .text("users", "stg_users\n1番目", .response)]),
                .text("result", "つながりのない2つのテーブルは、同時に作れる", .response),
                .text("fact", "fct_orders\n2番目", .response),
                .text("sales", "monthly_sales\n3番目", .response),
            ]),
            .init(caption: "数字がおかしいときは、つながりを逆にたどります。", events: [
                .text("title", "11月の売上は、5,000円のはず"), .text("orders", "stg_orders"), .text("users", "stg_users"),
                .text("fact", "fct_orders"), .text("sales", "monthly_sales"),
                .text("sales", "monthly_sales\n11月 8,000円", .failure),
                .together([.link(from: "sales", to: "fact", .failure), .text("fact", "fct_orders\n1001が2行ある", .failure)]),
                .together([.link(from: "fact", to: "orders", .failure), .text("orders", "stg_orders\n1001が2行ある", .failure)]),
                .text("result", "誤りが最初に出たテーブルから直す\nこのつながりを、リネージ（データの系統）と呼ぶ"),
            ], startsNewPage: true),
        ]
    )

    private static let layers = RegionDiagram(
        regions: [
            .init(title: "写したままのテーブル", x: 0, width: 1, y: 0, height: 114),
            .init(title: "staging＝元のテーブルごとに、1回だけ整える段階", x: 0, width: 1, y: 140, height: 84),
            .init(title: "marts＝使う形にまとめる段階", x: 0, width: 1, y: 264, height: 70),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "utc", text: "", x: 0.03, width: 0.94, y: 24, style: .note),
                .init(id: "orders", text: "orders", x: 0.03, width: 0.5, y: 54, lines: 3),
                .init(id: "users", text: "users 利用者", x: 0.57, width: 0.4, y: 54, lines: 3),
                .init(id: "stagedOrders", text: "", x: 0.03, width: 0.5, y: 164, lines: 3),
                .init(id: "stagedUsers", text: "", x: 0.57, width: 0.4, y: 164, lines: 3),
                .init(id: "fact", text: "", x: 0.03, width: 0.37, y: 288, lines: 2),
                .init(id: "sales", text: "", x: 0.56, width: 0.41, y: 288, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 342, style: .note, lines: 2),
                // 枠の端どうしを結ぶ矢印の両端
                .init(id: "ordersEdge", text: "", x: 0.03, width: 0.5, y: 87),
                .init(id: "usersEdge", text: "", x: 0.57, width: 0.4, y: 87),
                .init(id: "stagedOrdersEdge", text: "", x: 0.03, width: 0.5, y: 141),
                .init(id: "stagedUsersEdge", text: "", x: 0.57, width: 0.4, y: 141),
                .init(id: "stagingEdge", text: "", x: 0.3, width: 0.4, y: 197),
                .init(id: "martsEdge", text: "", x: 0.3, width: 0.4, y: 265),
            ],
            steps: [
                .init(caption: "写したテーブルは、アプリに合わせた形です。", events: [
                    .text("orders", "orders\nid=1004\n11月30日 15:30 UTC", .request),
                    .text("utc", "UTC＝世界共通の時刻。日本では12月1日 0:30"),
                ]),
                .init(caption: "名前や日付を、ここでそろえます。", events: [
                    .together([
                        .link(from: "ordersEdge", to: "stagedOrdersEdge", .response),
                        .text("stagedOrders", "stg_orders\norder_id=1004\n12月の注文", .response),
                    ]),
                    .together([
                        .link(from: "usersEdge", to: "stagedUsersEdge", .response),
                        .text("stagedUsers", "stg_users\n同じように整える", .response),
                    ]),
                ]),
                .init(caption: "整えたテーブルをつなぎ、足し合わせます。", events: [
                    .together([.link(from: "stagingEdge", to: "martsEdge", .response, label: "注文に利用者をつなぐ（JOIN）"), .text("fact", "fct_orders\n1行＝1注文", .response)]),
                    .together([.link(from: "fact", to: "sales", .response, label: "足す"), .text("sales", "monthly_sales\n1行＝1か月", .response)]),
                    .text("result", "fct＝fact（事実）。起きたことを1行ずつ持つテーブル"),
                ]),
                .init(caption: "元の列の名前が変わっても、直すのは1か所です。", events: [
                    .text("orders", "orders\namount の名前が\ntotal に変わった", .note),
                    .text("stagedOrders", "stg_orders を直す\ntotal AS amount", .note),
                    .together([.text("fact", "fct_orders\nそのまま", .response), .text("sales", "monthly_sales\nそのまま", .response)]),
                    .text("result", "元の列の名前を使うのは、stg_orders だけ\n→ その先のSQLは、書き直さなくてよい", .response),
                ]),
            ]
        )
    )

    private static let test: RegionDiagram = {
        let duplicate = "1001\n3,000円"
        let testText = "uniqueのテスト\norder_idが同じ行を探す"
        return RegionDiagram(
            regions: [
                .init(title: "fct_orders（1行＝1注文）", x: 0, width: 1, y: 22, height: 70),
            ],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "title", text: "テストに合格するとき", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "row0", text: "1001\n3,000円", x: 0.02, width: 0.23, y: 46, lines: 2),
                    .init(id: "row1", text: "1002\n2,000円", x: 0.263, width: 0.23, y: 46, lines: 2),
                    .init(id: "row2", text: "1003 返品\n2,000円", x: 0.506, width: 0.23, y: 46, lines: 2),
                    .init(id: "row3", text: "", x: 0.75, width: 0.23, y: 46, lines: 2),
                    // テーブルの枠の下端から出る矢印の始点
                    .init(id: "factEdge", text: "", x: 0, width: 0.58, y: 65),
                    .init(id: "test", text: "", x: 0, width: 0.58, y: 128, lines: 2),
                    .init(id: "found", text: "", x: 0.62, width: 0.38, y: 128, style: .note, lines: 2),
                    .init(id: "sales", text: "", x: 0, width: 0.58, y: 212, lines: 2),
                    .init(id: "screen", text: "", x: 0.72, width: 0.28, y: 212, lines: 2),
                    .init(id: "result", text: "", x: 0, width: 1, y: 262, style: .note, lines: 2),
                ],
                steps: [
                    .init(caption: "テストは、あってはいけない行を探します。", events: [
                        .together([.link(from: "factEdge", to: "test", .request), .text("test", testText, .request)]),
                        .text("found", "見つかったのは0行\n→ 合格", .response),
                        .together([.link(from: "test", to: "sales", .response, label: "次のテーブルを作る"), .text("sales", "monthly_sales\n11月 5,000円", .response)]),
                        .together([.link(from: "sales", to: "screen", .response), .text("screen", "画面\n5,000円", .response)]),
                    ]),
                    .init(caption: "テストがないと、誤った数字が画面に出ます。", events: [
                        .text("title", "テストがないとき"), .text("sales", "monthly_sales\n11月 5,000円"), .text("screen", "画面\n5,000円"),
                        .text("row3", duplicate, .failure),
                        .text("found", "写し直しなどで\n同じ注文が重なった", .failure),
                        .together([.link(from: "factEdge", to: "sales", .failure, label: "次のテーブルを作る"), .text("sales", "monthly_sales\n11月 8,000円", .failure)]),
                        .together([.link(from: "sales", to: "screen", .failure), .text("screen", "画面\n8,000円", .failure)]),
                    ], startsNewPage: true),
                    .init(caption: "テストに失敗すると、その先のテーブルは作られません。", events: [
                        .text("title", "テストがあるとき"), .text("row3", duplicate), .text("sales", "monthly_sales\n11月 5,000円"),
                        .text("screen", "画面\n5,000円"),
                        .together([.link(from: "factEdge", to: "test", .request), .text("test", testText, .request)]),
                        .together([.mark(["row0", "row3"], .failure), .text("found", "1001が2行ある\n→ 失敗", .failure)]),
                        .together([.link(from: "test", to: "sales", .failure, isBlocked: true), .text("sales", "monthly_salesは作らず\n前回の5,000円を残す", .waiting)]),
                        .text("result", "画面は、前回の5,000円のまま\n→ 重なった行を直してから、作り直す", .response),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let materialize = BlockDiagram(
        blocks: [
            .init(id: "title", text: "注文のテーブルを最新にするときに、処理する行の数", x: 0, width: 1, y: 0, style: .label),
            .init(id: "viewName", text: "", x: 0, width: 1, y: 28, style: .label),
            .init(id: "viewRows", text: "", x: 0, width: 1, y: 52, style: .label),
            .init(id: "tableName", text: "", x: 0, width: 1, y: 88, style: .label),
            .init(id: "tableBar", text: "", x: 0, width: 0.7, y: 112),
            .init(id: "tableTime", text: "", x: 0.72, width: 0.28, y: 112, style: .label),
            .init(id: "incrementalName", text: "", x: 0, width: 1, y: 148, style: .label),
            // 1万行は201万行の0.5%だが、見えるように少し太くする
            .init(id: "incrementalBar", text: "", x: 0, width: 0.012, y: 172),
            .init(id: "incrementalRows", text: "", x: 0.03, width: 0.2, y: 172, style: .label),
            .init(id: "incrementalTime", text: "", x: 0.72, width: 0.28, y: 172, style: .label),
            .init(id: "result", text: "", x: 0, width: 1, y: 208, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "ビューは、読むたびに計算します。", events: [
                .text("viewName", "ビュー（view）：SELECT文だけを保存する", .note),
                .text("viewRows", "0行（作るときは、計算しない）"),
                .text("result", "画面を開くたびに、元の行から計算する\n→ 行が多いと、画面が遅くなる", .note),
            ]),
            .init(caption: "テーブルは、毎回すべての行から作り直します。", events: [
                .text("tableName", "テーブル（table）：計算した結果を保存する", .request),
                .together([.text("tableBar", "201万行", .request), .text("tableTime", "約1.8秒")]),
                .text("result", "画面は、計算済みの結果を読む\n→ 行が増えるほど、作る時間が延びる", .request),
            ]),
            .init(caption: "増分は、新しい行だけを足します。", events: [
                .text("incrementalName", "増分（incremental）：前回のテーブルに足す", .response),
                .together([.text("incrementalBar", " ", .response), .text("incrementalRows", "1万行"), .text("incrementalTime", "約0.02秒")]),
                .text("result", "200万行のテーブルに、1万行が届いた例\n（1台のPCのPostgreSQL 16で測った時間）", .response),
            ]),
        ]
    )

    private static let late = RegionDiagram(
        regions: [
            .init(title: "stg_orders：整えた注文", x: 0, width: 1, y: 0, height: 70),
            .init(title: "fct_orders：前回までに作ったテーブル", x: 0, width: 1, y: 212, height: 68, isTitleAtBottom: true),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "source0", text: "1001〜1003", x: 0.02, width: 0.305, y: 24, lines: 2),
                .init(id: "source1", text: "1004\n12/1 0:30", x: 0.345, width: 0.305, y: 24, lines: 2),
                .init(id: "source2", text: "", x: 0.67, width: 0.31, y: 24, lines: 2),
                .init(id: "filter", text: "", x: 0, width: 1, y: 126, lines: 2),
                .init(id: "target0", text: "1001〜1003", x: 0.02, width: 0.305, y: 218, lines: 2),
                .init(id: "target1", text: "1004\n12/1 0:30", x: 0.345, width: 0.305, y: 218, lines: 2),
                .init(id: "target2", text: "", x: 0.67, width: 0.31, y: 218, lines: 2),
                .init(id: "sales", text: "11月の売上：5,000円", x: 0, width: 1, y: 288),
                .init(id: "result", text: "", x: 0, width: 1, y: 322, style: .note, lines: 2),
                // 条件の四角のうち、それぞれの列の真上と真下に当たる部分
                .init(id: "filter1", text: "", x: 0.345, width: 0.305, y: 126, lines: 2),
                .init(id: "filter2", text: "", x: 0.67, width: 0.31, y: 126, lines: 2),
            ],
            steps: [
                .init(caption: "前回までの注文より新しい注文だけを足します。", events: [
                    .mark(["target1"], .request),
                    .together([
                        .link(from: "target1", to: "filter1", .request, label: "最も新しい時刻"),
                        .text("filter", "足す条件：注文した時刻が\n12/1 0:30 より後", .request),
                    ]),
                ]),
                .init(caption: "遅れて届いた注文は、条件から外れます。", events: [
                    .text("source2", "1005\n11/30 20:00", .note),
                    .text("result", "店の通信が切れていて\n1005（1,000円）が、12/2に届いた"),
                    .link(from: "source2", to: "filter2", .failure, label: "対象外", isBlocked: true),
                    .text("sales", "11月の売上：5,000円（正しくは6,000円）", .failure),
                ]),
                .init(caption: "3日さかのぼると、遅れた注文も入ります。", events: [
                    .text("source2", "1005\n11/30 20:00"),
                    .text("filter", "足す条件：注文した時刻が\n11/28 0:30 以降（3日さかのぼる）", .response),
                    .together([.link(from: "source1", to: "filter1", .response), .link(from: "source2", to: "filter2", .response)]),
                    .together([
                        .link(from: "filter1", to: "target1", .response, label: "置き換え"), .link(from: "filter2", to: "target2", .response, label: "追加"),
                        .text("target1", "1004\n12/1 0:30", .response), .text("target2", "1005\n11/30 20:00", .response),
                    ]),
                    .text("sales", "11月の売上：6,000円", .response),
                    .text("result", "同じ order_id の行は、置き換える\n→ さかのぼっても、2回は足されない", .response),
                ], startsNewPage: true),
                .init(caption: "3日を超えて遅れた注文は、また抜けます。", events: [
                    .text("source0", "1001〜1004"), .text("target0", "1001〜1004"),
                    .text("source1", "新しい注文\n12/4 9:00"), .text("target1", "新しい注文\n12/4 9:00"),
                    .text("filter", "足す条件：注文した時刻が\n12/1 9:00 以降（3日さかのぼる）", .request),
                    .text("source2", "1005\n11/30 20:00", .note),
                    .text("result", "1005が、12/6に届いた場合"),
                    .together([
                        .link(from: "source2", to: "filter2", .failure, label: "対象外", isBlocked: true),
                        .text("sales", "11月の売上：5,000円（正しくは6,000円）", .failure),
                    ]),
                    .text("result", "3日を超えて遅れた1005は、入らない\n→ ときどき、すべての行から作り直して拾う"),
                ], startsNewPage: true),
            ]
        )
    )

    private static let review: RegionDiagram = {
        let sales = "monthly_sales\n11月 5,000円"
        let passed = "uniqueのテスト：合格\n同じ月の行はない"
        func column(_ prefix: String, x: Double, sales: String, test: String) -> [BlockDiagram.Block] {
            [
                .init(id: prefix + "Sales", text: sales, x: x, width: 0.43, y: 132, lines: 2),
                .init(id: prefix + "Test", text: test, x: x, width: 0.43, y: 178, lines: 2),
                // 変更から枠の上端へ向かう矢印の両端
                .init(id: prefix + "From", text: "", x: x, width: 0.43, y: 24, lines: 2),
                .init(id: prefix + "To", text: "", x: x, width: 0.43, y: 109),
            ]
        }
        return RegionDiagram(
            regions: [
                .init(title: "確認用のテーブル（pr_12）", x: 0, width: 0.485, y: 108, height: 118),
                .init(title: "画面が読むテーブル（dw）", x: 0.515, width: 0.485, y: 108, height: 118),
            ],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "title", text: "プルリクエスト＝変更を取り込む前の、確認の依頼", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "change", text: "変更：monthly_sales.sqlに個数の列を\n足すため、注文に明細のテーブルをつなぐ", x: 0, width: 1, y: 24, lines: 2),
                    .init(id: "result", text: "", x: 0, width: 1, y: 234, style: .note, lines: 2),
                ] + column("pr", x: 0.0275, sales: "", test: "") + column("dw", x: 0.5425, sales: sales, test: passed),
                steps: [
                    .init(caption: "変更したテーブルは、別の場所に作って試します。", events: [
                        .together([
                            .link(from: "prFrom", to: "prTo", .request, label: "dbt buildで作る"),
                            .text("prSales", "monthly_sales\n11月 8,000円", .request), .text("prTest", passed, .request),
                        ]),
                        .text("result", "書き込む場所を、設定で切り替える\n→ 画面が読むテーブルには、書き込まない", .request),
                    ]),
                    .init(caption: "テストに合格しても、数字の差を確かめます。", events: [
                        .together([.mark(["prSales"], .failure), .mark(["dwSales"], .response), .text("result", "8,000円と5,000円で、3,000円の差がある", .failure)]),
                        .text("result", "注文1001（3,000円）には、明細が2つある\n→ つなぐと2行に増え、2回足された", .failure),
                    ]),
                    .init(caption: "直して差がなくなったら、変更を取り込みます。", events: [
                        .text("change", "変更：明細を、注文ごとに1行に\nまとめてから、注文につなぐ"),
                        .together([
                            .link(from: "prFrom", to: "prTo", .request, label: "dbt buildで作る"),
                            .text("prSales", sales, .response), .text("prTest", passed, .response),
                        ]),
                        .together([
                            .link(from: "dwFrom", to: "dwTo", .response, label: "取り込む"),
                            .text("dwSales", "monthly_sales\n個数の列が増えた", .response),
                        ]),
                        .text("result", "取り込んだ後の dbt build で、右のテーブルも変わる\n11月の売上は、5,000円のまま", .response),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let choose: BlockDiagram = {
        func start(_ target: String) -> [BlockDiagram.Event] {
            [.text("target", target), .together([.link(from: "target", to: "first", .request), .mark(["target", "first"], .request)])]
        }
        func answer(_ from: String, _ to: String, _ label: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.link(from: from, to: to, tone, label: label), .mark([to], tone)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "target", text: "", x: 0, width: 1, y: 0),
                .init(id: "first", text: "数秒のうちに\n反映したい？", x: 0, width: 0.48, y: 66, lines: 2),
                .init(id: "second", text: "変換が何段も続き\n順番の管理が要る？", x: 0, width: 0.48, y: 156, lines: 2),
                .init(id: "stream", text: "ストリーム処理\n届くたびに計算", x: 0.65, width: 0.35, y: 66, lines: 2),
                .init(id: "view", text: "ビュー\nSQLを1つ保存", x: 0.65, width: 0.35, y: 156, lines: 2),
                .init(id: "dbt", text: "dbtなど\n変換を管理するツール", x: 0, width: 0.48, y: 246, lines: 2),
                .init(id: "reason", text: "", x: 0.52, width: 0.48, y: 246, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "簡単な集計が1つなら、ビューで足ります。", events: start("注文のテーブルだけで計算する、週ごとの件数") + [
                    answer("first", "second", "いいえ", .request),
                    answer("second", "view", "いいえ", .response),
                    .text("reason", "管理するツールを\n増やさずに済む", .response),
                ], startsNewPage: true),
                .init(caption: "変換が続くなら、まとめて管理します。", events: start("注文・明細・利用者から作る、売上のテーブル") + [
                    answer("first", "second", "いいえ", .request),
                    answer("second", "dbt", "はい", .response),
                    .text("reason", "順番・テスト・変更を\n1か所で管理できる", .response),
                ], startsNewPage: true),
                .init(caption: "すぐに反映したいなら、別の仕組みを使います。", events: start("不正な注文が続いたら、すぐに知らせる") + [
                    answer("first", "stream", "はい", .response),
                    .text("reason", "dbtは、決めた間隔で\nまとめて計算する", .response),
                ], startsNewPage: true),
            ]
        )
    }()
}
