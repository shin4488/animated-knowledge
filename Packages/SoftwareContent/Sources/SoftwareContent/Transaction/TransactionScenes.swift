import KnowledgeUI
import SwiftUI

/// トランザクションの記事に差し込むアニメーション。動作は PostgreSQL 16 の READ COMMITTED で確かめたもの
enum TransactionScenes {
    static let all: [KnowledgeScene] = [
        atomicity.scene(id: "tx-atomicity"),
        isolation.scene(id: "tx-isolation"),
        lostUpdate.scene(id: "tx-lost-update"),
        singleUpdate.scene(id: "tx-single-update"),
        rowLock.scene(id: "tx-row-lock"),
        optimistic.scene(id: "tx-optimistic"),
        uniqueness.scene(id: "tx-uniqueness"),
        deadlock.scene(id: "tx-deadlock"),
        deadlockPrevention.scene(id: "tx-deadlock-prevention"),
        longTransaction.scene(id: "tx-long"),
    ]

    private static let atomicity = BlockDiagram(
        blocks: [
            .init(id: "title", text: "トランザクションを使わない場合", x: 0, width: 1, y: 0, style: .label),
            .init(id: "appName", text: "アプリ", x: 0, width: 0.26, y: 28, style: .label),
            .init(id: "databaseName", text: "データベース", x: 0.64, width: 0.36, y: 28, style: .label),
            .init(id: "app", text: "300円を\n送金する", x: 0, width: 0.26, y: 56, lines: 6),
            // 2本の矢印を、口座と同じ高さから出すための、表示しない四角
            .init(id: "app1", text: "", x: 0, width: 0.26, y: 56),
            .init(id: "app2", text: "", x: 0, width: 0.26, y: 126),
            .init(id: "account1", text: "口座1：1,000円", x: 0.64, width: 0.36, y: 56),
            .init(id: "accountNote", text: "", x: 0.64, width: 0.36, y: 91, style: .note),
            .init(id: "account2", text: "口座2：0円", x: 0.64, width: 0.36, y: 126),
            .init(id: "result", text: "", x: 0, width: 1, y: 164, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "途中で止まると、片方だけが更新されます。", events: [
                .together([.link(from: "app1", to: "account1", .request, label: "300円を引く"), .text("account1", "口座1：700円", .request)]),
                .text("app", "途中で\n停止", .failure),
                .link(from: "app2", to: "account2", .failure, label: "300円を足す", isBlocked: true),
                .text("result", "300円が、どちらの口座にもない", .failure),
            ]),
            .init(caption: "確定の前に止まると、全部が取り消されます。", events: [
                .text("title", "トランザクションにまとめ、途中で止まった場合"),
                .text("app", "BEGIN\nまとめ始める", .request),
                .together([.link(from: "app1", to: "account1", .request, label: "300円を引く"), .text("account1", "口座1：700円", .note)]),
                .text("accountNote", "まだ確定していない", .note),
                .text("app", "途中で\n停止", .failure),
                .together([.text("account1", "口座1：1,000円", .response), .text("accountNote", "取り消して戻す", .response)]),
                .text("result", "どちらの口座も、始める前のまま\n（切断や、エラー後に取り消すROLLBACKでも同じ）", .response),
            ], startsNewPage: true),
            .init(caption: "最後まで進むと、2つが同時に確定します。", events: [
                .text("title", "トランザクションにまとめ、最後まで進んだ場合"),
                .text("app", "BEGIN\nまとめ始める", .request),
                .together([.link(from: "app1", to: "account1", .request, label: "300円を引く"), .text("account1", "口座1：700円", .note)]),
                .together([.link(from: "app2", to: "account2", .request, label: "300円を足す"), .text("account2", "口座2：300円", .note)]),
                .text("accountNote", "まだ確定していない", .note),
                .text("app", "COMMIT\n確定する", .response),
                .together([.mark(["account1", "account2"], .response), .text("accountNote", "2つとも確定", .response)]),
                .text("result", "全部行うか、1つも行わないかのどちらか（原子性）\n直後にサーバーが落ちても、失われない", .response),
            ], startsNewPage: true),
        ]
    )

