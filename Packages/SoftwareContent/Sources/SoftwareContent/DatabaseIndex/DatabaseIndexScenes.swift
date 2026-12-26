import KnowledgeUI
import SwiftUI

/// インデックスの記事に差し込むアニメーション。行の内容は、説明のための例
enum DatabaseIndexScenes {
    static let all: [KnowledgeScene] = [
        fullScan.scene(id: "index-full-scan"),
        btree.scene(id: "index-btree"),
        composite.scene(id: "index-composite"),
        selectivity.scene(id: "index-selectivity"),
        write.scene(id: "index-write"),
        plan.scene(id: "index-plan"),
        nPlusOne.scene(id: "index-n-plus-one"),
    ]

    private static let nPlusOne = SequenceDiagram(
        participants: ["アプリ", "データベース"],
        steps: [
            .init(caption: "注文の一覧に、利用者の名前も表示します。まず、注文を100件取得します。", events: [
                .message(from: 0, to: 1, "注文を100件", tone: .request),
                .message(from: 1, to: 0, "100件", tone: .response),
            ]),
            .init(caption: "注文ごとに利用者を取得すると、同じ往復を100回繰り返します。1回が速くても、件数に比例して遅くなります。", events: [
                .message(from: 0, to: 1, "利用者 8", tone: .failure),
                .message(from: 0, to: 1, "利用者 15", tone: .failure),
                .message(from: 0, to: 1, "利用者 22", tone: .failure),
                .marker("あと97回"),
                .note(at: 0, "SQLは合計 101回", tone: .failure),
            ], secondsPerEvent: 0.6),
            .init(caption: "必要な利用者のIDを集め、1つのSQLでまとめて取得します。SQLは2回で済み、件数が増えても回数は変わりません。", events: [
                .message(from: 0, to: 1, "注文を100件", tone: .request),
                .message(from: 1, to: 0, "100件", tone: .response),
                .message(from: 0, to: 1, "利用者 8, 15, 22 …", tone: .request),
                .message(from: 1, to: 0, "まとめて返す", tone: .response),
                .note(at: 0, "SQLは合計 2回", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let fullScan: BlockDiagram = {
        let users = [17, 42, 8, 63, 25, 42, 91, 30]
        let rowHeight: CGFloat = 30
        func row(_ index: Int) -> String { "row\(index)" }
        return BlockDiagram(
            blocks: [
                .init(id: "table", text: "ordersテーブル（保存された順）", x: 0, width: 0.68, y: 0, style: .label),
                .init(id: "count", text: "読んだ行 0", x: 0.7, width: 0.3, y: 0, style: .label),
            ] + users.indices.map { index in
                .init(
                    id: row(index), text: "id=\(index + 1)  user_id=\(users[index])",
                    x: 0, width: 0.68, y: 28 + CGFloat(index) * rowHeight
                )
            },
            steps: [
                .init(caption: "user_id=42の行を探します。どこにあるか分からないため、先頭から1行ずつ読み、条件に合うかを調べます。", events: (0 ..< 4).flatMap { index -> [BlockDiagram.Event] in
                    [.mark([row(index)], users[index] == 42 ? .response : .waiting), .text("count", "読んだ行 \(index + 1)")]
                }, secondsPerEvent: 0.4),
                .init(caption: "2行目で1件見つかっても、ほかにもあるかもしれません。最後の行まで読み終えて、初めて結果が決まります。", events: (4 ..< 8).flatMap { index -> [BlockDiagram.Event] in
                    [.mark([row(index)], users[index] == 42 ? .response : .waiting), .text("count", "読んだ行 \(index + 1)")]
                }, secondsPerEvent: 0.4),
                .init(caption: "必要なのは2行ですが、8行すべてを読みました。行が100万件に増えれば、100万行を読みます。", events: [
                    .mark([row(1), row(5)], .response),
                ]),
            ]
        )
    }()

    private static let btree = BlockDiagram(
        blocks: [
            .init(id: "l0", text: "ルート", x: 0, width: 0.2, y: 0, style: .label),
            .init(id: "root", text: "30 | 60", x: 0.3, width: 0.4, y: 0),
            .init(id: "l1", text: "リーフ", x: 0, width: 0.2, y: 50, style: .label),
            .init(id: "leaf1", text: "8 17 25", x: 0, width: 0.31, y: 80),
            .init(id: "leaf2", text: "30 42 42", x: 0.345, width: 0.31, y: 80),
            .init(id: "leaf3", text: "63 91", x: 0.69, width: 0.31, y: 80),
            .init(id: "l2", text: "ordersテーブル", x: 0, width: 0.4, y: 130, style: .label),
            .init(id: "r1", text: "id=1 17", x: 0, width: 0.235, y: 160),
            .init(id: "r2", text: "id=2 42", x: 0.255, width: 0.235, y: 160),
            .init(id: "r3", text: "id=3 8", x: 0.51, width: 0.235, y: 160),
            .init(id: "r4", text: "id=4 63", x: 0.765, width: 0.235, y: 160),
            .init(id: "r5", text: "id=5 25", x: 0, width: 0.235, y: 192),
            .init(id: "r6", text: "id=6 42", x: 0.255, width: 0.235, y: 192),
            .init(id: "r7", text: "id=7 91", x: 0.51, width: 0.235, y: 192),
            .init(id: "r8", text: "id=8 30", x: 0.765, width: 0.235, y: 192),
        ],
        lines: [("root", "leaf1"), ("root", "leaf2"), ("root", "leaf3")],
        steps: [
            .init(caption: "user_idのインデックスで42を探します。ルートの境界の値と比べると、42は30以上60未満なので、中央のリーフに進みます。", events: [
                .mark(["root"], .request),
                .link(from: "root", to: "leaf2", .request),
                .mark(["leaf2"], .request),
            ]),
            .init(caption: "リーフには、値と、行の場所が並んでいます。42が続く範囲だけを読み、その場所にある行をテーブルから取り出します。", events: [
                .link(from: "leaf2", to: "r2", .response),
                .mark(["r2"], .response),
                .mark(["r6"], .response),
            ]),
            .init(caption: "値の順に並んでいるため、範囲の検索にも使えます。30以上なら、30の位置から右へ、隣のリーフを順に読みます。", events: [
                .mark(["leaf2"], .request),
                .link(from: "leaf2", to: "leaf3", .request),
                .mark(["leaf3"], .request),
            ], startsNewPage: true),
        ]
    )

    private static let composite: BlockDiagram = {
        let entries = [(7, "01-05"), (7, "03-10"), (42, "01-20"), (42, "02-02"), (42, "03-15"), (58, "01-08"), (58, "03-01")]
        func entry(_ index: Int) -> String { "entry\(index)" }
        func note(_ index: Int) -> String { "note\(index)" }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "user_id, created_at", x: 0, width: 0.55, y: 0, style: .label),
            ] + entries.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(index) * 30
                let user = entries[index].0
                return [
                    .init(id: entry(index), text: "\(user < 10 ? " " : "")\(user)   \(entries[index].1)", x: 0, width: 0.55, y: y),
                    .init(id: note(index), text: "", x: 0.57, width: 0.43, y: y, style: .label),
                ]
            },
            steps: [
                .init(caption: "(user_id, created_at)のインデックスは、まずuser_idの順に並び、同じuser_idの中でcreated_atの順に並びます。", events: [
                    .mark([entry(0), entry(1)], .waiting),
                    .mark([entry(2), entry(3), entry(4)], .note),
                    .mark([entry(5), entry(6)], .waiting),
                ]),
                .init(caption: "利用者42の新しい順の2件は、42の範囲の末尾から2つ読むだけで決まります。並べ替えも要りません。", events: [
                    .mark([entry(4)], .response), .text(note(4), "1件目"),
                    .mark([entry(3)], .response), .text(note(3), "2件目で終了"),
                ], startsNewPage: true, secondsPerEvent: 0.6),
                .init(caption: "created_atだけで3月分を探すと、該当する行が離れた場所に散らばります。範囲を1つに絞れず、全体を調べることになります。", events: [
                    .mark([entry(1)], .failure), .text(note(1), "3月"),
                    .mark([entry(4)], .failure), .text(note(4), "3月"),
                    .mark([entry(6)], .failure), .text(note(6), "3月"),
                ], startsNewPage: true, secondsPerEvent: 0.5),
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
                .init(id: "left", text: "statusのインデックス", x: 0, width: 0.42, y: 0, style: .label),
                .init(id: "right", text: "ordersテーブル", x: 0.6, width: 0.4, y: 0, style: .label),
            ] + (0 ..< count).flatMap { value -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(value) * 32
                return [
                    .init(id: index(value), text: value < 5 ? "done" : "pending", x: 0, width: 0.36, y: y),
                    .init(id: row(value), text: value == 4 ? "pending" : "done", x: 0.62, width: 0.38, y: y),
                ]
            },
            steps: [
                .init(caption: "statusがpendingの行は少ないため、インデックスで場所を調べ、その行だけを取り出すほうが早くなります。", events: [
                    .mark([index(5)], .request),
                    .link(from: index(5), to: row(4), .response),
                    .mark([row(4)], .response),
                ]),
                .init(caption: "doneの行は大半を占めます。インデックスを使うと、テーブルのあちこちを何度も読みに行くことになります。", events: (0 ..< 5).map { value in
                    .link(from: index(value), to: row(places[value] == 4 ? 5 : places[value]), .failure)
                }, startsNewPage: true, secondsPerEvent: 0.5),
                .init(caption: "それなら、テーブルを先頭から順に読むほうが早くなります。データベースはこの差を見積もり、インデックスがあっても使いません。", events: (0 ..< count).map { value in
                    .mark([row(value)], value == 4 ? .waiting : .response)
                }, startsNewPage: true, secondsPerEvent: 0.35),
            ]
        )
    }()

    private static let write = BlockDiagram(
        blocks: [
            .init(id: "sql", text: "INSERT 1行", x: 0.2, width: 0.6, y: 0),
            .init(id: "table", text: "テーブル", x: 0.2, width: 0.6, y: 66),
            .init(id: "i1", text: "id", x: 0, width: 0.22, y: 140),
            .init(id: "i2", text: "user_id", x: 0.26, width: 0.22, y: 140),
            .init(id: "i3", text: "status", x: 0.52, width: 0.22, y: 140),
            .init(id: "i4", text: "email", x: 0.78, width: 0.22, y: 140),
            .init(id: "label", text: "4つのインデックス", x: 0, width: 0.48, y: 176, style: .label),
            .init(id: "count", text: "書き込み 0か所", x: 0.52, width: 0.48, y: 176, style: .label),
        ],
        steps: [
            .init(caption: "行を1つ追加すると、まずテーブルに書き込みます。", events: [
                .link(from: "sql", to: "table", .request),
                .mark(["table"], .request),
                .text("count", "書き込み 1か所"),
            ]),
            .init(caption: "続けて、すべてのインデックスにも、正しい位置に値を追加します。インデックスが4つなら、書き込みは5か所になります。", events: [
                .link(from: "table", to: "i1", .note), .text("count", "書き込み 2か所"),
                .link(from: "table", to: "i2", .note), .text("count", "書き込み 3か所"),
                .link(from: "table", to: "i3", .note), .text("count", "書き込み 4か所"),
                .link(from: "table", to: "i4", .note), .text("count", "書き込み 5か所"),
            ], secondsPerEvent: 0.35),
            .init(caption: "検索に使っていないインデックスも、書き込みのたびに更新されます。使わない2つを消すと、書き込みは3か所に減ります。", events: [
                .text("i3", ""),
                .text("i4", ""),
                .text("label", "2つのインデックス"),
                .link(from: "sql", to: "table", .request),
                .link(from: "table", to: "i1", .note),
                .link(from: "table", to: "i2", .note),
                .text("count", "書き込み 3か所"),
                .mark(["count"], .response),
            ], startsNewPage: true, secondsPerEvent: 0.35),
        ]
    )

    private static let plan = MessageDiagram(
        messages: [
            .init(title: "インデックスなし", parts: [
                .init(name: "読み方", lines: ["Seq Scan on orders"], color: .blue),
                .init(name: "見積もり", lines: [" (cost=0.00..22808.00 rows=21)"], color: .purple),
                .init(name: "実際", lines: [" (actual time=6.3..28.0 rows=8)"], color: .green),
                .init(name: "捨てた行", lines: [" Rows Removed by Filter: 999992"], color: .red),
                .init(name: "ページ数", lines: [" Buffers: shared hit=10308"], color: .orange),
            ]),
            .init(title: "user_idのインデックスあり", parts: [
                .init(name: "読み方", lines: ["Bitmap Heap Scan on orders", " Bitmap Index Scan"], color: .blue),
                .init(name: "実際", lines: [" (actual time=0.03..0.04 rows=8)"], color: .green),
                .init(name: "ページ数", lines: [" Buffers: shared hit=8 read=3"], color: .orange),
            ]),
        ],
        steps: [
            .init(caption: "1行目は読み方を示します。Seq Scanは、テーブルを先頭から全部読みます。", message: 0, parts: [0]),
            .init(caption: "costとrowsは実行前の見積もり、actualは実行した結果です。timeの右の値が、終わるまでのミリ秒を表します。", message: 0, parts: [1, 2]),
            .init(caption: "8行を返すために、999,992行を読んで捨てました。インデックスで減らせる無駄は、この行に表れます。", message: 0, parts: [3]),
            .init(caption: "読んだページは10,308個です。1ページは8KBなので、約80MBを読んだことになります。", message: 0, parts: [4]),
            .init(caption: "インデックスを作ると、該当する行の場所を先に調べ、その行だけを読む形に変わりました。", message: 1, parts: [0]),
            .init(caption: "読んだページ（hit+read）は11個に減り、時間は28ミリ秒から0.04ミリ秒になりました。", message: 1, parts: [1, 2]),
        ]
    )
}
