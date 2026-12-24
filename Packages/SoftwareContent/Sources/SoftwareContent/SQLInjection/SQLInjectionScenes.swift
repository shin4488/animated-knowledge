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

    private static let concat = InjectionDiagram(
        outputTitle: "データベースに届くSQL",
        resultTitle: "データベースの結果",
        pages: [
            .init(
                caption: "利用者42が、自分の注文を商品名で検索します。アプリは、入力した「本」を引用符の間に連結して、SQLを作ります。",
                input: "本",
                lines: [
                    [.init(text: "SELECT id, item FROM orders")],
                    [.init(text: "WHERE user_id = 42")],
                    [.init(text: "AND item = '"), .init(text: "本", role: .value), .init(text: "'")],
                ],
                verdict: "入力は、値のまま",
                results: [("1001 本", .response)]
            ),
            .init(
                caption: "O'Reillyを検索すると、入力の中の引用符で値が終わります。残りのReillyはSQLとして読まれ、構文エラーになります。",
                input: "O'Reilly",
                lines: [
                    [.init(text: "SELECT id, item FROM orders")],
                    [.init(text: "WHERE user_id = 42")],
                    [.init(text: "AND item = '"), .init(text: "O", role: .value), .init(text: "'Reilly", role: .command), .init(text: "'")],
                ],
                verdict: "入力の一部が、SQLになった",
                results: [("構文エラー", .failure)]
            ),
            .init(
                caption: "続きが正しいSQLになる入力なら、エラーにならずに実行されます。OR '1'='1' が条件に加わり、他人の注文1002も返ります。",
                input: "' OR '1'='1",
                lines: [
                    [.init(text: "SELECT id, item FROM orders")],
                    [.init(text: "WHERE user_id = 42")],
                    [.init(text: "AND item = '"), .init(text: "' OR '1'='1", role: .command), .init(text: "'")],
                ],
                verdict: "入力が、SQLの条件になった",
                results: [("1001 本", .response), ("1002 靴", .failure), ("1003 鞄", .response)]
            ),
        ]
    )

    private static let login = InjectionDiagram(
        outputTitle: "データベースに届くSQL",
        resultTitle: "ログインの結果",
        pages: [
            .init(
                caption: "名前とパスワードの照合を、1つのSQLで行うログインです。adminという名前だけを知っていても、パスワードが違えば0件です。",
                input: "admin",
                lines: [
                    [.init(text: "SELECT id, role FROM users")],
                    [.init(text: "WHERE name = '"), .init(text: "admin", role: .value), .init(text: "' AND pw = 'x'")],
                ],
                verdict: "入力は、値のまま",
                results: [("0件：ログインできない", .response)]
            ),
            .init(
                caption: "SQLでは、-- から行の終わりまでがコメントです。パスワードの条件が消え、名前だけで管理者としてログインできます。",
                input: "admin' --",
                lines: [
                    [.init(text: "SELECT id, role FROM users")],
                    [.init(text: "WHERE name = '"), .init(text: "admin", role: .value), .init(text: "' --", role: .command), .init(text: "' AND pw = 'x'")],
                ],
                verdict: "後ろの条件が、コメントになった",
                results: [("1件：adminとしてログイン", .failure)]
            ),
        ]
    )

    private static let union = BlockDiagram(
        blocks: [
            .init(id: "sql", text: "", x: 0, width: 1, y: 0),
            .init(id: "tableHead", text: "データベースのテーブル", x: 0, width: 0.38, y: 38, style: .label),
            .init(id: "screenHead", text: "注文の一覧の画面", x: 0.5, width: 0.5, y: 38, style: .label),
            .init(id: "orders", text: "orders 注文", x: 0, width: 0.38, y: 64),
            .init(id: "users", text: "users 利用者", x: 0, width: 0.38, y: 112),
            .init(id: "row0", text: " ", x: 0.5, width: 0.5, y: 64),
            .init(id: "row1", text: " ", x: 0.5, width: 0.5, y: 96),
            .init(id: "row2", text: " ", x: 0.5, width: 0.5, y: 128),
        ],
        steps: [
            .init(caption: "注文の一覧の画面は、SQLの結果を、受け取った行のまま並べます。ふだんは、ordersテーブルの行だけが届きます。", events: [
                .text("sql", "SELECT id, item FROM orders …"),
                .mark(["orders"], .request),
                .link(from: "orders", to: "row0", .response),
                .text("row0", "1001 本"), .mark(["row0"], .response),
            ]),
            .init(caption: "UNIONは、2つのSELECTの結果をつなげる構文です。入力から加えられると、利用者のメールアドレスが、注文として並びます。", events: [
                .text("sql", "… UNION SELECT id, email FROM users"), .mark(["sql"], .failure),
                .mark(["users"], .failure),
                .link(from: "users", to: "row0", .failure), .link(from: "users", to: "row1", .failure), .link(from: "users", to: "row2", .failure),
                .text("row0", "1 admin@example.com"), .text("row1", "42 sato@example.com"), .text("row2", "43 ito@example.com"),
                .mark(["row0", "row1", "row2"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.45),
        ]
    )

    private static let blind = SequenceDiagram(
        participants: ["攻撃者", "アプリ", "データベース"],
        steps: [
            .init(caption: "メールアドレスが、登録済みかどうかだけを答える画面です。データベースの値は、画面に1文字も出ません。", events: [
                .message(from: 0, to: 1, "admin@…", tone: .request),
                .message(from: 1, to: 0, "登録済み", tone: .response),
            ]),
            .init(caption: "入力から「パスワードのハッシュがaで始まる」という条件を加えます。成り立たないので0件になり、答えが「未登録」に変わります。", events: [
                .message(from: 0, to: 1, "+ aで始まる", tone: .failure),
                .message(from: 1, to: 2, "条件つきのSQL", tone: .failure),
                .message(from: 2, to: 1, "0件", tone: .waiting),
                .message(from: 1, to: 0, "未登録", tone: .waiting),
            ], secondsPerEvent: 0.7),
            .init(caption: "文字を変えて繰り返し、「登録済み」に戻った文字が答えです。画面に出ない値も、1文字ずつ分かります。", events: [
                .message(from: 0, to: 1, "+ hで始まる", tone: .failure),
                .message(from: 1, to: 0, "登録済み", tone: .failure),
                .note(at: 0, "1文字目は h", tone: .failure),
            ]),
        ]
    )

    private static let tree = BlockDiagram(
        blocks: [
            .init(id: "sqlHead", text: "データベースに届いたSQLの条件", x: 0, width: 1, y: 0, style: .label),
            .init(id: "sql", text: "", x: 0, width: 1, y: 26),
            .init(id: "treeHead", text: "データベースが決めた条件の形", x: 0, width: 1, y: 66, style: .label),
            .init(id: "or", text: "", x: 0.4, width: 0.3, y: 94),
            .init(id: "and1", text: "", x: 0.2, width: 0.3, y: 144),
            .init(id: "always", text: "", x: 0.68, width: 0.32, y: 144),
            .init(id: "user1", text: "", x: 0, width: 0.38, y: 194),
            .init(id: "item1", text: "", x: 0.42, width: 0.3, y: 194),
            .init(id: "and2", text: "", x: 0.32, width: 0.36, y: 94),
            .init(id: "user2", text: "", x: 0.02, width: 0.4, y: 144),
            .init(id: "item2", text: "", x: 0.56, width: 0.4, y: 144),
            .init(id: "value1", text: "", x: 0.02, width: 0.4, y: 194),
            .init(id: "value2", text: "", x: 0.56, width: 0.4, y: 194),
        ],
        steps: [
            .init(caption: "連結すると、データベースに届くのは、できあがった1つの文字列だけです。どこまでが入力だったのかは、伝わりません。", events: [
                .text("sql", "user_id = 42 AND item = '' OR '1'='1'"), .mark(["sql"], .failure),
            ]),
            .init(caption: "条件の形は、届いた文字列から決まります。入力の中のORが一番上になり、右側がいつも成り立つので、全員の行が返ります。", events: [
                .text("or", "OR"), .mark(["or"], .failure),
                .link(from: "or", to: "and1", .waiting), .text("and1", "AND"),
                .link(from: "and1", to: "user1", .waiting), .text("user1", "user_id = 42"),
                .link(from: "and1", to: "item1", .waiting), .text("item1", "item = ''"),
                .link(from: "or", to: "always", .failure), .text("always", "'1'='1'"), .mark(["always"], .failure),
            ], secondsPerEvent: 0.3),
            .init(caption: "プレースホルダーを使うと、値の場所に$1と$2を置いたSQLだけで、先に形を決めます。入力は、まだ届いていません。", events: [
                .text("sql", "user_id = $1 AND item = $2"), .mark(["sql"], .request),
                .text("and2", "AND"),
                .link(from: "and2", to: "user2", .waiting), .text("user2", "user_id = $1"),
                .link(from: "and2", to: "item2", .waiting), .text("item2", "item = $2"),
            ], startsNewPage: true, secondsPerEvent: 0.45),
            .init(caption: "値は、形が決まった後に、$1と$2の場所へ入ります。ORを含む文字列でも、itemと比べる1つの値になるだけです。", events: [
                .text("value1", "42"), .link(from: "value1", to: "user2", .response), .mark(["value1"], .response),
                .text("value2", "' OR '1'='1"), .link(from: "value2", to: "item2", .response), .mark(["value2"], .response),
            ], secondsPerEvent: 0.5),
        ]
    )

    private static let binding = SequenceDiagram(
        participants: ["アプリの中の\nライブラリ", "データベース"],
        steps: [
            .init(caption: "データベース側で組み込む場合です。ライブラリは、先に、$1を置いたSQLだけを送り、条件の形を決めさせます。", events: [
                .note(at: 0, "SQLと値を受け取る"),
                .message(from: 0, to: 1, "SQL", detail: "item = $1", tone: .request),
                .note(at: 1, "形を決める"),
            ]),
            .init(caption: "次に、値を別のメッセージで送ります。値の中の引用符は、SQLとして読まれません。", events: [
                .message(from: 0, to: 1, "値", detail: "' OR '1'='1", tone: .request),
                .message(from: 1, to: 0, "0件", tone: .response),
            ]),
            .init(caption: "ライブラリが組み込む場合です。値の中の引用符を2つ重ねて文字として扱われる形にし、完成したSQLを1回で送ります。", events: [
                .note(at: 0, "SQLと値を受け取る"),
                .note(at: 0, "' を '' に変えて組み込む"),
                .message(from: 0, to: 1, "完成したSQL", detail: "item = ''' OR ''1''=''1'", tone: .request),
                .note(at: 1, "形を決める"),
                .message(from: 1, to: 0, "0件", tone: .response),
            ], startsNewPage: true, secondsPerEvent: 0.7),
        ]
    )

    private static let orderBy: BlockDiagram = {
        func rows(_ values: [String], _ tone: DiagramTone) -> [BlockDiagram.Event] {
            values.indices.map { .text("row\($0)", values[$0]) } + [.mark(["row0", "row1", "row2"], tone)]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "inputHead", text: "入力", x: 0, width: 0.5, y: 0, style: .label),
                .init(id: "input", text: "", x: 0, width: 0.5, y: 24),
                .init(id: "list", text: "", x: 0, width: 0.5, y: 74),
                .init(id: "sql", text: "", x: 0, width: 0.5, y: 124),
                .init(id: "resultHead", text: "結果の順番", x: 0.62, width: 0.38, y: 0, style: .label),
                .init(id: "row0", text: "", x: 0.62, width: 0.38, y: 24),
                .init(id: "row1", text: "", x: 0.62, width: 0.38, y: 56),
                .init(id: "row2", text: "", x: 0.62, width: 0.38, y: 88),
                .init(id: "note", text: "", x: 0.56, width: 0.44, y: 124, style: .label),
            ],
            steps: [
                .init(caption: "並び順の列をプレースホルダーで渡すと、列名ではなく、priceという文字になります。どの行も同じ値で比べるため、並び替わりません。", events: [
                    .text("input", "price"), .mark(["input"], .note),
                    .link(from: "input", to: "sql", .request),
                    .text("sql", "ORDER BY $1"),
                ] + rows(["本 1200円", "靴 8000円", "鞄 5000円"], .waiting) + [
                    .text("note", "並び替わらない"), .mark(["note"], .failure),
                ], secondsPerEvent: 0.4),
                .init(caption: "使える並び順を、コードに一覧で書いておきます。入力は一覧から選ぶためだけに使い、SQLには、コードに書いた文字だけを入れます。", events: [
                    .text("input", "price"), .mark(["input"], .note),
                    .link(from: "input", to: "list", .request),
                    .text("list", "一覧：price DESC"), .mark(["list"], .response),
                    .link(from: "list", to: "sql", .response),
                    .text("sql", "ORDER BY price DESC"),
                ] + rows(["靴 8000円", "鞄 5000円", "本 1200円"], .response), startsNewPage: true, secondsPerEvent: 0.4),
                .init(caption: "一覧にない入力は、既定の並び順にします。どのような入力でも、その文字がSQLに入ることはありません。", events: [
                    .text("input", "price, (SELECT …)"), .mark(["input"], .failure),
                    .link(from: "input", to: "list", .request),
                    .text("list", "一覧にない → 既定"), .mark(["list"], .note),
                    .link(from: "list", to: "sql", .response),
                    .text("sql", "ORDER BY id"),
                ] + rows(["本 1200円", "靴 8000円", "鞄 5000円"], .response), startsNewPage: true, secondsPerEvent: 0.4),
            ]
        )
    }()

    private static let orm = MessageDiagram(
        messages: [
            .init(title: "連結になる書き方", parts: [
                .init(name: "Rails", lines: [#"where("name = '#{name}'")"#], color: .red),
                .init(name: "Django", lines: [#"raw(f"… name = '{name}'")"#], color: .red),
                .init(name: "Prisma", lines: ["$queryRawUnsafe(`… ${name}`)"], color: .red),
            ]),
            .init(title: "値として渡す書き方", parts: [
                .init(name: "Rails", lines: ["where(name: name)"], color: .green),
                .init(name: "Django", lines: [#"raw("… name = %s", [name])"#], color: .green),
                .init(name: "Prisma", lines: ["$queryRaw`… ${name}`"], color: .green),
            ]),
        ],
        steps: [
            .init(caption: "条件やSQLを文字列で受け取る機能があります。そこへ入力を連結すると、ORMを使わない場合と同じように攻撃されます。", message: 0, parts: [0, 1, 2]),
            .init(caption: "項目名と値を分けて渡すか、値の場所に%sなどを置き、値を引数で渡します。", message: 1, parts: [0, 1]),
            .init(caption: "Prismaの$queryRawは、連結に見えますが、${name}を値として分けて渡します。Unsafeの付くほうに変えると、ただの連結になります。", message: 1, parts: [2]),
        ]
    )

    private static let stored = SequenceDiagram(
        participants: ["利用者", "登録", "データ\nベース", "夜間の\n集計"],
        steps: [
            .init(caption: "名前の欄に、SQLの一部を登録します。登録の処理はプレースホルダーを使っているので、文字のまま保存されます。", events: [
                .message(from: 0, to: 1, "名前", tone: .request),
                .message(from: 1, to: 2, "値で保存", tone: .request),
                .note(at: 2, "名前：x' OR '1'='1", tone: .response),
            ]),
            .init(caption: "夜間の集計が、その名前を読み出します。自分のデータベースの値なので安全だと考え、次のSQLに連結しています。", events: [
                .message(from: 2, to: 3, "名前", tone: .request),
                .note(at: 3, "SQLに連結", tone: .failure),
            ]),
            .init(caption: "ここで初めて、名前の中のORが条件になります。1人分を集計するはずが、全員の行が返ります。", events: [
                .message(from: 3, to: 2, "ORの条件", tone: .failure),
                .message(from: 2, to: 3, "全員の行", tone: .failure),
            ]),
        ]
    )

    private static let privilege: BlockDiagram = {
        let targets = [("orders", "orders 注文"), ("users", "users 利用者"), ("salaries", "salaries 給与"), ("drop", "テーブルの削除")]
        return BlockDiagram(
            blocks: [
                .init(id: "roleHead", text: "接続に使うユーザー", x: 0, width: 0.42, y: 24, style: .label),
                .init(id: "role", text: "", x: 0.04, width: 0.34, y: 50),
                .init(id: "result", text: "", x: 0, width: 0.42, y: 88, style: .label),
            ] + targets.indices.map {
                .init(id: targets[$0].0, text: targets[$0].1, x: 0.6, width: 0.4, y: CGFloat($0) * 38)
            },
            steps: [
                .init(caption: "アプリが管理者のユーザーで接続していると、注文の検索に対策の漏れが1つあるだけで、給与のテーブルまで読まれ、テーブルも消されます。", events: [
                    .text("role", "管理者"), .mark(["role"], .failure),
                ] + targets.map { .link(from: "role", to: $0.0, .failure) } + [
                    .mark(targets.map(\.0), .failure),
                    .text("result", "すべてに届く"), .mark(["result"], .failure),
                ], secondsPerEvent: 0.4),
                .init(caption: "アプリ用のユーザーに、使うテーブルと操作だけを許可します。許可していないものは、SQLが届いてもデータベースが断ります。", events: [
                    .text("role", "アプリ用"), .mark(["role"], .response),
                    .link(from: "role", to: "salaries", .failure, isBlocked: true),
                    .link(from: "role", to: "drop", .failure, isBlocked: true),
                    .mark(["salaries", "drop"], .response),
                    .text("result", "範囲が狭くなる"), .mark(["result"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.6),
                .init(caption: "ただし、アプリが使うテーブルは読まれます。被害の範囲を狭める設定なので、プレースホルダーの代わりにはなりません。", events: [
                    .link(from: "role", to: "orders", .failure),
                    .link(from: "role", to: "users", .failure),
                    .mark(["orders", "users"], .failure),
                ]),
            ]
        )
    }()

    private static let errorMessage = SequenceDiagram(
        participants: ["利用者", "アプリ", "データベース"],
        steps: [
            .init(caption: "データベースのエラー文には、読み出した値が含まれることがあります。図では、数値への変換に失敗したパスワードのハッシュが含まれています。", events: [
                .message(from: 1, to: 2, "SQL", tone: .failure),
                .message(from: 2, to: 1, "エラー", detail: #"…: "hash-a""#, tone: .failure),
            ]),
            .init(caption: "エラーをそのまま画面に出すと、一覧に行が出ない画面からでも、値を読まれます。", events: [
                .message(from: 1, to: 0, "エラーの全文", detail: #"…: "hash-a""#, tone: .failure),
            ]),
            .init(caption: "詳しい内容はサーバーのログに残し、画面には番号だけを出します。問い合わせがあれば、番号からログを探せます。", events: [
                .message(from: 1, to: 2, "SQL", tone: .failure),
                .message(from: 2, to: 1, "エラー", detail: #"…: "hash-a""#, tone: .failure),
                .note(at: 1, "3f9a21c4としてログに残す"),
                .message(from: 1, to: 0, "失敗しました", detail: "番号 3f9a21c4", tone: .response),
            ], startsNewPage: true),
        ]
    )
}
