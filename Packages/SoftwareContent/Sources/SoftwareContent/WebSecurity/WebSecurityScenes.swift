import KnowledgeUI
import SwiftUI

/// Webアプリの攻撃と対策の記事に差し込むアニメーション。SQL の結果は PostgreSQL 16、Cookie・XSS・CSP の動作は Chrome 159 で確かめたもの
enum WebSecurityScenes {
    static let all: [KnowledgeScene] = [
        overview.scene(id: "ws-overview"),
        sqlInjection.scene(id: "ws-sql-injection"),
        xssFlow.scene(id: "ws-xss-flow"),
        xssEscape.scene(id: "ws-xss-escape"),
        csp.scene(id: "ws-csp"),
        csrfFlow.scene(id: "ws-csrf-flow"),
        sameSite.scene(id: "ws-same-site"),
        csrfToken.scene(id: "ws-csrf-token"),
        ssrfFlow.scene(id: "ws-ssrf-flow"),
        ssrfCheck.scene(id: "ws-ssrf-check"),
        review.scene(id: "ws-review"),
    ]

    private static let overview = BlockDiagram(
        blocks: [
            .init(id: "input", text: "入力", x: 0, width: 0.24, y: 60),
            .init(id: "app", text: "アプリ", x: 0.36, width: 0.24, y: 60),
            .init(id: "database", text: "データベース", x: 0.7, width: 0.3, y: 0),
            .init(id: "databaseNote", text: "", x: 0.67, width: 0.33, y: 26, style: .label),
            .init(id: "browser", text: "閲覧者の画面", x: 0.7, width: 0.3, y: 60),
            .init(id: "browserNote", text: "", x: 0.67, width: 0.33, y: 86, style: .label),
            .init(id: "internal", text: "内部サーバー", x: 0.7, width: 0.3, y: 120),
            .init(id: "internalNote", text: "", x: 0.67, width: 0.33, y: 146, style: .label),
            .init(id: "evil", text: "別サイト", x: 0, width: 0.24, y: 180),
            .init(id: "victim", text: "ブラウザ", x: 0.36, width: 0.24, y: 180),
            .init(id: "victimNote", text: "", x: 0.28, width: 0.4, y: 206, style: .label),
            .init(id: "guard", text: "", x: 0, width: 0.6, y: 0, style: .label),
        ],
        steps: [
            .init(caption: "入力をSQLの一部にすると、データベースへの命令を書き換えられます。SQLインジェクションです。", events: [
                .link(from: "input", to: "app", .request),
                .link(from: "app", to: "database", .failure),
                .mark(["database"], .failure),
                .text("databaseNote", "SQLインジェクション"),
                .mark(["databaseNote"], .failure),
            ], secondsPerEvent: 0.5),
            .init(caption: "入力をHTMLの一部にすると、ほかの利用者の画面でスクリプトが動きます。XSS（クロスサイトスクリプティング）です。", events: [
                .link(from: "app", to: "browser", .failure),
                .mark(["browser"], .failure),
                .text("browserNote", "XSS"),
                .mark(["browserNote"], .failure),
            ], secondsPerEvent: 0.5),
            .init(caption: "入力されたURLへアプリが接続すると、外からは届かない内部のサーバーに届きます。SSRF（サーバーサイドリクエストフォージェリ）です。", events: [
                .link(from: "app", to: "internal", .failure),
                .mark(["internal"], .failure),
                .text("internalNote", "SSRF"),
                .mark(["internalNote"], .failure),
            ], secondsPerEvent: 0.5),
            .init(caption: "CSRF（クロスサイトリクエストフォージェリ）では、別サイトが、ログイン中のブラウザにリクエストを送らせます。", events: [
                .link(from: "evil", to: "victim", .failure),
                .link(from: "victim", to: "app", .failure),
                .mark(["victim"], .failure),
                .text("victimNote", "CSRF"),
                .mark(["victimNote"], .failure),
            ], secondsPerEvent: 0.5),
            .init(caption: "防ぐ場所は、入力を渡す直前と、リクエストを受け取った直後です。渡す先ごとに、方法が違います。", events: [
                .mark(["app"], .response),
                .text("guard", "アプリの出入り口で防ぐ"),
                .mark(["guard"], .response),
                .link(from: "app", to: "database", .response),
                .text("databaseNote", "プレースホルダー"),
                .link(from: "app", to: "browser", .response),
                .text("browserNote", "エスケープ"),
                .link(from: "app", to: "internal", .response),
                .text("internalNote", "接続先の確認"),
                .link(from: "victim", to: "app", .response),
                .text("victimNote", "送り元の確認"),
                .mark(["databaseNote", "browserNote", "internalNote", "victimNote"], .response),
            ], startsNewPage: true, secondsPerEvent: 0.35),
        ]
    )

