import KnowledgeUI
import SwiftUI

/// OLTPとOLAPの記事に差し込むアニメーション。ページの数と時間は PostgreSQL 16、保存の大きさは自作のファイルで測ったもの
enum OLTPOLAPScenes {
    static let all: [KnowledgeScene] = [
        workload.scene(id: "olap-workload"),
        contention.scene(id: "olap-contention"),
        oldRows.scene(id: "olap-old-rows"),
        summary.scene(id: "olap-summary"),
        replica.scene(id: "olap-replica"),
        layout.scene(id: "olap-layout"),
        size.scene(id: "olap-size"),
        update.scene(id: "olap-update"),
        copy.scene(id: "olap-copy"),
        choose.scene(id: "olap-choose"),
    ]

    /// 名前、量を長さで表す棒、値を横に並べた1行。はじめは何も表示しない
    private static func bar(_ id: String, x: Double, width: Double, y: CGFloat) -> [BlockDiagram.Block] {
        [
            .init(id: "\(id)Name", text: "", x: 0, width: x - 0.01, y: y, style: .label),
            .init(id: "\(id)Bar", text: "", x: x, width: width, y: y),
            .init(id: "\(id)Value", text: "", x: x + width, width: 0.2, y: y, style: .label),
        ]
    }

    private static func showBar(_ id: String, _ name: String, _ value: String, _ tone: DiagramTone) -> BlockDiagram.Event {
        .together([.text("\(id)Name", name), .text("\(id)Bar", " ", tone), .text("\(id)Value", value)])
    }