    private static let isolation = SequenceDiagram(
        participants: ["処理A\n在庫を2回読む", "データベース", "処理B\n在庫を変える"],
        steps: [
            .init(caption: "1つのトランザクションの中で、2回読みます。", events: [
                .marker("分離レベル（見える範囲の設定）：READ COMMITTED"),
                .note(at: 0, "トランザクションを始める"),
                .message(from: 0, to: 1, "在庫を読む", tone: .request),
                .message(from: 1, to: 0, "10個", tone: .response),
            ]),
            .init(caption: "間に確定した変更が、途中で見えます。", events: [
                .message(from: 2, to: 1, "3個に変える", detail: "COMMITで確定", tone: .request),
                .message(from: 0, to: 1, "もう一度読む", tone: .request),
                .message(from: 1, to: 0, "3個", detail: "いま確定している値", tone: .note),
                .note(at: 0, "途中で値が変わった"),
            ]),
            .init(caption: "分離レベルを変えて、同じことをします。", events: [
                .marker("分離レベル（見える範囲の設定）：REPEATABLE READ"),
                .note(at: 0, "トランザクションを始める"),
                .message(from: 0, to: 1, "在庫を読む", tone: .request),
                .message(from: 1, to: 0, "10個", tone: .response),
            ], startsNewPage: true),
            .init(caption: "最初に読んだ時点の値を、見続けます。", events: [
                .message(from: 2, to: 1, "3個に変える", detail: "COMMITで確定", tone: .request),
                .message(from: 0, to: 1, "もう一度読む", tone: .request),
                .message(from: 1, to: 0, "10個", detail: "最初に読んだ時点", tone: .response),
                .note(at: 0, "終わるまで値が変わらない", tone: .response),
            ]),
        ]
    )

    /// 2つの処理が、1つの在庫を読み書きする図の四角。`Top` は上の矢印（読む、実行）、`Bottom` は下の矢印（書く、結果）の両端
    private static func stockBlocks(title: String) -> [BlockDiagram.Block] {
        let columns: [(id: String, name: String, x: Double, width: Double)] = [
            ("a", "処理A\n1個売る", 0, 0.28), ("stock", "データベース", 0.38, 0.24), ("b", "処理B\n1個売る", 0.72, 0.28),
        ]
        return [
            .init(id: "title", text: title, x: 0, width: 1, y: 0, style: .label),
            .init(id: "result", text: "", x: 0, width: 1, y: 136, style: .note, lines: 2),
        ] + columns.flatMap { column -> [BlockDiagram.Block] in
            [
                .init(id: column.id + "Name", text: column.name, x: column.x, width: column.width, y: 26, style: .label, lines: 2),
                .init(id: column.id, text: column.id == "stock" ? "在庫\n10個" : " ", x: column.x, width: column.width, y: 72, lines: 3),
                .init(id: column.id + "Top", text: "", x: column.x, width: column.width, y: 73),
                .init(id: column.id + "Bottom", text: "", x: column.x, width: column.width, y: 99),
            ]
        }
    }

    private static let lostUpdate = BlockDiagram(
        blocks: stockBlocks(title: "トランザクションを使い、同時に1個ずつ売る場合"),
        steps: [
            .init(caption: "書く前に、もう1つの処理が割り込みます。", events: [
                .together([.link(from: "stockTop", to: "aTop", .response, label: "読む"), .text("a", "10個", .response)]),
                .together([.link(from: "stockTop", to: "bTop", .response, label: "読む"), .text("b", "10個", .response)]),
            ]),
            .init(caption: "それぞれが計算して、書き戻します。", events: [
                .text("a", "10個\n10 − 1 = 9", .request),
                .together([.link(from: "aBottom", to: "stockBottom", .request, label: "書く"), .text("stock", "在庫\n9個", .request)]),
                .text("b", "10個\n10 − 1 = 9", .request),
                .together([.link(from: "bBottom", to: "stockBottom", .failure, label: "書く"), .text("stock", "在庫\n9個", .failure)]),
                .text("result", "Aの9個を、Bの9個で上書きした\nAが売った1個分が消える", .failure),
            ]),
            .init(caption: "2個売れたのに、1個しか減っていません。", events: [
                .text("stock", "在庫\n9個\n正しくは8個", .failure),
                .text("result", "これが、更新の消失（ロストアップデート）\n初期設定の分離レベルでは、エラーも出ない", .failure),
            ]),
        ]
    )

