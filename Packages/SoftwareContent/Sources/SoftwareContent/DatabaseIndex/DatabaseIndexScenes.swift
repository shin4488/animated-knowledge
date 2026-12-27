import KnowledgeUI
import SwiftUI

/// インデックスの記事に差し込むアニメーション。行の内容は、説明のための例
enum DatabaseIndexScenes {
    static let all: [KnowledgeScene] = [
        fullScan.scene(id: "index-full-scan"),
        btree.scene(id: "index-btree"),
        composite.scene(id: "index-composite"),
        function.scene(id: "index-function"),
        selectivity.scene(id: "index-selectivity"),
        write.scene(id: "index-write"),
        plan.scene(id: "index-plan"),
        nPlusOne.scene(id: "index-n-plus-one"),
    ]

    /// `orders` テーブルの各行の `user_id`。保存された順
    private static let users = [17, 42, 8, 63, 25, 42, 91, 30]

    private static let fullScan: BlockDiagram = {
        func row(_ index: Int) -> String { "row\(index)" }
        func read(_ rows: Range<Int>) -> [BlockDiagram.Event] {
            rows.map { .together([.mark([row($0)], users[$0] == 42 ? .response : .waiting), .text("count", "読んだ行 \($0 + 1)")]) }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "query", text: "user_id=42 の注文を探す（インデックスなし）", x: 0, width: 1, y: 0),
                .init(id: "table", text: "ordersテーブル（保存された順）", x: 0, width: 0.6, y: 34, style: .label),
                .init(id: "count", text: "読んだ行 0", x: 0.64, width: 0.36, y: 34, style: .label),
                .init(id: "start", text: "", x: 0.64, width: 0.36, y: 62, style: .note, lines: 2),
                .init(id: "found", text: "", x: 0.64, width: 0.36, y: 108, style: .note, lines: 3),
                .init(id: "term", text: "", x: 0.64, width: 0.36, y: 168, style: .note, lines: 2),
                .init(id: "result", text: "", x: 0.64, width: 0.36, y: 214, style: .note, lines: 2),
                .init(id: "scale", text: "", x: 0.64, width: 0.36, y: 260, style: .note, lines: 2),
            ] + users.indices.map {
                .init(id: row($0), text: "id=\($0 + 1)  user_id=\(users[$0])", x: 0, width: 0.6, y: 62 + CGFloat($0) * 30)
            },
            steps: [
                .init(caption: "先頭の行から、1行ずつ条件と比べます。", events: [
                    .mark(["query"], .request),
                    .text("start", "場所が分からない\n→ 先頭から読む"),
                ] + read(0 ..< 2)),
                .init(caption: "見つかっても、途中ではやめられません。", events: [
                    .text("found", "1件見つかった\nまだあるかも\n→ 最後まで読む"),
                ] + read(2 ..< 8)),
                .init(caption: "行が増えるほど、読む量も増えます。", events: [
                    .text("term", "全部の行を読む\n＝フルスキャン"),
                    .together([.text("result", "必要なのは2行\n読んだのは8行", .failure), .mark(["count"], .failure)]),
                    .text("scale", "100万行あれば\n100万行を読む", .failure),
                ]),
            ]
        )
    }()

    private static let btree: RegionDiagram = {
        /// リーフの並び。値と、その行が保存されている場所
        let entries = users.indices.map { (user: users[$0], row: $0 + 1) }.sorted { $0.user < $1.user }
        func entry(_ index: Int) -> String { "entry\(index)" }
        func row(_ number: Int) -> String { "row\(number)" }
        // リーフを、3つ・3つ・2つに区切る
        func entryX(_ index: Int) -> Double { 0.185 + Double(index) * 0.095 + Double(index / 3) * 0.02 }
        func read(_ index: Int) -> BlockDiagram.Event { .mark([entry(index)], .response) }
        return RegionDiagram(
            regions: [.init(title: "user_idのインデックス", x: 0, width: 1, y: 34, height: 180)],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "query", text: "user_id=42 の注文を探す", x: 0, width: 1, y: 0),
                    .init(id: "rootName", text: "ルート\n境界の値", x: 0.01, width: 0.17, y: 58, style: .label, lines: 2),
                    .init(id: "root", text: "30 | 60", x: 0.455, width: 0.35, y: 46),
                    .init(id: "left", text: "30未満", x: 0.2, width: 0.22, y: 86, style: .label),
                    .init(id: "right", text: "60以上", x: 0.82, width: 0.17, y: 86, style: .label),
                    .init(id: "leafName", text: "リーフ\n値の順", x: 0.01, width: 0.17, y: 130, style: .label, lines: 2),
                    .init(id: "leaf0", text: " ", x: 0.179, width: 0.292, y: 123, lines: 3),
                    .init(id: "leaf1", text: " ", x: 0.484, width: 0.292, y: 123, lines: 3),
                    .init(id: "leaf2", text: " ", x: 0.789, width: 0.197, y: 123, lines: 3),
                    .init(id: "tableName", text: "テーブル\n保存順", x: 0, width: 0.17, y: 240, style: .label, lines: 2),
                    .init(id: "from", text: "", x: 0.494, width: 0.12, y: 184, style: .label),
                    .init(id: "to", text: "", x: 0.88, width: 0.12, y: 184, style: .label),
                    .init(id: "note", text: "", x: 0, width: 1, y: 290, style: .note, lines: 2),
                ] + entries.indices.map {
                    .init(id: entry($0), text: "\(entries[$0].user)\n行\(entries[$0].row)", x: entryX($0), width: 0.09, y: 130, lines: 2)
                } + users.indices.map {
                    .init(id: row($0 + 1), text: "行\($0 + 1)\n\(users[$0])", x: 0.18 + Double($0) * 0.1, width: 0.094, y: 240, lines: 2)
                },
                lines: [("root", "leaf0"), ("root", "leaf1"), ("root", "leaf2")],
                steps: [
                    .init(caption: "境界の値と比べて、進む先を1つに決めます。", events: [
                        .mark(["query"], .request),
                        .mark(["root"], .request),
                        .together([.link(from: "root", to: "leaf1", .request, label: "30以上60未満"), .mark(["leaf1"], .request)]),
                        .text("note", "42は30以上60未満 → 真ん中だけを見る", .request),
                    ]),
                    .init(caption: "リーフで場所が分かり、その行だけを読みます。", events: [
                        .text("note", "リーフには、値と、行の場所が並ぶ"),
                        .together([.mark([entry(4)], .response), .link(from: entry(4), to: row(2), .response, label: "行2にある"), .mark([row(2)], .response)]),
                        .together([.mark([entry(5)], .response), .link(from: entry(5), to: row(6), .response, label: "行6にある"), .mark([row(6)], .response)]),
                        .text("note", "8行のうち、必要な2行だけを読んだ\n100万行でも3段なので、3ページで場所が分かる", .response),
                    ]),
                    .init(caption: "値の順に並ぶので、範囲の検索にも使えます。", events: [
                        .text("query", "user_idが30以上の注文を探す"),
                        .mark(["query"], .request),
                        .together([.link(from: "root", to: "leaf1", .request, label: "30の位置へ"), .mark(["root"], .request)]),
                        read(3),
                        .together([.text("from", "30"), .text("to", "右端"), .link(from: "from", to: "to", .response, label: "右へ順に読む")]),
                        read(4), read(5), read(6), read(7),
                        .text("note", "隣のリーフへ続けて読み、5行の場所が分かる\n<、BETWEEN、ORDER BYでも、この並びを使える", .response),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let composite: BlockDiagram = {
        let entries = [(7, "01-05"), (7, "03-10"), (42, "01-20"), (42, "02-02"), (42, "03-15"), (58, "01-08"), (58, "03-01")]
        func user(_ index: Int) -> String { "user\(index)" }
        func date(_ index: Int) -> String { "date\(index)" }
        func mark(_ index: Int, _ tone: DiagramTone, _ note: String) -> BlockDiagram.Event {
            .together([.mark([user(index), date(index)], tone), .text("note\(index)", note, tone)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "複合インデックス（2つの列の組み合わせ）", x: 0, width: 1, y: 0),
                .init(id: "userHead", text: "user_id", x: 0, width: 0.2, y: 32, style: .label),
                .init(id: "dateHead", text: "created_at", x: 0.21, width: 0.25, y: 32, style: .label),
                .init(id: "userNote", text: "", x: 0.5, width: 0.5, y: 58, style: .note, lines: 2),
                .init(id: "dateNote", text: "", x: 0.5, width: 0.5, y: 137, style: .note, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 272, style: .note),
            ] + entries.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 58 + CGFloat(index) * 30
                return [
                    .init(id: user(index), text: "\(entries[index].0)", x: 0, width: 0.2, y: y),
                    .init(id: date(index), text: entries[index].1, x: 0.21, width: 0.25, y: y),
                    .init(id: "note\(index)", text: "", x: 0.5, width: 0.5, y: y, style: .label),
                ]
            },
            steps: [
                .init(caption: "先に置いた列の順に並びます。", events: [
                    .together([.mark([user(0), user(1)], .waiting), .mark([user(2), user(3), user(4)], .note), .mark([user(5), user(6)], .waiting)]),
                    .text("userNote", "1. まず、user_idの順\n7 → 42 → 58"),
                    .mark([date(2), date(3), date(4)], .request),
                    .text("dateNote", "2. 同じ42の中では\ncreated_atの順", .request),
                ]),
                .init(caption: "並べ替えずに、必要な件数だけを読めます。", events: [
                    .text("title", "user_id=42 の、新しい順の2件を探す"),
                    .mark(["title"], .request),
                    mark(4, .response, "1件目：42の末尾"),
                    mark(3, .response, "2件目：ここで終わり"),
                    .text("result", "2つ読むだけ。並べ替えもいらない", .response),
                ], startsNewPage: true),
                .init(caption: "後の列だけでは、読む範囲を絞れません。", events: [
                    .text("title", "created_atが3月の注文を探す"),
                    .mark(["title"], .request),
                    mark(1, .failure, "3月"),
                    mark(4, .failure, "3月"),
                    mark(6, .failure, "3月"),
                    .text("result", "user_idの順なので3月が散らばる → 全体を調べる", .failure),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let function: BlockDiagram = {
        let names = ["Amy", "Bob", "Eve", "Zoe"]
        /// テーブルでの行の順
        let rows = ["Zoe", "Bob", "Amy", "Eve"]
        func email(_ name: String) -> String { name + "@example.jp" }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "lower(email)は、emailを小文字にした値", x: 0, width: 1, y: 0, style: .label),
                .init(id: "query", text: "lower(email)='amy@example.jp' を探す", x: 0, width: 1, y: 26),
                .init(id: "left", text: "emailのインデックス\n元の値の順", x: 0, width: 0.44, y: 208, style: .label, lines: 2),
                .init(id: "right", text: "usersテーブル\n保存順", x: 0.56, width: 0.44, y: 208, style: .label, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 252, style: .note, lines: 2),
            ] + names.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 90 + CGFloat(index) * 30
                return [
                    .init(id: "index\(index)", text: email(names[index]), x: 0, width: 0.44, y: y),
                    .init(id: "row\(index)", text: email(rows[index]), x: 0.56, width: 0.44, y: y),
                ]
            },
            steps: [
                .init(caption: "列を関数で変えると、値の並びを使えません。", events: [
                    .mark(["query"], .request),
                    .together([.link(from: "query", to: "index0", .failure, isBlocked: true), .text("left", "emailのインデックス\n小文字の値がない", .failure)]),
                    .link(from: "query", to: "row0", .request, label: "全部の行へ"),
                ] + rows.indices.map {
                    .text("row\($0)", email(rows[$0]).lowercased(), rows[$0] == "Amy" ? .response : .waiting)
                } + [
                    .text("result", "全部の行を小文字にして比べる\n100万行で191ミリ秒", .failure),
                ]),
                .init(caption: "変えた後の値を並べると、直接見つかります。", events:
                    names.indices.map { .text("index\($0)", email(names[$0]).lowercased()) } + [
                        .text("left", "lower(email)の\nインデックス"),
                        .mark(["query"], .request),
                        .together([.link(from: "query", to: "index0", .request, label: "並びから探す"), .mark(["index0"], .request)]),
                        .together([.link(from: "index0", to: "row2", .response, label: "行3へ"), .mark(["row2"], .response)]),
                        .text("result", "小文字の値の順に並んでいる\n100万行でも0.06ミリ秒", .response),
                    ], startsNewPage: true),
            ]
        )
    }()

    private static let selectivity: BlockDiagram = {
        let count = 6
        func index(_ value: Int) -> String { "index\(value)" }
        func row(_ value: Int) -> String { "row\(value)" }
        // インデックスの並びと、テーブルでの行の位置の対応
        let places = [2, 5, 0, 3, 1, 4]
        return BlockDiagram(
            blocks: [
                .init(id: "query", text: "pendingの注文を探す", x: 0, width: 1, y: 0),
                .init(id: "left", text: "statusのインデックス\n値の順", x: 0, width: 0.4, y: 32, style: .label, lines: 2),
                .init(id: "right", text: "ordersテーブル\n保存順", x: 0.62, width: 0.38, y: 32, style: .label, lines: 2),
                .init(id: "scan", text: "", x: 0.4, width: 0.2, y: 142, style: .note, lines: 3),
                .init(id: "result", text: "", x: 0, width: 1, y: 276, style: .note, lines: 2),
            ] + (0 ..< count).flatMap { value -> [BlockDiagram.Block] in
                let y = 78 + CGFloat(value) * 32
                return [
                    .init(id: index(value), text: value < 5 ? "done" : "pending", x: 0, width: 0.36, y: y),
                    .init(id: row(value), text: "行\(value + 1) \(value == 4 ? "pending" : "done")", x: 0.62, width: 0.38, y: y),
                ]
            },
            steps: [
                .init(caption: "少ない値なら、インデックスが役立ちます。", events: [
                    .mark(["query"], .request),
                    .mark([index(5)], .request),
                    .together([.link(from: index(5), to: row(4), .response, label: "行5へ"), .mark([row(4)], .response)]),
                    .text("result", "該当するのは1行だけ\n→ その行だけを読めば済む", .response),
                ]),
                .init(caption: "多い値では、行き来する回数が増えます。", events: [
                    .text("query", "doneの注文を探す（インデックスを使う場合）"),
                    .mark(["query"], .request),
                ] + (0 ..< 5).map { value in
                    .together([.link(from: index(value), to: row(places[value]), .failure), .mark([index(value), row(places[value])], .failure)])
                } + [
                    .text("result", "大半の行が該当する\n→ あちこちを何度も読みに行く", .failure),
                ], startsNewPage: true),
                .init(caption: "インデックスがあっても、使わないことがあります。", events: [
                    .text("query", "doneの注文を探す（テーブルを直接読む場合）"),
                    .mark(["query"], .request),
                    .text("scan", "先頭から\n順に\n読む", .response),
                ] + (0 ..< count).map { value in
                    .mark([row(value)], value == 4 ? .waiting : .response)
                } + [
                    .text("result", "このほうが速い\n→ データベースが見積もって、こちらを選ぶ", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let write: BlockDiagram = {
        let columns = ["id", "user_id", "status", "email"]
        func add(_ index: Int, count: Int) -> BlockDiagram.Event {
            .together([
                .link(from: "table", to: "index\(index)", .note), .mark(["index\(index)"], .note),
                .text("count", "書き込み \(count)か所"),
            ])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "sql", text: "注文を1行追加（INSERT）", x: 0.2, width: 0.6, y: 0),
                .init(id: "table", text: "ordersテーブル", x: 0.2, width: 0.6, y: 62),
                .init(id: "count", text: "", x: 0.2, width: 0.6, y: 234),
                .init(id: "label", text: "4つのインデックス（列の値を順に並べたもの）", x: 0, width: 1, y: 158, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 270, style: .note, lines: 2),
            ] + columns.indices.flatMap { index -> [BlockDiagram.Block] in
                let x = Double(index) * 0.26
                return [
                    .init(id: "index\(index)", text: columns[index], x: x, width: 0.22, y: 130),
                    .init(id: "use\(index)", text: "", x: x, width: 0.22, y: 186, style: .note, lines: 2),
                ]
            },
            steps: [
                .init(caption: "まず、テーブルに行を書き込みます。", events: [
                    .together([.link(from: "sql", to: "table", .request, label: "行を書く"), .mark(["table"], .request), .text("count", "書き込み 1か所")]),
                ]),
                .init(caption: "インデックスが多いほど、書き込みが遅くなります。", events: [
                    add(0, count: 2), add(1, count: 3), add(2, count: 4), add(3, count: 5),
                    .text("result", "どのインデックスにも\n正しい位置に値を入れる必要がある"),
                    .text("result", "30万行の追加にかかった時間\nインデックスなし 0.17秒 → 4つあると 1.37秒", .failure),
                ]),
                .init(caption: "使わないものを消すと、書き込みが減ります。", events: [
                    .text("count", "書き込み 5か所"),
                    .together([.text("use0", "検索に\n使う", .response), .text("use1", "検索に\n使う", .response)]),
                    .together([.text("use2", "使って\nいない", .failure), .text("use3", "使って\nいない", .failure)]),
                    .text("result", "使っていなくても\n書き込みのたびに更新される", .failure),
                    .together([
                        .text("index2", ""), .text("index3", ""), .text("use2", "status\nを消した", .waiting), .text("use3", "email\nを消した", .waiting),
                        .text("label", "2つのインデックス"), .text("result", ""),
                    ]),
                    .together([.link(from: "sql", to: "table", .request, label: "行を書く"), .mark(["table"], .request), .text("count", "書き込み 1か所")]),
                    add(0, count: 2), add(1, count: 3),
                    .text("result", "書き込みが、5か所から3か所に減る", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let plan = MessageDiagram(
        messages: [
            .init(title: "インデックスなしの実行計画（EXPLAINの表示）", parts: [
                .init(name: "読み方", lines: ["Seq Scan on orders"], color: .blue, note: "user_id=42を探し、テーブルを先頭から全部読む"),
                .init(name: "見積もり", lines: ["(cost=0.00..22808.00 rows=21)"], color: .purple, note: "実行前の予想では、21行が見つかる"),
                .init(name: "実際", lines: ["(actual time=6.3..28.0 rows=8)"], color: .green, note: "実行した結果。28ミリ秒で終わり、8行だった"),
                .init(name: "捨てた行", lines: ["Rows Removed by Filter: 999992"], color: .red, note: "8行のために、999,992行を読んで捨てた"),
                .init(name: "ページ数", lines: ["Buffers: shared hit=10308"], color: .orange, note: "10,308ページ×8KB＝約80MBを読んだ"),
            ]),
            .init(title: "user_idのインデックスありの実行計画", parts: [
                .init(name: "読み方", lines: ["Bitmap Heap Scan on orders", " Bitmap Index Scan"], color: .blue, note: "先に行の場所を調べ、その行だけを読む"),
                .init(name: "0.04ミリ秒", lines: ["(actual time=0.03..0.04 rows=8)"], color: .green),
                .init(name: "ページ数", lines: ["Buffers: shared hit=8 read=3"], color: .orange, note: "8＋3＝11ページだけを読んだ"),
            ]),
        ],
        steps: [
            .init(caption: "1行目は、どう読んだかを示します。", message: 0, parts: [0]),
            .init(caption: "costとrowsは、実行前の見積もりです。", message: 0, parts: [1]),
            .init(caption: "timeの右の値が、終わるまでの時間です。", message: 0, parts: [2]),
            .init(caption: "インデックスで減らせる無駄は、ここに出ます。", message: 0, parts: [3]),
            .init(caption: "ページは、データを読む単位です。", message: 0, parts: [4]),
            .init(caption: "インデックスを作ると、読み方が変わります。", message: 1, parts: [0]),
            .init(caption: "28ミリ秒から、0.04ミリ秒になりました。", message: 1, parts: [1, 2]),
        ]
    )

    private static let nPlusOne = SequenceDiagram(
        participants: ["アプリ\n注文の一覧を作る", "データベース\n注文と利用者を保存"],
        steps: [
            .init(caption: "一覧には、注文と利用者の名前を出します。", events: [
                .marker("1件ずつ取得する場合"),
                .message(from: 0, to: 1, "注文を100件取得", detail: "SQL 1回目", tone: .request),
                .message(from: 1, to: 0, "注文100件", detail: "利用者は、IDしか分からない", tone: .response),
            ]),
            .init(caption: "注文ごとに、同じ往復を繰り返します。", events: [
                .message(from: 0, to: 1, "利用者8の名前を取得", detail: "SQL 2回目", tone: .failure),
                .message(from: 0, to: 1, "利用者15の名前を取得", detail: "SQL 3回目", tone: .failure),
                .message(from: 0, to: 1, "利用者22の名前を取得", detail: "SQL 4回目", tone: .failure),
                .marker("あと97回繰り返し、SQLは合計101回"),
                .note(at: 0, "一覧の1回＋1件ごとのN回＝N+1問題\n注文が増えるほど遅くなる\nインデックスを作っても、回数は減らない", tone: .failure),
            ]),
            .init(caption: "IDを集めて、1つのSQLで取得します。", events: [
                .marker("まとめて取得する場合"),
                .message(from: 0, to: 1, "注文を100件取得", detail: "SQL 1回目", tone: .request),
                .message(from: 1, to: 0, "注文100件", detail: "利用者は、IDしか分からない", tone: .response),
                .note(at: 0, "必要な利用者の\nIDを集める"),
                .message(from: 0, to: 1, "利用者8, 15, 22…を取得", detail: "SQL 2回目", tone: .request),
                .message(from: 1, to: 0, "名前をまとめて返す", tone: .response),
                .note(at: 0, "SQLは合計2回\n注文が増えても2回", tone: .response),
            ], startsNewPage: true),
        ]
    )
}