    private static let workload: BlockDiagram = {
        let pages = (0 ..< 10).map { "page\($0)" }
        let pageBlocks: [BlockDiagram.Block] = pages.indices.map {
            .init(id: pages[$0], text: " ", x: Double($0) * 0.101, width: 0.09, y: 100)
        }
        let readAll: [BlockDiagram.Event] = stride(from: 0, to: pages.count, by: 2).map { .mark(Array(pages[$0 ..< $0 + 2]), .failure) }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "200万件の注文が入った、1つのデータベース", x: 0, width: 1, y: 0, style: .label),
                .init(id: "app", text: "店のアプリ\n注文1001を表示", x: 0, width: 0.47, y: 26, lines: 2),
                .init(id: "report", text: "売上の画面\n12月の売上を合計", x: 0.53, width: 0.47, y: 26, lines: 2),
                .init(id: "table", text: "", x: 0, width: 1, y: 100),
                .init(id: "pageName", text: "注文のテーブル。四角は、読み書きの単位のページ（8KB）\n16,667ページのうち、10ページだけを描いた", x: 0, width: 1, y: 128, style: .label, lines: 2),
                .init(id: "appPages", text: "", x: 0, width: 0.47, y: 176, style: .note, lines: 2),
                .init(id: "reportPages", text: "", x: 0.53, width: 0.47, y: 176, style: .note, lines: 2),
                .init(id: "oltp", text: "", x: 0, width: 0.47, y: 224, style: .note, lines: 2),
                .init(id: "olap", text: "", x: 0.53, width: 0.47, y: 224, style: .note, lines: 2),
            ] + pageBlocks,
            steps: [
                .init(caption: "1件の表示は、少しだけ読めば終わります。", events: [
                    .together([.link(from: "app", to: "page1", .request, label: "1件を探す"), .mark(["page1"], .response)]),
                    .text("appPages", "読んだページ：4\n場所を調べる3＋行の1", .response),
                ]),
                .init(caption: "月の売上を合計するときは、テーブルをすべて読みます。", events: [
                    .link(from: "report", to: "table", .failure, label: "全部を順に読む"),
                ] + readAll + [
                    .text("reportPages", "読んだページ：16,667\n1件の表示の約4,000倍", .failure),
                ]),
                .init(caption: "この2つを、OLTPとOLAPと呼び分けます。", events: [
                    .text("oltp", "OLTP＝日々の処理\n少ない行を、すぐに扱う", .request),
                    .text("olap", "OLAP＝集計・分析\n多くの行を、まとめて扱う", .note),
                ]),
            ]
        )
    }()

    private static let contention: RegionDiagram = {
        let slots = (0 ..< 5).map { "slot\($0)" }
        let slotBlocks: [BlockDiagram.Block] = slots.indices.map {
            .init(id: slots[$0], text: "", x: 0.03 + Double($0) * 0.19, width: 0.18, y: 94)
        }
        let emptySlots: [BlockDiagram.Event] = slots.map { .text($0, "空き") }
        let usedSlots: [BlockDiagram.Event] = slots.map { .text($0, "集計", .failure) }
        let useAllSlots: [BlockDiagram.Event] = [.link(from: "report", to: "slots", .failure, label: "集計を5つ")] + usedSlots
        return RegionDiagram(
            regions: [.init(title: "本番のデータベース", x: 0, width: 1, y: 82, height: 116, isTitleAtBottom: true)],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "search", text: "注文の画面\n1件を検索", x: 0, width: 0.47, y: 0, lines: 2),
                    .init(id: "report", text: "売上の画面\n月ごとの売上を合計", x: 0.53, width: 0.47, y: 0, lines: 2),
                    .init(id: "cpu1", text: "CPU 1", x: 0.03, width: 0.44, y: 94),
                    .init(id: "cpu2", text: "CPU 2", x: 0.53, width: 0.44, y: 94),
                    .init(id: "note1", text: "", x: 0.03, width: 0.44, y: 128, style: .note, lines: 2),
                    .init(id: "note2", text: "", x: 0.53, width: 0.44, y: 128, style: .note, lines: 2),
                    .init(id: "slots", text: "", x: 0.03, width: 0.94, y: 94),
                    .init(id: "slotNote", text: "", x: 0.03, width: 0.94, y: 128, style: .note, lines: 2),
                    .init(id: "result", text: "", x: 0, width: 1, y: 206, style: .note, lines: 2),
                ] + slotBlocks,
                steps: [
                    .init(caption: "1件の検索は、CPUをすぐに空けます。", events: [
                        .together([.link(from: "search", to: "cpu1", .request, label: "検索"), .mark(["cpu1"], .request)]),
                        .text("note1", "0.01ミリ秒で終わり\nすぐに空く", .response),
                    ]),
                    .init(caption: "集計は、CPUを長く使い続けます。", events: [
                        .together([.link(from: "report", to: "cpu2", .failure, label: "集計"), .mark(["cpu2"], .failure)]),
                        .text("note2", "約900ミリ秒\n計算が続く", .failure),
                        .text("report", "売上の画面\n2人が同時に合計"),
                        .together([.link(from: "report", to: "cpu1", .failure, label: "集計"), .mark(["cpu1"], .failure), .text("note1", "ここでも\n計算が続く", .failure)]),
                        .together([.mark(["search"], .failure), .text("result", "検索と集計が、CPUを取り合う\n→ 1件の検索まで遅くなる", .failure)]),
                    ]),
                    .init(caption: "接続を使い切ると、検索は始められません。", events: [
                        .text("cpu1", ""), .text("cpu2", ""),
                        .text("report", "売上の画面\n5人が同時に合計"),
                    ] + emptySlots + [
                        .text("slotNote", "接続＝SQLを送るための通信路\n数に上限がある（この例では5）", .note),
                        .together(useAllSlots),
                        .together([.link(from: "search", to: "slot0", .request, label: "検索", isBlocked: true), .mark(["search"], .failure)]),
                        .text("result", "集計が終わるまで、空きがない\n→ 新しい接続は、エラーで断られる", .failure),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let oldRows: BlockDiagram = {
        func row(_ index: Int) -> String { "row\(index)" }
        let rowBlocks: [BlockDiagram.Block] = (0 ..< 5).map {
            .init(id: row($0), text: "", x: Double($0) * 0.2025, width: 0.19, y: 24)
        }
        let kept: [BlockDiagram.Event] = (0 ..< 5).map { .text(row($0), "在庫\(10 - $0)") }
        let oldRowIDs: [String] = (0 ..< 4).map(row)
        let bars: [BlockDiagram.Block] = bar("without", x: 0.3, width: 0.5 * 6 / 547, y: 34) + bar("with", x: 0.3, width: 0.5, y: 68)
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "商品1の在庫を、UPDATEで1つずつ減らす", x: 0, width: 1, y: 0, style: .label),
                .init(id: "vacuum", text: "", x: 0, width: 0.47, y: 104, lines: 2),
                .init(id: "report", text: "", x: 0.53, width: 0.47, y: 104, lines: 2),
                .init(id: "note", text: "", x: 0, width: 1, y: 156, style: .note, lines: 2),
            ] + rowBlocks + bars,
            steps: [
                .init(caption: "PostgreSQLの更新は、新しい行を書き足します。", events: [
                    .text(row(0), "在庫10", .response),
                    .together([.text(row(1), "在庫9", .response), .mark([row(0)], .waiting)]),
                    .together([.text(row(2), "在庫8", .response), .mark([row(1)], .waiting)]),
                    .text("note", "灰色＝古い行。更新の前から読んでいる処理が\nまだ使うかもしれないので、すぐには消さない"),
                ]),
                .init(caption: "どの処理も使わない古い行は、片付けられます。", events: [
                    .text("vacuum", "片付け（VACUUM）\nふだんは自動で動く", .response),
                    .together([
                        .link(from: "vacuum", to: row(0), .response), .link(from: "vacuum", to: row(1), .response),
                        .text(row(0), ""), .text(row(1), ""),
                    ]),
                    .text("note", "古い行が消え、今の行だけが残る\n空いた場所は、次の更新で使う", .response),
                ]),
                .init(caption: "集計が続く間は、片付けられません。", events: kept + [
                    .text("vacuum", "片付け（VACUUM）\nふだんは自動で動く"),
                    .text("report", "売上の集計が続く\n始めた時点の値を読む", .request),
                    .together([.mark(oldRowIDs, .waiting), .mark([row(4)], .response)]),
                    .together([.link(from: "vacuum", to: row(1), .failure, isBlocked: true), .mark(oldRowIDs, .failure)]),
                    .text("note", "集計が、古い行を使うかもしれない\n→ 更新のたびに、古い行がたまる", .failure),
                ], startsNewPage: true),
                .init(caption: "1件の検索でも、たまった古い行を読みます。", events: [
                    .text("title", "商品1を10万回更新した後、1件の検索で読むページの数"),
                    showBar("without", "集計なし", "6", .response),
                    showBar("with", "集計が続く", "547", .failure),
                    .text("note", "同じ1件を読むのに、約90倍のページを読む\n（PostgreSQL 16で測った値）", .failure),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let summary: BlockDiagram = {
        let bars: [BlockDiagram.Block] = bar("plain", x: 0.34, width: 0.46, y: 26) + bar("index", x: 0.34, width: 0.46 * 412 / 16667, y: 58)
            + bar("view", x: 0.34, width: 0.006, y: 90)
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "12月の売上を出すために読むページの数", x: 0, width: 1, y: 0, style: .label),
                .init(id: "note", text: "", x: 0, width: 1, y: 130, style: .note, lines: 3),
                .init(id: "orders", text: "", x: 0, width: 0.4, y: 28, lines: 3),
                .init(id: "saved", text: "", x: 0.6, width: 0.4, y: 28, lines: 3),
                .init(id: "refresh", text: "", x: 0, width: 1, y: 92, style: .note, lines: 2),
            ] + bars,
            steps: [
                .init(caption: "使う列だけのインデックスで、読む量が減ります。", events: [
                    showBar("plain", "そのまま", "16,667", .failure),
                    showBar("index", "インデックス", "412", .response),
                    .text("note", "インデックス＝検索用に値を並べたデータ\n日時・金額・状態を、日時の順に入れておくと\n12月の分だけを読んで合計できる", .response),
                ]),
                .init(caption: "結果を保存しておくと、さらに減ります。", events: [
                    showBar("view", "保存した結果", "6", .response),
                    .text("note", "マテリアライズドビュー＝計算の結果を保存したデータ\n日ごとの売上を入れておくと\n12月の合計は、31日分を足すだけで済む", .response),
                ]),
                .init(caption: "保存した結果は、作り直すまで変わりません。", events: [
                    .text("title", "注文1003が返品になったとき"),
                    .text("orders", "注文のテーブル\n1003 2,000円\n支払い済み"),
                    .text("saved", "保存した結果\n11月の売上\n7,000円"),
                    .text("orders", "注文のテーブル\n1003 2,000円\n返品", .note),
                    .together([.mark(["saved"], .failure), .text("refresh", "注文のテーブルが変わっても、保存した結果は\n返品の前のまま", .failure)]),
                    .together([
                        .link(from: "orders", to: "saved", .response, label: "作り直す"), .text("saved", "保存した結果\n11月の売上\n5,000円", .response),
                        .text("refresh", "REFRESH（作り直す命令）で、返品が反映される\nどのくらい古くてもよいかで、作り直す間隔を決める", .response),
                    ]),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let replica: BlockDiagram = BlockDiagram(
        blocks: [
            .init(id: "app", text: "店のアプリ", x: 0, width: 0.4, y: 0),
            .init(id: "report", text: "売上の画面", x: 0.6, width: 0.4, y: 0),
            .init(id: "primary", text: "本番\n読み書きする", x: 0, width: 0.4, y: 76, lines: 2),
            .init(id: "replica", text: "読み取り用の複製\n別のサーバー", x: 0.6, width: 0.4, y: 76, lines: 2),
            .init(id: "primaryRow", text: "", x: 0, width: 0.4, y: 120),
            .init(id: "replicaRow", text: "", x: 0.6, width: 0.4, y: 120),
            .init(id: "note", text: "", x: 0, width: 1, y: 158, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "本番の変更を、複製へ送り続けます。", events: [
                .together([.link(from: "app", to: "primary", .request, label: "注文を追加"), .text("primaryRow", "1004 3,000円", .request)]),
                .together([.link(from: "primaryRow", to: "replicaRow", .response, label: "変更"), .text("replicaRow", "1004 3,000円", .response)]),
                .text("note", "ふつうは、1秒かからずに届く\n複製には、アプリから書き込めない", .response),
            ]),
            .init(caption: "集計は、複製のCPUとディスクを使います。", events: [
                .together([.link(from: "report", to: "replica", .note, label: "12月の売上を合計"), .mark(["replica"], .note)]),
                .together([.mark(["primary"], .response), .text("note", "集計は、本番の検索とCPUを取り合わない\n読む量は、本番と同じ16,667ページ", .response)]),
            ]),
            .init(caption: "届く前に読むと、新しい注文がありません。", events: [
                .together([.link(from: "app", to: "primary", .request, label: "注文を追加"), .text("primaryRow", "1005 1,000円", .request)]),
                .together([.link(from: "primaryRow", to: "replicaRow", .waiting, label: "まだ", isBlocked: true), .text("replicaRow", "1005はまだない", .waiting)]),
                .together([.link(from: "app", to: "replica", .failure, label: "注文の一覧を読む"), .mark(["replicaRow"], .failure)]),
                .text("note", "登録したばかりの注文が、一覧に出ない\n→ 登録の直後に見せる画面は、本番から読む", .failure),
            ], startsNewPage: true),
        ]
    )

    private static let layout: BlockDiagram = {
        let columns = ["id", "利用者", "金額", "状態"]
        let orders = [["1001", "42", "3000", "paid"], ["1002", "77", "2000", "paid"], ["1003", "42", "2000", "paid"]]
        func left(_ order: Int, _ column: Int) -> String { "left\(order)\(column)" }
        func right(_ order: Int, _ column: Int) -> String { "right\(order)\(column)" }
        let names: [BlockDiagram.Block] = columns.indices.flatMap { column -> [BlockDiagram.Block] in
            let y = 78 + CGFloat(column) * 32
            return [
                .init(id: "leftName\(column)", text: columns[column], x: Double(column) * 0.121 - 0.012, width: 0.139, y: 78, style: .label),
                .init(id: "rightName\(column)", text: columns[column], x: 0.5, width: 0.139, y: y, style: .label),
            ]
        }
        let cells: [BlockDiagram.Block] = orders.indices.flatMap { order in
            columns.indices.flatMap { column -> [BlockDiagram.Block] in
                let value = orders[order][column]
                return [
                    .init(id: left(order, column), text: value, x: Double(column) * 0.121, width: 0.117, y: 110 + CGFloat(order) * 32),
                    .init(id: right(order, column), text: value, x: 0.641 + Double(order) * 0.121, width: 0.117, y: 78 + CGFloat(column) * 32),
                ]
            }
        }
        let readRows: [BlockDiagram.Event] = orders.indices.map { order in
            .together([.mark([left(order, 0), left(order, 1), left(order, 3)], .failure), .mark([left(order, 2)], .response)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "金額の合計を出す（注文は3件）", x: 0, width: 1, y: 0),
                .init(id: "place", text: "横に並んだ値は、続けて保存し、まとめて読む", x: 0, width: 1, y: 28, style: .label),
                .init(id: "leftTitle", text: "行ごとの保存", x: 0, width: 0.48, y: 54, style: .label),
                .init(id: "rightTitle", text: "列ごとの保存", x: 0.52, width: 0.48, y: 54, style: .label),
                .init(id: "leftNote", text: "", x: 0, width: 0.485, y: 212, style: .note, lines: 2),
                .init(id: "rightNote", text: "", x: 0.515, width: 0.485, y: 212, style: .note, lines: 2),
            ] + names + cells,
            steps: [
                .init(caption: "行ごとに保存すると、使わない列も読みます。", events: readRows + [
                    .text("leftNote", "読む値は、12個\n使うのは、金額の3個", .failure),
                ]),
                .init(caption: "列ごとに保存すると、使う列だけを読めます。", events: [
                    .mark(orders.indices.map { right($0, 2) }, .response),
                    .text("rightNote", "読む値は、3個\n合計は7,000円", .response),
                ]),
                .init(caption: "1件を表示するときは、逆になります。", events: [
                    .text("title", "注文1001を表示する"),
                    .mark(["title"], .request),
                    .together([.mark(columns.indices.map { left(0, $0) }, .response), .text("leftNote", "続いた1か所を\n読むだけで済む", .response)]),
                    .together([.mark(columns.indices.map { right(0, $0) }, .failure), .text("rightNote", "4か所に分かれた値を\n集めて、1件に戻す", .failure)]),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let size: BlockDiagram = {
        let scale = 0.46 / 72
        let bars: [BlockDiagram.Block] = bar("row", x: 0.34, width: 72 * scale, y: 24) + bar("column", x: 0.34, width: 8 * scale, y: 54)
            + bar("rowZip", x: 0.34, width: 25.8 * scale, y: 92) + bar("columnZip", x: 0.34, width: 2.6 * scale, y: 122)
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "200万件の金額を合計するときに、読む量", x: 0, width: 1, y: 0, style: .label),
                .init(id: "bytes", text: "", x: 0, width: 1, y: 92, style: .note, lines: 2),
                .init(id: "value0", text: "", x: 0, width: 0.185, y: 28),
                .init(id: "value1", text: "", x: 0.2, width: 0.185, y: 28),
                .init(id: "value2", text: "", x: 0.4, width: 0.185, y: 28),
                .init(id: "value3", text: "", x: 0.79, width: 0.21, y: 28),
                .init(id: "short0", text: "", x: 0.17, width: 0.245, y: 102),
                .init(id: "short1", text: "", x: 0.79, width: 0.21, y: 102),
                .init(id: "note", text: "", x: 0, width: 1, y: 158, style: .note, lines: 2),
            ] + bars,
            steps: [
                .init(caption: "使う列だけなら、読む量は9分の1で済みます。", events: [
                    showBar("row", "行ごと", "72MB", .failure),
                    showBar("column", "列ごと", "8MB", .response),
                    .text("bytes", "1件36バイトのうち、金額は4バイト\n行ごとでは、残りの32バイトも読む"),
                ]),
                .init(caption: "列ごとなら同じ値が続きやすく、小さく圧縮できます。", events: [
                    .text("title", "状態の列（shipped＝発送済み、returned＝返品）"),
                    .text("value0", "shipped"), .text("value1", "shipped"), .text("value2", "shipped"), .text("value3", "returned"),
                    .together([
                        .link(from: "value0", to: "short0", .response), .link(from: "value1", to: "short0", .response), .link(from: "value2", to: "short0", .response),
                        .text("short0", "shipped×3", .response),
                    ]),
                    .together([.link(from: "value3", to: "short1", .waiting), .text("short1", "returned", .waiting)]),
                    .text("note", "圧縮＝同じ値の繰り返しなどを、短く書くこと\n200万件の状態の列は、16MBが0.2MBになった", .response),
                ], startsNewPage: true),
                .init(caption: "圧縮すると、読む量はさらに減ります。", events: [
                    .together([showBar("row", "行ごと", "72MB", .waiting), showBar("column", "列ごと", "8MB", .waiting)]),
                    showBar("rowZip", "行ごと＋圧縮", "26MB", .failure),
                    showBar("columnZip", "列ごと＋圧縮", "2.6MB", .response),
                    .text("note", "圧縮して比べても、列ごとは行ごとの約10分の1\n使わない列を、読まずに済むため", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let update: BlockDiagram = BlockDiagram(
        blocks: [
            .init(id: "title", text: "注文1003を、返品（returned）に変える", x: 0, width: 1, y: 0, style: .label),
            .init(id: "rowTitle", text: "行ごとの保存", x: 0, width: 0.52, y: 26, style: .label),
            .init(id: "row", text: "1003 42 2000 paid", x: 0, width: 0.52, y: 50),
            .init(id: "rowNote", text: "", x: 0.57, width: 0.43, y: 43, style: .note, lines: 2),
            .init(id: "columnTitle", text: "", x: 0, width: 1, y: 92, style: .label),
            .init(id: "packed", text: "", x: 0, width: 0.27, y: 116, lines: 3),
            .init(id: "unpacked", text: "", x: 0.375, width: 0.25, y: 116, lines: 3),
            .init(id: "repacked", text: "", x: 0.73, width: 0.27, y: 116, lines: 3),
            .init(id: "mainTitle", text: "", x: 0, width: 0.44, y: 26, style: .label, lines: 2),
            .init(id: "main1", text: "", x: 0, width: 0.44, y: 72),
            .init(id: "main2", text: "", x: 0, width: 0.44, y: 102),
            .init(id: "main3", text: "", x: 0, width: 0.44, y: 132),
            .init(id: "addedTitle", text: "", x: 0.56, width: 0.44, y: 26, style: .label, lines: 2),
            .init(id: "added", text: "", x: 0.56, width: 0.44, y: 132),
            .init(id: "note", text: "", x: 0, width: 1, y: 178, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "行ごとなら、その行を書くだけです。", events: [
                .text("row", "1003 42 2000 returned", .response),
                .text("rowNote", "書くのは\n1件の分だけ", .response),
            ]),
            .init(caption: "圧縮した列は、まとまりごと作り直します。", events: [
                .together([.text("columnTitle", "列ごとの保存（状態の列を、10万件ずつ圧縮した例）"), .text("packed", "圧縮した値\n10万件\n11KB", .request)]),
                .together([.link(from: "packed", to: "unpacked", .request, label: "戻す"), .text("unpacked", "元の値\n10万件\n800KB", .request)]),
                .text("unpacked", "1件だけを\nreturnedに\n変える", .note),
                .together([.link(from: "unpacked", to: "repacked", .failure, label: "圧縮"), .text("repacked", "新しい値\n10万件\n11KBを書く", .failure)]),
                .text("note", "変えるのが1件でも、10万件を作り直す\n→ 変更はためて、まとめて書くほうがよい", .failure),
            ]),
            .init(caption: "変更を、別の場所に書いておく製品もあります。", events: [
                .text("rowTitle", ""), .text("row", ""),
                .text("mainTitle", "列ごとに圧縮した\nまとまり"), .text("main1", "1001 paid"), .text("main2", "1002 paid"), .text("main3", "1003 paid"),
                .text("addedTitle", "追加分の置き場所\n行ごとに保存"),
                .text("main3", "1003 消した印", .waiting),
                .text("added", "1003 returned", .response),
                .text("note", "まとまりは、すぐには作り直さない\n読むときに、両方を合わせる", .response),
            ], startsNewPage: true),
        ]
    )

    private static let copy: BlockDiagram = {
        let orders = ["1001 3,000円", "1002 2,000円", "1003 2,000円"]
        let blocks: [BlockDiagram.Block] = orders.indices.flatMap { index -> [BlockDiagram.Block] in
            let y = 54 + CGFloat(index) * 32
            return [
                .init(id: "main\(index)", text: orders[index], x: 0, width: 0.41, y: y),
                .init(id: "copy\(index)", text: "", x: 0.59, width: 0.41, y: y),
            ]
        }
        let copyAll: [BlockDiagram.Event] = orders.indices.flatMap { index -> [BlockDiagram.Event] in
            [.link(from: "main\(index)", to: "copy\(index)", .request), .text("copy\(index)", orders[index])]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "time", text: "12月1日 1:00", x: 0.2, width: 0.6, y: 0),
                .init(id: "mainTitle", text: "本番のデータベース", x: 0, width: 0.41, y: 30, style: .label),
                .init(id: "copyTitle", text: "分析用のデータベース", x: 0.55, width: 0.45, y: 30, style: .label),
                .init(id: "mainSum", text: "11月の売上\n7,000円", x: 0, width: 0.41, y: 156, lines: 2),
                .init(id: "copySum", text: "", x: 0.59, width: 0.41, y: 156, lines: 2),
                .init(id: "note", text: "", x: 0, width: 1, y: 206, style: .note, lines: 2),
            ] + blocks,
            steps: [
                .init(caption: "夜中に、注文をまとめて写します。", events: [
                    .together(copyAll),
                    .together([.mark(["mainSum"], .response), .text("copySum", "11月の売上\n7,000円", .response)]),
                    .text("note", "1日に1回、1:00に写す例\n写した直後は、両方の数字が同じ", .response),
                ]),
                .init(caption: "日中に返品されても、分析用の数字は前のままです。", events: [
                    .text("time", "12月1日 10:00", .request),
                    .text("main2", "1003 返品 2,000円", .note),
                    .text("mainSum", "11月の売上\n5,000円", .note),
                    .together([.mark(["copySum"], .failure), .text("note", "分析用の数字は、1:00の時点のもの\n次に写すまで、返品の分だけ多い", .failure)]),
                ]),
                .init(caption: "次に写したときに、数字がそろいます。", events: [
                    .text("time", "12月2日 1:00", .request),
                    .together([.link(from: "main2", to: "copy2", .response, label: "写す"), .text("copy2", "1003 返品 2,000円", .response)]),
                    .text("copySum", "11月の売上\n5,000円", .response),
                    .text("note", "前回写した後に変わった行を、選んで写した\n1日に1回なら、最長で約1日遅れる", .response),
                ]),
                .init(caption: "写す行を注文日で選ぶと、返品が反映されません。", events: [
                    .text("time", "12月2日 1:00"), .text("main2", "1003 返品 2,000円"), .text("mainSum", "11月の売上\n5,000円"),
                    .text("copy0", orders[0]), .text("copy1", orders[1]), .text("copy2", orders[2]), .text("copySum", "11月の売上\n7,000円"),
                    .text("note", "写す行を「注文日が12月1日」で選ぶと\n11月30日に注文された1003は、選ばれない"),
                    .together([.link(from: "main2", to: "copy2", .failure, isBlocked: true), .mark(["copy2"], .failure)]),
                    .together([.mark(["copySum"], .failure), .text("note", "何日たっても、返品の分だけ多いまま\n→ 更新日時の列で選び、同じIDは上書きする", .failure)]),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let choose: BlockDiagram = {
        let ask: BlockDiagram.Event = .together([.link(from: "target", to: "slow", .request), .mark(["target", "slow"], .request)])
        func answer(_ from: String, _ to: String, _ label: String, _ tone: DiagramTone = .response) -> BlockDiagram.Event {
            .together([.link(from: from, to: to, tone, label: label), .mark([to], tone)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "target", text: "1日に数件の注文を、月に1回合計する", x: 0, width: 1, y: 0),
                .init(id: "slow", text: "集計が遅い、または\nほかの処理が遅い？", x: 0, width: 0.52, y: 56, lines: 2),
                .init(id: "same", text: "いつも同じ集計？", x: 0, width: 0.52, y: 138),
                .init(id: "wide", text: "数年分や、ほかの\nデータも合わせる？", x: 0, width: 0.52, y: 206, lines: 2),
                .init(id: "keep", text: "そのまま", x: 0.7, width: 0.3, y: 63),
                .init(id: "saved", text: "インデックスか\n保存した結果", x: 0.7, width: 0.3, y: 131, lines: 2),
                .init(id: "separate", text: "分析用の\nデータベース", x: 0.7, width: 0.3, y: 206, lines: 2),
                .init(id: "replica", text: "読み取り用の\n複製", x: 0.1, width: 0.32, y: 290, lines: 2),
                .init(id: "reason", text: "", x: 0.48, width: 0.52, y: 290, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "困っていなければ、分けなくて済みます。", events: [
                    ask,
                    answer("slow", "keep", "いいえ"),
                    .text("reason", "仕組みを増やすと\n運用の手間も増える", .response),
                ]),
                .init(caption: "いつも同じ集計なら、読む量を減らします。", events: [
                    .text("target", "毎日見る、日ごとの売上の画面"),
                    ask,
                    answer("slow", "same", "はい", .request),
                    answer("same", "saved", "はい"),
                    .text("reason", "今のデータベースの\n中だけで済む", .response),
                ], startsNewPage: true),
                .init(caption: "本番の負担だけが問題なら、複製で読みます。", events: [
                    .text("target", "担当者が、条件を変えて注文を調べる"),
                    ask,
                    answer("slow", "same", "はい", .request),
                    answer("same", "wide", "いいえ", .request),
                    answer("wide", "replica", "いいえ"),
                    .text("reason", "本番の負担が減る\n読む量は変わらない", .response),
                ], startsNewPage: true),
                .init(caption: "多くのデータを合わせるなら、分析用に分けます。", events: [
                    .text("target", "3年分の注文と、広告の費用を比べる"),
                    ask,
                    answer("slow", "same", "はい", .request),
                    answer("same", "wide", "いいえ", .request),
                    answer("wide", "separate", "はい"),
                    .text("reason", "使う列だけを読める\n写す仕組みが要る", .response),
                ], startsNewPage: true),
            ]
        )
    }()
}