    private static let sqlInjection = InjectionDiagram(
        outputTitle: "データベースに届くSQL",
        resultTitle: "返る注文",
        pages: [
            .init(
                caption: "利用者42が、自分の注文を商品名で検索します。入力した「本」は、引用符の中の値として扱われます。",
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
                caption: "入力に引用符があると、値がそこで終わり、続きがSQLの条件になります。「または 1=1」が加わり、他人の注文1002も返ります。",
                input: "' OR '1'='1",
                lines: [
                    [.init(text: "SELECT id, item FROM orders")],
                    [.init(text: "WHERE user_id = 42")],
                    [.init(text: "AND item = '"), .init(text: "' OR '1'='1", role: .command), .init(text: "'")],
                ],
                verdict: "入力が、SQLの条件になった",
                results: [("1001 本", .response), ("1002 靴", .failure), ("1003 鞄", .response)]
            ),
            .init(
                caption: "プレースホルダー（?）を使うと、SQLの形を先に決め、値は別に渡します。同じ入力を送っても、そういう名前の商品を探すだけになります。",
                input: "' OR '1'='1",
                lines: [
                    [.init(text: "SELECT id, item FROM orders")],
                    [.init(text: "WHERE user_id = ? AND item = ?")],
                    [.init(text: "値: 42, "), .init(text: "' OR '1'='1", role: .value)],
                ],
                verdict: "入力は、値のまま",
                results: [("0件", .response)]
            ),
        ]
    )

    private static let xssFlow = SequenceDiagram(
        participants: ["攻撃者", "アプリ", "閲覧者の\nブラウザ"],
        steps: [
            .init(caption: "攻撃者が、レビューの欄に、スクリプトを含む文字列を投稿します。アプリは、そのまま保存します。", events: [
                .message(from: 0, to: 1, "投稿", detail: "<img onerror=…>", tone: .failure),
                .note(at: 1, "レビューとして保存"),
            ]),
            .init(caption: "閲覧者が商品のページを開きます。保存した文字列がHTMLの一部になり、閲覧者のブラウザで動きます。", events: [
                .message(from: 2, to: 1, "GET /items/7", tone: .request),
                .message(from: 1, to: 2, "HTML", tone: .failure),
                .note(at: 2, "スクリプトが動く", tone: .failure),
            ]),
            .init(caption: "動いたスクリプトは、アプリ自身のものと区別されません。閲覧者のCookieで操作を送り、画面の内容を外へ送れます。", events: [
                .message(from: 2, to: 1, "POST /email", detail: "Cookieあり", tone: .failure),
                .message(from: 2, to: 0, "画面の内容", tone: .failure),
            ]),
        ]
    )

    private static let xssEscape = InjectionDiagram(
        outputTitle: "ブラウザに届くHTML",
        resultTitle: "ブラウザの動き",
        pages: [
            .init(
                caption: "レビューの文字列を、HTMLの中に入れて返します。ふつうの文字なら、そのまま表示されます。",
                input: "おいしい",
                lines: [[.init(text: "<p>")], [.init(text: "  "), .init(text: "おいしい", role: .value)], [.init(text: "</p>")]],
                verdict: "入力は、文字のまま",
                results: [("「おいしい」と表示", .response)]
            ),
            .init(
                caption: "タグを入力すると、ブラウザはHTMLとして解釈します。画像の読み込みに失敗すると、onerrorに書いた処理が動きます。",
                input: "<img src=x onerror=…>",
                lines: [[.init(text: "<p>")], [.init(text: "  "), .init(text: "<img src=x onerror=…>", role: .command)], [.init(text: "</p>")]],
                verdict: "入力が、HTMLの要素になった",
                results: [("onerrorの処理を実行", .failure)]
            ),
            .init(
                caption: "出力するときに、<を&lt;に、>を&gt;に変えます。ブラウザは要素を作らず、入力した文字をそのまま表示します。",
                input: "<img src=x onerror=…>",
                lines: [[.init(text: "<p>")], [.init(text: "  "), .init(text: "&lt;img src=x onerror=…&gt;", role: .value)], [.init(text: "</p>")]],
                verdict: "入力は、文字のまま",
                results: [("<img src=x onerror=…> と表示", .response)]
            ),
        ]
    )