    private static let singleUpdate = BlockDiagram(
        blocks: stockBlocks(title: "計算と更新を、1つのUPDATEで行う場合"),
        steps: [
            .init(caption: "計算は、データベースの中で行います。", events: [
                .text("a", "1個減らす\nUPDATE", .request),
                .together([.link(from: "aTop", to: "stockTop", .request, label: "実行"), .text("stock", "在庫\n10 − 1 = 9\nAがロック中", .request)]),
            ]),
            .init(caption: "後のSQLは、先のSQLの確定を待ちます。", events: [
                .text("b", "1個減らす\nUPDATE", .request),
                .link(from: "bTop", to: "stockTop", .failure, label: "実行", isBlocked: true),
                .text("b", "1個減らす\nUPDATE\nAを待つ", .waiting),
            ]),
            .init(caption: "待った後に、更新後の値から計算します。", events: [
                .text("a", "1個減らす\nUPDATE"), .text("stock", "在庫\n10 − 1 = 9\nAがロック中"), .text("b", "1個減らす\nUPDATE\nAを待つ"),
                .together([.text("a", "COMMIT\n確定", .response), .text("stock", "在庫\n9個\nロックが外れた", .response)]),
                .together([.link(from: "bTop", to: "stockTop", .request, label: "実行"), .text("stock", "在庫\n9 − 1 = 8", .response), .text("b", "1個減らす\nUPDATE", .request)]),
                .text("result", "2個売れて、2個減った", .response),
            ], startsNewPage: true),
            .init(caption: "更新した件数で、在庫切れが分かります。", events: [
                .text("title", "在庫がないときに、同じUPDATEを行う場合"), .text("stock", "在庫\n0個"), .text("bName", ""), .text("b", ""),
                .text("a", "1個減らす\nUPDATE", .request),
                .together([.link(from: "aTop", to: "stockTop", .request, label: "実行"), .text("stock", "在庫\n0個\n変えない", .failure)]),
                .together([.link(from: "stockBottom", to: "aBottom", .failure, label: "0件"), .text("a", "在庫切れと\n判断する", .failure)]),
                .text("result", "条件の stock > 0 を満たす行がない\n→ 更新した件数が、0件になる", .note),
            ], startsNewPage: true),
        ]
    )

    private static let rowLock = BlockDiagram(
        blocks: stockBlocks(title: "悲観的ロック：FOR UPDATEで、行をロックして読む"),
        steps: [
            .init(caption: "先に来た処理が、行をロックして読みます。", events: [
                .text("a", "ロックして\n読みたい", .request),
                .text("stock", "在庫\n10個\nAがロック中", .note),
                .together([.link(from: "stockTop", to: "aTop", .response, label: "読む"), .text("a", "10個", .response)]),
            ]),
            .init(caption: "後から来た処理は、先の処理の終了を待ちます。", events: [
                .text("b", "ロックして\n読みたい", .request),
                .link(from: "bTop", to: "stockTop", .failure, label: "読む", isBlocked: true),
                .text("b", "ロックして\n読みたい\nAを待つ", .waiting),
                .text("result", "Aが終わるまで、ほかの処理は\n更新もロックもできない"),
            ]),
            .init(caption: "確定すると、ロックが外れます。", events: [
                .text("stock", "在庫\n10個\nAがロック中"), .text("a", "10個"), .text("b", "ロックして\n読みたい\nAを待つ"),
                .text("a", "10個\n10 − 1 = 9", .request),
                .together([.link(from: "aBottom", to: "stockBottom", .request, label: "書く"), .text("stock", "在庫\n9個\nAがロック中", .request)]),
                .together([.text("a", "COMMIT\n確定", .response), .text("stock", "在庫\n9個\nロックが外れた", .response)]),
            ], startsNewPage: true),
            .init(caption: "待っていた処理は、更新後の値を読みます。", events: [
                .together([.link(from: "stockTop", to: "bTop", .response, label: "読む"), .text("b", "9個", .response), .text("stock", "在庫\n9個\nBがロック中", .note)]),
                .text("b", "9個\n9 − 1 = 8", .request),
                .together([.link(from: "bBottom", to: "stockBottom", .request, label: "書く"), .text("stock", "在庫\n8個", .response)]),
                .text("result", "2個売れて、2個減った", .response),
            ]),
        ]
    )

