import KnowledgeUI
import SwiftUI

/// SQLインジェクションの記事に差し込むアニメーション。SQL の結果とエラー、送信の順序は、PostgreSQL 16 で確かめたもの
enum SQLInjectionScenes {
    static let all: [KnowledgeScene] = [
        concat.scene(id: "sqli-concat"),
        login.scene(id: "sqli-login"),
        union.scene(id: "sqli-union"),
        blind.scene(id: "sqli-blind"),
        tree.scene(id: "sqli-tree"),
        binding.scene(id: "sqli-binding"),
        orderBy.scene(id: "sqli-order-by"),
        orm.scene(id: "sqli-orm"),
        stored.scene(id: "sqli-stored"),
        privilege.scene(id: "sqli-privilege"),
        errorMessage.scene(id: "sqli-error"),
    ]

    private static let concat: BlockDiagram = {
        /// 入力が入る前のSQL。値の場所を空けておく
        func template(_ title: String) -> [BlockDiagram.Event] {
            [
                .text("title", title), .text("sqlHead", "アプリが作るSQL"), .text("sql", "SELECT id, item FROM orders\nWHERE user_id = 42"),
                .text("prefix", "AND item = '"), .text("slot", " "), .text("suffix", "'"), .text("inputHead", "入力した商品名"),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "sqlHead", text: "", x: 0, width: 0.36, y: 26, style: .label),
                .init(id: "sql", text: "", x: 0, width: 0.67, y: 50, lines: 2),
                .init(id: "owner", text: "", x: 0.7, width: 0.3, y: 50, style: .note, lines: 2),
                .init(id: "prefix", text: "", x: 0, width: 0.3, y: 94),
                .init(id: "slot", text: "", x: 0.31, width: 0.3, y: 94),
                .init(id: "value", text: "", x: 0.31, width: 0.07, y: 94),
                .init(id: "rest", text: "", x: 0.385, width: 0.225, y: 94),
                .init(id: "suffix", text: "", x: 0.62, width: 0.05, y: 94),
                .init(id: "inputHead", text: "", x: 0, width: 0.3, y: 156, style: .label),
                .init(id: "input", text: "", x: 0.31, width: 0.3, y: 156),
                .init(id: "verdict", text: "", x: 0, width: 1, y: 190, style: .note, lines: 2),
                .init(id: "resultHead", text: "", x: 0, width: 1, y: 238, style: .label),
                .init(id: "row0", text: "", x: 0, width: 0.32, y: 262, lines: 2),
                .init(id: "row1", text: "", x: 0.34, width: 0.32, y: 262, lines: 2),
                .init(id: "row2", text: "", x: 0.68, width: 0.32, y: 262, lines: 2),
            ],
            steps: [
                .init(caption: "アプリは、入力をSQLの中に連結します。", events: template("ふつうの検索") + [
                    .text("owner", "利用者42の\n注文だけを返す", .waiting),
                    .text("input", "本", .note),
                    .together([.link(from: "input", to: "slot", .request, label: "連結する"), .text("slot", "本", .response)]),
                    .text("verdict", "入力は、' と ' の間に収まり\n商品名と比べる値になる", .response),
                    .together([.text("resultHead", "返る行"), .text("row1", "1001 本\n自分の注文", .response)]),
                ], startsNewPage: true),
                .init(caption: "攻撃でない名前でも、エラーになることがあります。", events: template("引用符 ' を含む名前の検索") + [
                    .text("input", "O'Reilly", .note),
                    .together([
                        .link(from: "input", to: "slot", .request, label: "連結する"), .text("slot", ""),
                        .text("value", "O", .response), .text("rest", "'Reilly", .failure),
                    ]),
                    .text("verdict", "入力の ' を、SQLの引用符と区別できない\n→ 値は O で終わり、残りをSQLとして読む", .failure),
                    .together([.text("resultHead", "結果"), .text("row1", "構文エラー", .failure)]),
                ], startsNewPage: true),
                .init(caption: "続きが正しいSQLになると、実行されます。", events: template("攻撃：条件を足す入力") + [
                    .text("input", "' OR '1'='1", .note),
                    .together([.link(from: "input", to: "slot", .request, label: "連結する"), .text("slot", "' OR '1'='1", .failure)]),
                    .text("verdict", "「または '1'='1'」が条件に加わる\nいつも成り立つので、全員の行が当てはまる", .failure),
                    .text("owner", "利用者42だけの\n条件が効かない", .failure),
                    .together([
                        .text("resultHead", "返る行"), .text("row0", "1001 本\n自分の注文", .response),
                        .text("row1", "1002 靴\n他人の注文", .failure), .text("row2", "1003 鞄\n自分の注文", .response),
                    ]),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let login = BlockDiagram(
        blocks: [
            .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
            .init(id: "sqlHead", text: "アプリが作るSQL", x: 0, width: 0.36, y: 26, style: .label),
            .init(id: "sql", text: "SELECT id, role FROM users", x: 0, width: 0.65, y: 50),
            .init(id: "prefix", text: "WHERE name = '", x: 0, width: 0.34, y: 80),
            .init(id: "value", text: " ", x: 0.35, width: 0.15, y: 80),
            .init(id: "suffix", text: "", x: 0.51, width: 0.34, y: 80),
            .init(id: "comment", text: "", x: 0.51, width: 0.12, y: 80),
            .init(id: "ignored", text: "", x: 0.64, width: 0.34, y: 80),
            .init(id: "nameHead", text: "名前の入力", x: 0, width: 0.29, y: 142, style: .label),
            .init(id: "name", text: "", x: 0.295, width: 0.26, y: 142),
            .init(id: "passwordHead", text: "パスワード", x: 0.57, width: 0.22, y: 142, style: .label),
            .init(id: "password", text: "", x: 0.79, width: 0.21, y: 142),
            .init(id: "verdict", text: "", x: 0, width: 1, y: 176, style: .note, lines: 3),
            .init(id: "resultHead", text: "", x: 0, width: 1, y: 238, style: .label),
            .init(id: "result", text: "", x: 0, width: 1, y: 262),
        ],
        steps: [
            .init(caption: "パスワードが違えば、ログインできません。", events: [
                .text("title", "管理者の名前だけを知っている人が、ログインを試す"), .text("suffix", "' AND pw = ' '"),
                .together([.text("name", "admin", .note), .text("password", "x 間違い", .note)]),
                .together([
                    .link(from: "name", to: "value", .request, label: "連結"), .text("value", "admin", .response),
                    .link(from: "password", to: "suffix", .request), .text("suffix", "' AND pw = 'x'"),
                ]),
                .text("verdict", "名前とパスワードの両方が合う行を探す\n→ パスワードが違うので、合う行がない", .response),
                .together([.text("resultHead", "ログインの結果"), .text("result", "0件：ログインできない", .response)]),
            ], startsNewPage: true),
            .init(caption: "パスワードを知らなくても、ログインできます。", events: [
                .text("title", "攻撃：名前の後ろに ' -- を付ける"), .text("ignored", "' AND pw = 'x'"), .text("password", "x 間違い"),
                .text("name", "admin' --", .note),
                .together([
                    .link(from: "name", to: "value", .request, label: "連結"),
                    .link(from: "name", to: "comment", .request),
                    .text("value", "admin", .response), .text("comment", "' --", .failure),
                ]),
                .together([.mark(["ignored"], .waiting), .text("verdict", "入力の ' で、名前の値が終わる\n標準のSQLでは、-- から行末までがコメント\n→ パスワードの条件が消える", .failure)]),
                .together([.text("resultHead", "ログインの結果"), .text("result", "1件：管理者adminとしてログイン", .failure)]),
            ], startsNewPage: true),
            .init(caption: "パスワードは、アプリの中で確かめます。", events: [
                .text("title", "正しい形：SQLの条件にするのは、名前だけ"), .text("sql", "SELECT id, hash FROM users"),
                .text("prefix", "WHERE name ="), .text("value", "$1"), .text("name", "admin"), .text("password", "x 間違い"),
                .together([.link(from: "name", to: "value", .response, label: "値として渡す"), .mark(["value"], .response)]),
                .text("verdict", "この形でも、名前を連結すると、\n攻撃者の選んだ行を返される\n→ プレースホルダー（$1）で渡す", .note),
                .text("verdict", "保存してあるハッシュ（元に戻せない形の値）を\n取り出し、入力したパスワードと\nアプリの中で照合する", .response),
                .together([.text("resultHead", "ログインの結果"), .text("result", "照合に失敗：ログインできない", .response)]),
            ], startsNewPage: true),
        ]
    )

    private static let union = BlockDiagram(
        blocks: [
            .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
            .init(id: "sql", text: "SELECT id, item FROM orders …", x: 0, width: 1, y: 26),
            .init(id: "added", text: "", x: 0, width: 1, y: 56),
            .init(id: "sqlNote", text: "", x: 0, width: 1, y: 56, style: .note),
            .init(id: "addedNote", text: "", x: 0, width: 1, y: 86, style: .note),
            .init(id: "tableHead", text: "テーブル", x: 0, width: 0.3, y: 122, style: .label),
            .init(id: "screenHead", text: "注文の一覧の画面", x: 0.54, width: 0.46, y: 122, style: .label),
            .init(id: "orders", text: "orders\n注文", x: 0, width: 0.3, y: 146, lines: 2),
            .init(id: "users", text: "users\n利用者", x: 0, width: 0.3, y: 200, lines: 2),
            .init(id: "row0", text: " ", x: 0.54, width: 0.46, y: 146),
            .init(id: "row1", text: " ", x: 0.54, width: 0.46, y: 180),
            .init(id: "row2", text: " ", x: 0.54, width: 0.46, y: 214),
            .init(id: "result", text: "", x: 0, width: 1, y: 252, style: .note),
        ],
        steps: [
            .init(caption: "画面は、SQLの結果をそのまま並べます。", events: [
                .text("title", "ふだんの検索"),
                .together([.mark(["sql"], .request), .text("sqlNote", "注文のテーブルだけを読むSQL", .request)]),
                .together([.link(from: "orders", to: "row0", .response, label: "注文の行"), .mark(["orders"], .response), .text("row0", "1001 本", .response)]),
                .text("result", "届いた行を、注文として表示する", .response),
            ], startsNewPage: true),
            .init(caption: "入力に書いたSELECTも、一緒に実行されます。", events: [
                .text("title", "攻撃：入力から、別のSELECTを加える"), .text("sql", "SELECT id, item FROM orders … item = ''"),
                .text("added", "UNION SELECT id, email FROM users", .failure),
                .text("addedNote", "UNION：2つのSELECTの結果をつなげる", .failure),
            ], startsNewPage: true),
            .init(caption: "画面は、注文かどうかを区別できません。", events: [
                .text("orders", "orders\n該当は0件", .waiting),
                .together([
                    .mark(["users"], .failure),
                    .link(from: "users", to: "row0", .failure), .link(from: "users", to: "row1", .failure), .link(from: "users", to: "row2", .failure),
                    .text("row0", "1 admin@example.com", .failure), .text("row1", "42 sato@example.com", .failure), .text("row2", "43 ito@example.com", .failure),
                ]),
                .text("result", "注文の一覧に、全員のメールアドレスが並ぶ", .failure),
            ]),
        ]
    )

    private static let blind = SequenceDiagram(
        participants: ["攻撃者", "アプリ\n登録済みか答える", "データベース\nハッシュを保存"],
        steps: [
            .init(caption: "データベースの値が、画面に出ない例です。", events: [
                .message(from: 0, to: 1, "admin@…", detail: "登録済みか調べる", tone: .request),
                .message(from: 1, to: 0, "登録済み", tone: .response),
                .note(at: 1, "答えは「登録済み」か「未登録」だけ\nデータベースの値は、画面に出さない", tone: .response),
            ]),
            .init(caption: "条件を加えて、答えの変化を見ます。", events: [
                .marker("攻撃：入力から、SQLの条件を加える"),
                .message(from: 0, to: 1, "admin@…", detail: "＋パスワードの\nハッシュが\naで始まる", tone: .failure),
                .message(from: 1, to: 2, "条件つきのSQL", tone: .failure),
                .message(from: 2, to: 1, "0件", detail: "aで始まらない", tone: .waiting),
                .message(from: 1, to: 0, "未登録", detail: "答えが変わった", tone: .waiting),
                .note(at: 0, "1文字目は a ではない", tone: .waiting),
            ], startsNewPage: true),
            .init(caption: "答えだけから、値を1文字ずつ読めます。", events: [
                .marker("文字を変えて繰り返す"),
                .message(from: 0, to: 1, "admin@…", detail: "＋ハッシュが\nhで始まる", tone: .failure),
                .message(from: 1, to: 2, "条件つきのSQL", tone: .failure),
                .message(from: 2, to: 1, "1件", detail: "hで始まる", tone: .failure),
                .message(from: 1, to: 0, "登録済み", detail: "答えが戻った", tone: .failure),
                .note(at: 0, "1文字目は h と分かる", tone: .failure),
                .marker("2文字目からも同じ：画面に出ない値が分かる"),
            ], startsNewPage: true),
            .init(caption: "答えが同じでも、かかった時間で分かります。", events: [
                .marker("いつも同じ答えを返す画面の場合"),
                .message(from: 0, to: 1, "admin@…", detail: "＋ハッシュが\nhで始まるなら\n5秒待つ", tone: .failure),
                .message(from: 1, to: 2, "条件つきのSQL", tone: .failure),
                .note(at: 2, "hで始まるので\n5秒待つ", tone: .failure),
                .message(from: 1, to: 0, "いつもの答え", detail: "5秒遅れた", tone: .failure),
                .note(at: 0, "1文字目は h と分かる", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let tree = BlockDiagram(
        blocks: [
            .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label, lines: 2),
            .init(id: "sql", text: "", x: 0, width: 1, y: 40),
            .init(id: "sqlNote", text: "", x: 0, width: 1, y: 70, style: .note),
            .init(id: "treeHead", text: "", x: 0, width: 1, y: 110, style: .label),
            .init(id: "or", text: "", x: 0.4, width: 0.32, y: 134, lines: 2),
            .init(id: "and1", text: "", x: 0.2, width: 0.32, y: 200, lines: 2),
            .init(id: "always", text: "", x: 0.66, width: 0.34, y: 200, lines: 2),
            .init(id: "user1", text: "", x: 0, width: 0.35, y: 266),
            .init(id: "item1", text: "", x: 0.4, width: 0.28, y: 266),
            .init(id: "and2", text: "", x: 0.32, width: 0.36, y: 134, lines: 2),
            .init(id: "user2", text: "", x: 0, width: 0.42, y: 200),
            .init(id: "item2", text: "", x: 0.58, width: 0.42, y: 200),
            .init(id: "value1", text: "", x: 0, width: 0.42, y: 266),
            .init(id: "value2", text: "", x: 0.58, width: 0.42, y: 266),
            .init(id: "result", text: "", x: 0, width: 1, y: 304, style: .note),
        ],
        steps: [
            .init(caption: "連結すると、1つの文字列だけが届きます。", events: [
                .text("title", "入力 ' OR '1'='1 を連結した場合\nデータベースに届く、SQLの条件"),
                .text("sql", "user_id = 42 AND item = '' OR '1'='1'", .failure),
                .text("sqlNote", "どこからどこまでが入力かは、伝わらない", .failure),
            ], startsNewPage: true),
            .init(caption: "入力の中のORで、条件の形が変わります。", events: [
                .text("treeHead", "届いた文字列から決まった、条件の形"),
                .text("or", "OR\nどちらかでよい", .failure),
                .together([.link(from: "or", to: "and1", .waiting), .text("and1", "AND\n両方が必要")]),
                .together([
                    .link(from: "and1", to: "user1", .waiting), .text("user1", "user_id = 42"),
                    .link(from: "and1", to: "item1", .waiting), .text("item1", "item = ''"),
                ]),
                .together([.link(from: "or", to: "always", .failure), .text("always", "'1'='1'\nいつも成り立つ", .failure)]),
                .text("result", "右側だけで条件を満たし、全員の行が返る", .failure),
            ]),
            .init(caption: "入力が届く前に、条件の形を決めます。", events: [
                .text("title", "プレースホルダーを使う場合\nデータベースに先に届く、SQLの条件"),
                .text("sql", "user_id = $1 AND item = $2", .request),
                .text("sqlNote", "$1 と $2 は、後で値が入る場所", .request),
                .together([
                    .text("treeHead", "値が届く前に決まった、条件の形"), .text("and2", "AND\n両方が必要"),
                    .link(from: "and2", to: "user2", .waiting), .text("user2", "user_id = $1"),
                    .link(from: "and2", to: "item2", .waiting), .text("item2", "item = $2"),
                ]),
            ], startsNewPage: true),
            .init(caption: "後から届く値では、形は変わりません。", events: [
                .together([.text("value1", "42", .response), .link(from: "value1", to: "user2", .response, label: "$1 に入る")]),
                .together([.text("value2", "' OR '1'='1", .response), .link(from: "value2", to: "item2", .response, label: "$2 に入る")]),
                .text("result", "OR も、itemと比べる文字になるだけ", .response),
            ]),
        ]
    )

    private static let binding = SequenceDiagram(
        participants: ["ライブラリ\nアプリの中で動く", "データベース"],
        steps: [
            .init(caption: "SQLを先に送り、条件の形を決めさせます。", events: [
                .marker("方式1：データベースが値を入れる（前の図）"),
                .note(at: 0, "アプリから\nSQLと値を受け取る", tone: .waiting),
                .message(from: 0, to: 1, "SQLだけを送る", detail: "item = $1", tone: .request),
                .note(at: 1, "条件の形を決める", tone: .request),
            ]),
            .init(caption: "値は、SQLとは別に送ります。", events: [
                .message(from: 0, to: 1, "値を送る", detail: "' OR '1'='1", tone: .request),
                .note(at: 1, "$1 の場所に入れる\n値の ' は、SQLとして読まない", tone: .response),
                .message(from: 1, to: 0, "0件", detail: "この商品名の注文はない", tone: .response),
            ]),
            .init(caption: "ライブラリが、値を安全な形に変えます。", events: [
                .marker("方式2：ライブラリが値を入れる"),
                .note(at: 0, "アプリから\nSQLと値を受け取る", tone: .waiting),
                .note(at: 0, "値の ' を、文字と分かる形に変えて入れる\n（この例では '' と重ねる）", tone: .request),
                .message(from: 0, to: 1, "完成したSQLを送る", detail: "item = ''' OR ''1''=''1'", tone: .request),
                .note(at: 1, "条件の形を決める\n入力は、1つの値のまま", tone: .response),
                .message(from: 1, to: 0, "0件", detail: "この商品名の注文はない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let orderBy: BlockDiagram = {
        func rows(_ values: [String], _ tone: DiagramTone, _ note: String, _ noteTone: DiagramTone) -> [BlockDiagram.Event] {
            [.together([.text("resultHead", "返る順番")] + values.indices.map { .text("row\($0)", values[$0], tone) }), .text("resultNote", note, noteTone)]
        }
        let list = "price → price DESC\nnew → id DESC"
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "inputHead", text: "入力：並べる列", x: 0, width: 0.56, y: 24, style: .label),
                .init(id: "input", text: "", x: 0, width: 0.56, y: 48),
                .init(id: "list", text: "", x: 0, width: 0.56, y: 110, lines: 2),
                .init(id: "sql", text: "", x: 0, width: 0.56, y: 186),
                .init(id: "sqlNote", text: "", x: 0, width: 0.56, y: 218, style: .note, lines: 2),
                .init(id: "resultHead", text: "", x: 0.64, width: 0.36, y: 24, style: .label),
                .init(id: "row0", text: "", x: 0.64, width: 0.36, y: 48),
                .init(id: "row1", text: "", x: 0.64, width: 0.36, y: 80),
                .init(id: "row2", text: "", x: 0.64, width: 0.36, y: 112),
                .init(id: "resultNote", text: "", x: 0.64, width: 0.36, y: 144, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "列名は、値としては渡せません。", events: [
                    .text("title", "プレースホルダーで渡すと"),
                    .text("input", "price", .note),
                    .together([.link(from: "input", to: "sql", .request, label: "値として渡す"), .text("sql", "ORDER BY $1")]),
                    .text("sqlNote", "price列ではなく、「price」\nという文字で並べる", .failure),
                ] + rows(["本 1200円", "靴 8000円", "鞄 5000円"], .waiting, "どの行も同じ文字\n並び替わらない", .failure), startsNewPage: true),
                .init(caption: "使える並び順を、コードに書いておきます。", events: [
                    .text("title", "コードに書いた一覧から選ぶと"), .text("list", list),
                    .text("input", "price", .note),
                    .together([.link(from: "input", to: "list", .request, label: "一覧から探す"), .mark(["list"], .response)]),
                    .together([.link(from: "list", to: "sql", .response, label: "一覧の文字を入れる"), .text("sql", "ORDER BY price DESC", .response)]),
                    .text("sqlNote", "SQLに入るのは\nコードに書いた文字だけ", .response),
                ] + rows(["靴 8000円", "鞄 5000円", "本 1200円"], .response, "価格の高い順に\n並び替わる", .response), startsNewPage: true),
                .init(caption: "一覧にない入力は、SQLに入りません。", events: [
                    .text("title", "一覧にない、攻撃の入力でも"), .text("list", list),
                    .text("input", "price, (SELECT …)", .failure),
                    .together([.link(from: "input", to: "list", .request, label: "一覧から探す"), .text("list", "一覧にない\n→ 既定の id を使う", .note)]),
                    .together([.link(from: "list", to: "sql", .response, label: "コードの文字を入れる"), .text("sql", "ORDER BY id", .response)]),
                    .text("sqlNote", "攻撃の文字は\nSQLに入らない", .response),
                ] + rows(["本 1200円", "靴 8000円", "鞄 5000円"], .response, "既定の順番で\n返る", .response), startsNewPage: true),
            ]
        )
    }()

    private static let orm: MessageDiagram = {
        func library(_ title: String, unsafe: String, reason: String, safe: String, method: String) -> MessageDiagram.Message {
            .init(title: title, parts: [
                .init(name: "危険", lines: [unsafe], color: .red, note: reason),
                .init(name: "安全", lines: [safe], color: .green, note: method),
            ])
        }
        return MessageDiagram(
            messages: [
                library(
                    "Rails（Ruby）",
                    unsafe: #"where("name = '#{name}'")"#, reason: "入力 name を、条件の文字列に連結している",
                    safe: "where(name: name)", method: "項目名と値を、分けて渡している"
                ),
                library(
                    "Django（Python）",
                    unsafe: #"raw(f"… name = '{name}'")"#, reason: "入力 name を、SQLの文字列に連結している",
                    safe: #"raw("… name = %s", [name])"#, method: "値の場所に %s を置き、値は引数で渡している"
                ),
                library(
                    "Prisma（Node.js）",
                    unsafe: "$queryRawUnsafe(`… ${name}`)", reason: "Unsafe の付くほうは、ただの連結になる",
                    safe: "$queryRaw`… ${name}`", method: "連結に見えるが、値として分けて渡している"
                ),
            ],
            steps: [
                .init(caption: "条件を文字列で渡すとき、入力の連結は危険です。", message: 0, parts: [0]),
                .init(caption: "ふつうのメソッドは、値を分けて渡します。", message: 0, parts: [1]),
                .init(caption: "SQLを文字列で渡す機能でも、連結は危険です。", message: 1, parts: [0]),
                .init(caption: "SQLを書くときも、値を分けて渡せます。", message: 1, parts: [1]),
                .init(caption: "よく似た名前の、2つの機能があります。", message: 2, parts: [0]),
                .init(caption: "見た目ではなく、機能の名前で見分けます。", message: 2, parts: [1]),
            ]
        )
    }()

    private static let stored = SequenceDiagram(
        participants: ["登録の処理\n値として渡す", "データベース", "夜間の集計\nSQLに連結する"],
        steps: [
            .init(caption: "登録するときは、何も起きません。", events: [
                .note(at: 0, "利用者が入力した名前\nx' OR '1'='1", tone: .failure),
                .message(from: 0, to: 1, "名前を保存", detail: "プレースホルダー\nを使う", tone: .request),
                .note(at: 1, "入力した文字のまま保存\nSQLとしては読まれない", tone: .response),
            ]),
            .init(caption: "保存した名前を、別の処理が使います。", events: [
                .marker("夜になり、1人分を集計する"),
                .message(from: 1, to: 2, "名前", detail: "x' OR '1'='1", tone: .request),
                .note(at: 2, "自分のデータベースの値だから\n安全だと考えて、SQLに連結", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "ここで初めて、攻撃が成立します。", events: [
                .message(from: 2, to: 1, "集計のSQL", detail: "name = 'x'\nOR '1'='1'", tone: .failure),
                .note(at: 1, "名前の中の OR が、条件になる", tone: .failure),
                .message(from: 1, to: 2, "全員の行", detail: "本来は1人分", tone: .failure),
                .note(at: 2, "SQLを組み立てる、ここで防ぐ\n保存した値も、値として渡す", tone: .response),
            ]),
        ]
    )

    private static let privilege: BlockDiagram = {
        let targets = [("orders", "orders 注文"), ("users", "users 利用者"), ("salaries", "salaries 給与"), ("drop", "テーブルの削除")]
        func reach(_ index: Int, _ result: String) -> [BlockDiagram.Event] {
            [.link(from: "role", to: targets[index].0, .failure), .text(targets[index].0, "\(targets[index].1)\n\(result)", .failure)]
        }
        func refuse(_ index: Int) -> [BlockDiagram.Event] {
            [
                .link(from: "role", to: targets[index].0, .failure, isBlocked: true),
                .text(targets[index].0, "\(targets[index].1)\n許可がないので断る", .response),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "attack", text: "攻撃のSQL\n対策の漏れから入る", x: 0, width: 0.36, y: 30, lines: 2),
                .init(id: "role", text: "", x: 0, width: 0.36, y: 118, lines: 2),
                .init(id: "roleNote", text: "", x: 0, width: 0.36, y: 164, style: .note, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 224, style: .note),
            ] + targets.indices.map {
                .init(id: targets[$0].0, text: targets[$0].1, x: 0.58, width: 0.42, y: 30 + CGFloat($0) * 46, lines: 2)
            },
            steps: [
                .init(caption: "接続に使うユーザーで、被害が変わります。", events: [
                    .text("title", "アプリが、データベースの管理者で接続する場合"),
                    .text("role", "管理者"),
                    .text("roleNote", "すべての操作を\n許可されている", .failure),
                    .together([.mark(["attack"], .failure), .link(from: "attack", to: "role", .failure, label: "このユーザーで実行"), .mark(["role"], .failure)]),
                    .together(reach(0, "読まれる") + reach(1, "読まれる") + reach(2, "読まれる")),
                    .together(reach(3, "消される")),
                    .text("result", "対策の漏れが1つあるだけで、すべてに届く", .failure),
                ], startsNewPage: true),
                .init(caption: "許可していない操作は、断られます。", events: [
                    .text("title", "アプリ用のユーザーで、データベースに接続する場合"),
                    .text("role", "アプリ用"),
                    .text("roleNote", "使うテーブルと\n操作だけを許可", .response),
                    .together([.mark(["attack"], .failure), .link(from: "attack", to: "role", .failure, label: "このユーザーで実行"), .mark(["role"], .response)]),
                    .together(refuse(2)),
                    .together(refuse(3)),
                ], startsNewPage: true),
                .init(caption: "アプリが使うテーブルは、読まれます。", events: [
                    .together(reach(0, "読まれる") + reach(1, "読まれる")),
                    .text("result", "被害は減るが残る → プレースホルダーも必要", .note),
                ]),
            ]
        )
    }()

    private static let errorMessage = SequenceDiagram(
        participants: ["画面\n攻撃者も使う", "アプリ", "データベース"],
        steps: [
            .init(caption: "エラーの文に、値が含まれることがあります。", events: [
                .marker("エラーをそのまま画面に出す場合"),
                .message(from: 0, to: 1, "攻撃の入力", tone: .failure),
                .message(from: 1, to: 2, "攻撃のSQL", detail: "パスワードの\nハッシュを\n数値に変える", tone: .failure),
                .note(at: 2, "数値ではないので失敗", tone: .failure),
                .message(from: 2, to: 1, "エラー", detail: #"…: "hash-a""#, tone: .failure),
                .note(at: 1, "読み出したハッシュ hash-a が\nエラーの文に入っている", tone: .failure),
            ]),
            .init(caption: "行が画面に出ない場合でも、値を読まれます。", events: [
                .message(from: 1, to: 0, "エラーの全文", detail: #"…: "hash-a""#, tone: .failure),
                .note(at: 0, "攻撃者がハッシュを読める", tone: .failure),
            ]),
            .init(caption: "詳しい内容は、サーバーに残します。", events: [
                .marker("番号だけを画面に出す場合"),
                .message(from: 0, to: 1, "攻撃の入力", tone: .failure),
                .message(from: 1, to: 2, "攻撃のSQL", tone: .failure),
                .message(from: 2, to: 1, "エラー", detail: #"…: "hash-a""#, tone: .failure),
                .note(at: 1, "全文は、サーバーのログに残す\n番号 3f9a21c4 を付ける", tone: .response),
                .message(from: 1, to: 0, "失敗しました", detail: "番号 3f9a21c4", tone: .response),
                .note(at: 0, "ハッシュは分からない", tone: .response),
                .note(at: 1, "問い合わせの番号から\nログを探せる", tone: .response),
            ], startsNewPage: true),
            .init(caption: "エラーを隠すだけでは、攻撃は止まりません。", events: [
                .marker("エラーを隠し、連結が残っている場合"),
                .message(from: 0, to: 1, "攻撃の入力", tone: .failure),
                .message(from: 1, to: 2, "攻撃のSQL", tone: .failure),
                .message(from: 1, to: 0, "答え", detail: "エラーは隠す", tone: .failure),
                .note(at: 0, "答えの違いや、かかった時間から\nハッシュを読める", tone: .failure),
                .note(at: 1, "先に、SQLの連結を直す", tone: .response),
            ], startsNewPage: true),
        ]
    )
}