    private static let csp: BlockDiagram = {
        let rows = [("own", "nonce=r4nd のapp.js"), ("inline", "入り込んだonerror"), ("external", "別サイトのe.js")]
        return BlockDiagram(
            blocks: [
                .init(id: "header", text: "CSPなし", x: 0, width: 1, y: 0),
                .init(id: "sourceHead", text: "ページの中のスクリプト", x: 0, width: 0.58, y: 40, style: .label),
                .init(id: "resultHead", text: "ブラウザの動き", x: 0.7, width: 0.3, y: 40, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 68 + CGFloat(index) * 38
                return [
                    .init(id: rows[index].0, text: rows[index].1, x: 0, width: 0.58, y: y),
                    .init(id: rows[index].0 + "Result", text: "", x: 0.74, width: 0.26, y: y),
                ]
            },
            steps: [
                .init(caption: "何も指定しないと、ページの中のスクリプトはすべて動きます。ブラウザは、どれがアプリのものか区別できません。", events: rows.flatMap { row -> [BlockDiagram.Event] in
                    let tone: DiagramTone = row.0 == "own" ? .response : .failure
                    return [.link(from: row.0, to: row.0 + "Result", tone), .text(row.0 + "Result", "実行"), .mark([row.0 + "Result"], tone)]
                }, secondsPerEvent: 0.35),
                .init(caption: "CSPで、許可する値（nonce）をヘッダーに書きます。同じ値を付けたスクリプトだけが動きます。", events: [
                    .text("header", "script-src 'nonce-r4nd'"),
                    .mark(["header"], .request),
                    .link(from: "own", to: "ownResult", .response),
                    .text("ownResult", "実行"),
                    .mark(["ownResult"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.5),
                .init(caption: "入り込んだスクリプトには、この値がないため、ブラウザが止めます。値はレスポンスごとに変えるので、攻撃者は前もって書けません。", events: ["inline", "external"].flatMap { id -> [BlockDiagram.Event] in
                    [.link(from: id, to: id + "Result", .failure, isBlocked: true), .text(id + "Result", "止める"), .mark([id + "Result"], .response)]
                }, secondsPerEvent: 0.5),
            ]
        )
    }()

    private static let csrfFlow = SequenceDiagram(
        participants: ["別サイト", "ブラウザ", "アプリ"],
        steps: [
            .init(caption: "利用者がアプリにログインし、ブラウザがCookieを保存します。Cookieは、SameSite=Noneで発行されています。", events: [
                .message(from: 1, to: 2, "ログイン", tone: .request),
                .message(from: 2, to: 1, "Set-Cookie", tone: .response),
                .note(at: 1, "Cookieを保存"),
            ]),
            .init(caption: "同じブラウザで、別サイトを開きます。そのページには、開いただけでアプリへ送信するフォームがあります。", events: [
                .message(from: 1, to: 0, "ページを開く", tone: .request),
                .message(from: 0, to: 1, "自動で送るフォーム", tone: .failure),
            ]),
            .init(caption: "ブラウザは、送り先のCookieを付けて送ります。アプリには本人の操作と同じに見え、メールアドレスが変わります。", events: [
                .message(from: 1, to: 2, "POST /email", detail: "Cookieあり", tone: .failure),
                .note(at: 2, "アドレスを変更", tone: .failure),
            ]),
        ]
    )

    private static let sameSite: BlockDiagram = {
        let values = ["None", "Lax", "Strict"]
        let rows = ["別サイトからのPOST", "別サイトのリンク", "サブドメインのPOST"]
        func cell(_ row: Int, _ column: Int) -> String { "cell\(row)-\(column)" }
        func fill(_ row: Int, _ results: [(String, DiagramTone)]) -> [BlockDiagram.Event] {
            [.mark(["row\(row)"], .request)] + results.indices.flatMap { column -> [BlockDiagram.Event] in
                [.text(cell(row, column), results[column].0), .mark([cell(row, column)], results[column].1)]
            }
        }
        return BlockDiagram(
            blocks: values.indices.map { .init(id: "head\($0)", text: values[$0], x: 0.44 + Double($0) * 0.19, width: 0.18, y: 0, style: .label) }
                + rows.indices.flatMap { row -> [BlockDiagram.Block] in
                    let y = 28 + CGFloat(row) * 38
                    return [.init(id: "row\(row)", text: rows[row], x: 0, width: 0.42, y: y)]
                        + values.indices.map { .init(id: cell(row, $0), text: " ", x: 0.44 + Double($0) * 0.19, width: 0.18, y: y) }
                },
            steps: [
                .init(caption: "別サイトのフォームから送るPOSTです。LaxとStrictのCookieは付かないため、ログインしていないリクエストになります。", events: fill(0, [
                    ("送る", .failure), ("送らない", .response), ("送らない", .response),
                ]), secondsPerEvent: 0.35),
                .init(caption: "リンクを開くGETには、Laxも付きます。ログインしたまま開けて便利ですが、GETで更新する処理があると、防げません。", events: fill(1, [
                    ("送る", .failure), ("送る", .note), ("送らない", .response),
                ]), secondsPerEvent: 0.35),
                .init(caption: "blog.example.comからshop.example.comへのPOSTは、同じサイトとして扱われ、どの値でも付きます。この場合は、別の確認が要ります。", events: fill(2, [
                    ("送る", .failure), ("送る", .failure), ("送る", .failure),
                ]), secondsPerEvent: 0.35),
            ]
        )
    }()

    private static let csrfToken = SequenceDiagram(
        participants: ["別サイト", "ブラウザ", "アプリ"],
        steps: [
            .init(caption: "アプリは、フォームにランダムな値（CSRFトークン）を入れて返し、同じ値をセッションに保存します。", events: [
                .message(from: 1, to: 2, "GET /settings", tone: .request),
                .note(at: 2, "9f2cを保存"),
                .message(from: 2, to: 1, "フォーム", detail: "csrf=9f2c", tone: .response),
            ]),
            .init(caption: "アプリの画面から送ると、保存した値と一致するので、変更を受け付けます。", events: [
                .message(from: 1, to: 2, "POST /email", detail: "csrf=9f2c", tone: .request),
                .note(at: 2, "一致", tone: .response),
            ]),
            .init(caption: "別サイトは、アプリの画面を読めないため、値が分かりません。Cookieが付いていても、アプリが断ります。", events: [
                .message(from: 0, to: 1, "自動で送るフォーム", tone: .failure),
                .message(from: 1, to: 2, "POST /email", detail: "csrfなし", tone: .failure),
                .note(at: 2, "値がない", tone: .failure),
                .message(from: 2, to: 1, "403", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let ssrfFlow = BlockDiagram(
        blocks: [
            .init(id: "url", text: "", x: 0, width: 1, y: 0),
            .init(id: "user", text: "利用者", x: 0, width: 0.24, y: 100),
            .init(id: "app", text: "アプリ", x: 0.36, width: 0.24, y: 48),
            .init(id: "image", text: "画像サイト", x: 0.72, width: 0.28, y: 48),
            .init(id: "outside", text: "外部", x: 0.72, width: 0.28, y: 74, style: .label),
            .init(id: "admin", text: "10.0.3.8", x: 0.72, width: 0.28, y: 142),
            .init(id: "inside", text: "内部の管理画面", x: 0.66, width: 0.34, y: 168, style: .label),
            .init(id: "result", text: "", x: 0, width: 0.6, y: 168, style: .label),
        ],
        steps: [
            .init(caption: "入力されたURLの画像を、アプリが取得する機能です。ふだんは、外部の画像サイトに接続します。", events: [
                .text("url", "https://img.example/a.png"),
                .link(from: "user", to: "app", .request),
                .link(from: "app", to: "image", .request),
                .mark(["image"], .response),
            ]),
            .init(caption: "内部のネットワークにある管理画面には、外から直接は接続できません。", events: [
                .link(from: "user", to: "admin", .request, isBlocked: true),
            ], startsNewPage: true),
            .init(caption: "内部のアドレスを入力すると、アプリが代わりに接続します。アプリは内部にあるので接続でき、応答が利用者に渡ります。", events: [
                .text("url", "http://10.0.3.8/users"),
                .link(from: "user", to: "app", .failure),
                .link(from: "app", to: "admin", .failure),
                .mark(["admin", "inside"], .failure),
                .text("result", "内部の情報が表示される"),
                .mark(["result"], .failure),
            ]),
        ]
    )

    private static let ssrfCheck = BlockDiagram(
        blocks: [
            .init(id: "url", text: "入力されたURL", x: 0, width: 0.52, y: 0),
            .init(id: "allow", text: "1 許可した名前か", x: 0, width: 0.52, y: 50),
            .init(id: "resolve", text: "2 IPアドレスに変える", x: 0, width: 0.52, y: 100),
            .init(id: "range", text: "3 外部のIPか", x: 0, width: 0.52, y: 150),
            .init(id: "connect", text: "4 そのIPに接続", x: 0, width: 0.52, y: 200),
            .init(id: "urlNote", text: "", x: 0.53, width: 0.47, y: 0, style: .label),
            .init(id: "allowNote", text: "", x: 0.53, width: 0.47, y: 50, style: .label),
            .init(id: "resolveNote", text: "", x: 0.53, width: 0.47, y: 100, style: .label),
            .init(id: "rangeNote", text: "", x: 0.53, width: 0.47, y: 150, style: .label),
            .init(id: "connectNote", text: "", x: 0.53, width: 0.47, y: 200, style: .label),
        ],
        steps: [
            .init(caption: "接続先が決まっている機能なら、許可した名前の一覧と比べます。一覧にない名前は、ここで断ります。", events: [
                .text("urlNote", "10.0.3.8"),
                .link(from: "url", to: "allow", .request),
                .mark(["allow"], .failure),
                .text("allowNote", "一覧にない"),
                .mark(["allowNote"], .failure),
                .link(from: "allow", to: "resolve", .failure, isBlocked: true),
            ], secondsPerEvent: 0.5),
            .init(caption: "どのURLも受け取る機能では、一覧を作れません。名前をIPアドレスに変えて確かめます。外部の名前が、内部のIPを指すこともあるためです。", events: [
                .text("urlNote", "img2.example"),
                .link(from: "url", to: "allow", .request),
                .text("allowNote", "一覧なし"),
                .link(from: "allow", to: "resolve", .request),
                .text("resolveNote", "10.0.3.8"),
                .link(from: "resolve", to: "range", .request),
                .mark(["range"], .failure),
                .text("rangeNote", "内部なので断る"),
                .mark(["rangeNote"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.45),
            .init(caption: "外部のIPなら、確かめたIPに、そのまま接続します。接続するときに名前から調べ直すと、別のIPに変わっていることがあります。", events: [
                .text("urlNote", "img.example"),
                .link(from: "url", to: "allow", .request),
                .link(from: "allow", to: "resolve", .request),
                .text("resolveNote", "外部のIP"),
                .link(from: "resolve", to: "range", .request),
                .mark(["range"], .response),
                .link(from: "range", to: "connect", .request),
                .mark(["connect"], .response),
            ], startsNewPage: true, secondsPerEvent: 0.45),
            .init(caption: "接続先が、内部のURLへ移動させる302を返すこともあります。自動では移動せず、移動先のURLも1から確かめます。", events: [
                .text("connectNote", "302 → 10.0.3.8"),
                .mark(["connect", "connectNote"], .note),
                .text("urlNote", "移動先を、1から"),
                .mark(["url", "urlNote"], .note),
            ]),
        ]
    )

    private static let review = MessageDiagram(
        messages: [
            .init(title: "直す前", parts: [
                .init(name: "入力", lines: [#"item = request.form["item"]"#, #"url = request.form["image_url"]"#], color: .orange),
                .init(name: "SQL", lines: [#"db.execute("… '" + item + "'")"#], color: .red),
                .init(name: "HTML", lines: [#""<p>" + item + "</p>""#], color: .red),
                .init(name: "URL", lines: ["requests.get(url)"], color: .red),
            ]),
            .init(title: "直した後", parts: [
                .init(name: "SQL", lines: [#"db.execute("… ?", (item,))"#], color: .green),
                .init(name: "HTML", lines: [#"render_template("a.html","#, "                item=item)"], color: .green),
                .init(name: "URL", lines: ["fetch_public(url)"], color: .green),
            ]),
        ],
        steps: [
            .init(caption: "まず、利用者が自由に変えられる値を探します。フォームのほか、URL、ヘッダー、Cookie、ファイル名も対象です。", message: 0, parts: [0]),
            .init(caption: "次に、その値が、SQL、HTML、接続先のどれかに、文字列の連結で渡っていないかを追います。", message: 0, parts: [1, 2, 3]),
            .init(caption: "渡す先に合う方法で直します。fetch_publicは、前の節の順序でIPアドレスを確かめる、自作の関数です。", message: 1, parts: [0, 1, 2]),
        ]
    )
}