    private static let optimistic = SequenceDiagram(
        participants: ["担当者A\n商品を編集する", "データベース\n商品の行", "担当者B\n商品を編集する"],
        steps: [
            .init(caption: "内容と一緒に、番号も画面に持たせます。", events: [
                .marker("楽観的ロック：保存するときに、競合を調べる"),
                .message(from: 1, to: 0, "商品の内容", detail: "バージョン番号 1", tone: .response),
                .message(from: 1, to: 2, "商品の内容", detail: "バージョン番号 1", tone: .response),
                .note(at: 1, "人が編集する間は長いので\n行をロックしない", tone: .waiting),
            ]),
            .init(caption: "読んだときのままなら、保存できます。", events: [
                .message(from: 0, to: 1, "保存", detail: "番号が1なら", tone: .request),
                .note(at: 1, "番号が1なので保存し、2に進める", tone: .response),
            ]),
            .init(caption: "変わっていたら、保存せずに知らせます。", events: [
                .marker("Bも、番号1の画面から保存する"),
                .message(from: 2, to: 1, "保存", detail: "番号が1なら", tone: .request),
                .note(at: 1, "もう2なので、保存しない\nAの変更は、消されずに残る"),
                .message(from: 1, to: 2, "更新 0件", tone: .failure),
                .note(at: 2, "アプリが競合と判断し\n先に変更されたと知らせる", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let uniqueness = SequenceDiagram(
        participants: ["処理A\n1回目のボタン", "データベース\n配ったクーポン", "処理B\n2回目のボタン"],
        steps: [
            .init(caption: "2つの処理が、同時に確認します。", events: [
                .note(at: 1, "クーポンは1人1枚\n同じ利用者がボタンを2回押した"),
                .marker("持っていないか確認してから、追加する場合"),
                .message(from: 0, to: 1, "持っている?", tone: .request),
                .message(from: 1, to: 0, "まだない", tone: .response),
                .message(from: 2, to: 1, "持っている?", tone: .request),
                .message(from: 1, to: 2, "まだない", tone: .response),
            ]),
            .init(caption: "どちらも、追加に進んでしまいます。", events: [
                .message(from: 0, to: 1, "1枚追加", tone: .request),
                .message(from: 2, to: 1, "1枚追加", tone: .request),
                .note(at: 1, "1人1枚のはずが、2枚になった\nまだない行は、ロックできない", tone: .failure),
            ]),
            .init(caption: "データベースが、2枚目を断ります。", events: [
                .marker("一意制約（同じ値の登録を断る設定）を付ける場合"),
                .message(from: 0, to: 1, "1枚追加", tone: .request),
                .note(at: 1, "1枚目を登録", tone: .response),
                .message(from: 2, to: 1, "1枚追加", tone: .request),
                .note(at: 1, "同じ利用者の行がもうある", tone: .failure),
                .message(from: 1, to: 2, "重複エラー", tone: .failure),
                .note(at: 1, "同時に追加しても、1枚のまま", tone: .response),
            ], startsNewPage: true),
        ]
    )

    /// 2つの処理が、2つの口座の行を取り合う図の四角
    private static func accountBlocks(title: String, a: String, b: String) -> [BlockDiagram.Block] {
        [
            .init(id: "title", text: title, x: 0, width: 1, y: 0, style: .label),
            .init(id: "account1", text: "口座1\n空き", x: 0.37, width: 0.26, y: 30, lines: 2),
            .init(id: "a", text: a, x: 0, width: 0.27, y: 106, lines: 2),
            .init(id: "center", text: "", x: 0.33, width: 0.34, y: 106, style: .note, lines: 2),
            .init(id: "b", text: b, x: 0.73, width: 0.27, y: 106, lines: 2),
            .init(id: "account2", text: "口座2\n空き", x: 0.37, width: 0.26, y: 182, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 232, style: .note),
            // 途中で止まる矢印の文字が処理の四角に重ならないよう、処理Aの下の辺と処理Bの上の辺から引くための、表示しない四角
            .init(id: "aBottom", text: "", x: 0.2, width: 0, y: 134),
            .init(id: "bTop", text: "", x: 0.8, width: 0, y: 92),
            // 右の処理の矢印を、左の処理の矢印と対称に引くための、表示しない四角
            .init(id: "bLeft", text: "", x: 0.73, width: 0, y: 106, lines: 2),
            .init(id: "account1Right", text: "", x: 0.63, width: 0, y: 30, lines: 2),
            .init(id: "account2Right", text: "", x: 0.63, width: 0, y: 182, lines: 2),
        ]
    }

    private static let deadlock = BlockDiagram(
        blocks: accountBlocks(title: "2つの処理が、逆の順にロックする場合", a: "処理A\n1から2へ送金", b: "処理B\n2から1へ送金"),
        steps: [
            .init(caption: "それぞれが、最初の口座をロックします。", events: [
                .together([.link(from: "a", to: "account1", .request, label: "更新"), .text("account1", "口座1\nAがロック中", .request)]),
                .together([.link(from: "bLeft", to: "account2Right", .note, label: "更新"), .text("account2", "口座2\nBがロック中", .note)]),
                .text("result", "ロック中の口座は、ほかの処理が更新できない"),
            ]),
            .init(caption: "次に、相手がロックした口座が必要です。", events: [
                .together([.link(from: "aBottom", to: "account2", .failure, label: "更新", isBlocked: true), .text("a", "処理A\nBを待つ", .waiting)]),
                .together([.link(from: "bTop", to: "account1Right", .failure, label: "更新", isBlocked: true), .text("b", "処理B\nAを待つ", .waiting)]),
                .text("center", "互いに待ち\n先に進めない", .failure),
                .text("result", "この状態を、デッドロックと呼ぶ", .failure),
            ]),
            .init(caption: "データベースが、片方を失敗させます。", events: [
                .text("account1", "口座1\nAがロック中"), .text("account2", "口座2\nBがロック中"), .text("a", "処理A\nBを待つ"), .text("b", "処理B\nAを待つ"),
                .text("center", "データベースが\n検出し、Aを止める", .note),
                .together([.text("a", "処理A\nエラーで終了", .failure), .text("account1", "口座1\n空き")]),
                .together([.link(from: "bLeft", to: "account1Right", .response, label: "更新"), .text("account1", "口座1\nBがロック中", .response), .mark(["account2"], .response), .text("b", "処理B\n先へ進む", .response)]),
                .text("result", "Aのロックが外れたので、Bは進める", .response),
            ], startsNewPage: true),
        ]
    )

    private static let deadlockPrevention = BlockDiagram(
        blocks: accountBlocks(title: "どの処理も、番号の小さい順にロックする場合", a: "処理A\n1から2へ送金", b: "処理B\n2から1へ送金"),
        steps: [
            .init(caption: "先に来た処理が、口座1をロックします。", events: [
                .together([.link(from: "a", to: "account1", .request, label: "ロック"), .text("account1", "口座1\nAがロック中", .request)]),
            ]),
            .init(caption: "逆向きの送金でも、口座1から始めます。", events: [
                .together([.link(from: "bTop", to: "account1Right", .failure, label: "ロック", isBlocked: true), .text("b", "処理B\nAを待つ", .waiting)]),
                .text("result", "Bは口座2をロックしていないので、Aは待たない"),
            ]),
            .init(caption: "先の処理は、待たずに最後まで進めます。", events: [
                .together([.link(from: "a", to: "account2", .request, label: "ロック"), .text("account2", "口座2\nAがロック中", .request)]),
                .together([.text("a", "処理A\n送金を確定", .response), .text("account1", "口座1\nロックが外れた", .response), .text("account2", "口座2\nロックが外れた", .response), .text("result", "")]),
            ]),
            .init(caption: "終わると、待っていた処理が進みます。", events: [
                .text("a", "処理A\n送金を確定"), .text("b", "処理B\nAを待つ"),
                .together([.link(from: "bLeft", to: "account1Right", .note, label: "ロック"), .text("account1", "口座1\nBがロック中", .note)]),
                .together([.link(from: "bLeft", to: "account2Right", .note, label: "ロック"), .text("account2", "口座2\nBがロック中", .note)]),
                .text("b", "処理B\n続きを実行", .response),
                .text("result", "待つのはBだけで、互いに待つことはない", .response),
            ], startsNewPage: true),
        ]
    )

    private static let longTransaction: BlockDiagram = {
        /// 左端に行の名前を書き、右側の横の位置と長さを時刻に合わせる
        let origin = 0.24, end = 86.0
        func x(_ time: Double) -> Double { origin + (1 - origin) * time / end }
        func bar(_ id: String, _ time: ClosedRange<Double>, y: CGFloat, lines: Int = 1, style: BlockDiagram.Block.Style = .box) -> BlockDiagram.Block {
            .init(id: id, text: "", x: x(time.lowerBound), width: x(time.upperBound) - x(time.lowerBound) - 0.004, y: y, style: style, lines: lines)
        }
        /// 決まった時刻から矢印を引くための、表示しない四角
        func point(_ id: String, at time: Double, y: CGFloat, lines: Int = 1) -> BlockDiagram.Block {
            .init(id: id, text: "", x: x(time) - 0.01, width: 0.02, y: y, lines: lines)
        }
        func name(_ id: String, _ text: String, y: CGFloat) -> BlockDiagram.Block {
            .init(id: id, text: text, x: 0, width: origin - 0.01, y: y, style: .label, lines: 2)
        }
        let apiY: CGFloat = 35, aY: CGFloat = 92, rowY: CGFloat = 148, bY: CGFloat = 220
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "トランザクションの中で、APIを呼ぶ場合", x: 0, width: 1, y: 0, style: .label),
                name("apiName", "決済API\n外部のサービス", y: apiY - 7),
                name("aName", "処理A\n注文を決済する", y: aY),
                name("rowName", "データベース\n注文の行", y: rowY - 7),
                name("bName", "処理B\n同じ行を使う", y: bY - 7),
                bar("api", 14 ... 60, y: apiY),
                bar("aStart", 0 ... 14, y: aY, lines: 2),
                bar("aWait", 14 ... 60, y: aY, lines: 2),
                bar("aEnd", 60 ... 74, y: aY, lines: 2),
                bar("locked", 0 ... 74, y: rowY),
                bar("lockedStart", 0 ... 14, y: rowY),
                bar("unlocked", 14 ... 60, y: rowY),
                bar("lockedEnd", 60 ... 74, y: rowY),
                bar("bWait", 20 ... 74, y: bY),
                bar("bLate", 74 ... 86, y: bY),
                bar("bEarly", 20 ... 34, y: bY),
                bar("bNote", 36 ... 86, y: bY, style: .note),
                point("a14", at: 15, y: aY, lines: 2), point("api14", at: 15, y: apiY),
                point("a60", at: 59, y: aY, lines: 2), point("api60", at: 59, y: apiY),
                point("b20", at: 27, y: bY), point("row20", at: 27, y: rowY),
                point("row74", at: 76, y: rowY), point("b74", at: 76, y: bY),
                .init(id: "axis", text: "→ 時間", x: 0, width: 0.23, y: 256, style: .label),
                .init(id: "result", text: "", x: 0.24, width: 0.76, y: 256, style: .note),
            ],
            steps: [
                .init(caption: "応答を待つ間も、行のロックが続きます。", events: [
                    .together([.text("aStart", "更新", .note), .text("locked", "確定するまで、ロックしたまま", .note)]),
                    .together([.link(from: "a14", to: "api14", .request, label: "呼ぶ"), .text("api", "決済する", .request), .text("aWait", "応答を待つ", .waiting)]),
                    .together([.link(from: "b20", to: "row20", .failure, label: "更新したい", isBlocked: true), .text("bWait", "ロックが外れるまで待つ", .waiting)]),
                ]),
                .init(caption: "確定するまで、ほかの処理は進めません。", events: [
                    .together([.link(from: "api60", to: "a60", .response, label: "応答"), .text("aEnd", "確定", .response)]),
                    .together([.link(from: "row74", to: "b74", .response, label: "外れる"), .text("bLate", "更新", .response)]),
                    .text("result", "APIが遅いほど、Bも長く待つ", .failure),
                ]),
                .init(caption: "先に確定すると、ロックは短く済みます。", events: [
                    .text("title", "先に確定してから、APIを呼ぶ場合"),
                    .together([.text("aStart", "受付\n確定", .response), .text("lockedStart", "ロック", .note)]),
                    .together([
                        .link(from: "a14", to: "api14", .request, label: "呼ぶ"), .text("api", "決済する", .request),
                        .text("aWait", "応答を待つ", .waiting), .text("unlocked", "ロックしていない", .response),
                    ]),
                    .together([.link(from: "b20", to: "row20", .response), .text("bEarly", "更新", .response)]),
                    .text("bNote", "待たずに終わる", .response),
                    .together([.link(from: "api60", to: "a60", .response, label: "応答"), .text("aEnd", "結果\n保存", .response), .text("lockedEnd", "ロック", .note)]),
                    .text("result", "APIが遅くても、Bは待たない", .response),
                ], startsNewPage: true),
            ]
        )
    }()
}
