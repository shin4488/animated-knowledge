import KnowledgeUI
import SwiftUI

/// 認証と認可の記事に差し込むアニメーション。ハッシュ、JWT、PKCE の値は、実際に計算したもの
enum AuthScenes {
    static let all: [KnowledgeScene] = [
        twoChecks.scene(id: "auth-two-checks"),
        password.scene(id: "auth-password"),
        sessionAndToken.scene(id: "auth-session-token"),
        jwt.scene(id: "auth-jwt"),
        revocation.scene(id: "auth-revocation"),
        refreshRace.scene(id: "auth-refresh-race"),
        codeFlow.scene(id: "auth-code-flow"),
        pkce.scene(id: "auth-pkce"),
        ownership.scene(id: "auth-ownership"),
        troubleshooting.scene(id: "auth-troubleshooting"),
    ]

    private static let twoChecks = BlockDiagram(
        blocks: [
            .init(id: "request", text: "GET /orders/1002", x: 0, width: 0.56, y: 0),
            .init(id: "requestNote", text: "", x: 0.58, width: 0.42, y: 0, style: .label),
            .init(id: "authentication", text: "認証：だれか", x: 0, width: 0.56, y: 60),
            .init(id: "authenticationNote", text: "", x: 0.58, width: 0.42, y: 60, style: .label),
            .init(id: "authorization", text: "認可：してよいか", x: 0, width: 0.56, y: 120),
            .init(id: "authorizationNote", text: "", x: 0.58, width: 0.42, y: 120, style: .label),
            .init(id: "result", text: "", x: 0, width: 0.56, y: 180),
        ],
        steps: [
            .init(caption: "ログインしていないリクエストは、認証で止めます。だれか分からないので、401を返します。", events: [
                .text("requestNote", "Cookieなし"),
                .link(from: "request", to: "authentication", .request),
                .text("authenticationNote", "分からない"),
                .mark(["authentication", "authenticationNote"], .failure),
                .link(from: "authentication", to: "authorization", .failure, isBlocked: true),
                .text("result", "401"),
                .mark(["result"], .failure),
            ], secondsPerEvent: 0.5),
            .init(caption: "認証だけを作った場合です。ログインした利用者42が、URLの番号を他人の注文1002に変えると、そのまま表示されます。", events: [
                .text("requestNote", "利用者42のCookie"),
                .link(from: "request", to: "authentication", .request),
                .text("authenticationNote", "利用者42"),
                .mark(["authentication", "authenticationNote"], .response),
                .text("authorization", "認可：なし"),
                .link(from: "authentication", to: "authorization", .request),
                .link(from: "authorization", to: "result", .failure),
                .text("result", "利用者77の注文"),
                .mark(["authorization", "result"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.5),
            .init(caption: "認可では、注文1002の持ち主を確かめます。持ち主は利用者77なので、利用者42には返しません。", events: [
                .text("requestNote", "利用者42のCookie"),
                .link(from: "request", to: "authentication", .request),
                .text("authenticationNote", "利用者42"),
                .mark(["authentication", "authenticationNote"], .response),
                .link(from: "authentication", to: "authorization", .request),
                .text("authorizationNote", "持ち主は77"),
                .mark(["authorization", "authorizationNote"], .failure),
                .link(from: "authorization", to: "result", .failure, isBlocked: true),
                .text("result", "404"),
                .mark(["result"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.5),
            .init(caption: "自分の注文1001なら、どちらの確認も通ります。", events: [
                .text("request", "GET /orders/1001"),
                .text("requestNote", "利用者42のCookie"),
                .link(from: "request", to: "authentication", .request),
                .text("authenticationNote", "利用者42"),
                .mark(["authentication", "authenticationNote"], .response),
                .link(from: "authentication", to: "authorization", .request),
                .text("authorizationNote", "持ち主は42"),
                .mark(["authorization", "authorizationNote"], .response),
                .link(from: "authorization", to: "result", .response),
                .text("result", "200"),
                .mark(["result"], .response),
            ], startsNewPage: true, secondsPerEvent: 0.35),
        ]
    )

    private static let password = BlockDiagram(
        blocks: [
            .init(id: "title", text: "そのまま保存する", x: 0, width: 1, y: 0, style: .label),
            .init(id: "nameHead", text: "利用者", x: 0, width: 0.22, y: 28, style: .label),
            .init(id: "valueHead", text: "保存した値", x: 0.26, width: 0.74, y: 28, style: .label),
            .init(id: "nameA", text: "A", x: 0, width: 0.22, y: 56),
            .init(id: "valueA", text: "", x: 0.26, width: 0.74, y: 56),
            .init(id: "nameB", text: "B", x: 0, width: 0.22, y: 90),
            .init(id: "valueB", text: "", x: 0.26, width: 0.74, y: 90),
            .init(id: "resultHead", text: "", x: 0, width: 1, y: 128, style: .label),
            .init(id: "result", text: "", x: 0, width: 1, y: 156),
        ],
        steps: [
            .init(caption: "そのまま保存すると、データベースの内容が漏れた時点で、全員のパスワードが知られます。", events: [
                .text("valueA", "sakura123"),
                .text("valueB", "sakura123"),
                .text("resultHead", "漏れた後"),
                .text("result", "計算せずに読める"),
                .mark(["valueA", "valueB", "result"], .failure),
            ]),
            .init(caption: "SHA-256は、計算が速いハッシュです。候補を次々に計算し、漏れた値と比べられます。同じパスワードは同じ値になり、まとめて見つかります。", events: [
                .text("title", "SHA-256で保存する"),
                .text("valueA", "0ae74d2c72af…"),
                .text("valueB", "0ae74d2c72af…"),
                .text("resultHead", "漏れた後"),
                .text("result", "候補を1秒に約130万個試せる"),
                .mark(["valueA", "valueB", "result"], .failure),
            ], startsNewPage: true),
            .init(caption: "Argon2idは、時間とメモリを多く使うハッシュです。利用者ごとに違うソルトを加えるため、同じパスワードでも値が変わります。", events: [
                .text("title", "Argon2idとソルトで保存する"),
                .text("valueA", "b371588d…"),
                .text("valueB", "2db72564…"),
                .text("resultHead", "漏れた後"),
                .text("result", "候補を1秒に約30個しか試せない"),
                .mark(["valueA", "valueB", "result"], .response),
            ], startsNewPage: true),
            .init(caption: "ログインのときは、入力と、保存しておいたソルトから計算し直します。保存した値と一致すれば、正しいパスワードです。", events: [
                .text("title", "ログインのとき"),
                .text("valueA", "b371588d…"),
                .text("valueB", "2db72564…"),
                .text("resultHead", "Aの入力から計算した値"),
                .text("result", "b371588d…"),
                .mark(["valueA", "result"], .response),
            ], startsNewPage: true),
        ]
    )

    private static let sessionAndToken = BlockDiagram(
        blocks: [
            .init(id: "sessionTitle", text: "セッション", x: 0, width: 1, y: 0, style: .label),
            .init(id: "browser", text: "ブラウザ", x: 0, width: 0.25, y: 28),
            .init(id: "server", text: "サーバー", x: 0.375, width: 0.25, y: 28),
            .init(id: "store", text: "共有ストア", x: 0.75, width: 0.25, y: 28),
            .init(id: "sent", text: "", x: 0, width: 0.45, y: 56, style: .label),
            .init(id: "stored", text: "", x: 0.5, width: 0.5, y: 56, style: .label),
            .init(id: "tokenTitle", text: "署名付きのトークン", x: 0, width: 1, y: 104, style: .label),
            .init(id: "client", text: "アプリ", x: 0, width: 0.25, y: 156),
            .init(id: "orders", text: "注文API", x: 0.375, width: 0.25, y: 132),
            .init(id: "stock", text: "在庫API", x: 0.375, width: 0.25, y: 180),
            .init(id: "ordersCheck", text: "", x: 0.65, width: 0.35, y: 132, style: .label),
            .init(id: "stockCheck", text: "", x: 0.65, width: 0.35, y: 180, style: .label),
            .init(id: "token", text: "", x: 0, width: 1, y: 212, style: .label),
        ],
        steps: [
            .init(caption: "セッションでは、IDだけを送ります。サーバーは、共有ストアをIDで検索して、利用者を特定します。", events: [
                .text("sent", "k3v9を送る"),
                .link(from: "browser", to: "server", .request),
                .link(from: "server", to: "store", .request),
                .text("stored", "k3v9 = 利用者42"),
                .mark(["store", "stored"], .response),
            ]),
            .init(caption: "トークンでは、利用者の番号と、発行元の署名を一緒に送ります。サーバーは署名を確かめ、中の番号を使います。検索は要りません。", events: [
                .text("token", "「利用者42」と署名を送る"),
                .link(from: "client", to: "orders", .request),
                .text("ordersCheck", "署名を検証"),
                .mark(["orders", "ordersCheck"], .response),
            ]),
            .init(caption: "APIが分かれていても、同じ公開鍵を持っていれば、それぞれが確かめられます。", events: [
                .link(from: "client", to: "stock", .request),
                .text("stockCheck", "署名を検証"),
                .mark(["stock", "stockCheck"], .response),
            ]),
            .init(caption: "ログアウトで差が出ます。セッションは、ストアから消せば使えなくなります。トークンには消す場所がなく、期限まで使えます。", events: [
                .text("stored", "k3v9を削除"),
                .mark(["store", "stored"], .note),
                .text("token", "期限まで使える"),
                .mark(["token"], .failure),
            ]),
        ]
    )

    private static let jwt = MessageDiagram(
        messages: [
            .init(title: "JWTの中身", parts: [
                .init(name: "ヘッダー", lines: [#"{ "alg": "ES256", "kid": "k1" }"#], color: .orange),
                .init(name: "ペイロード", lines: [
                    #"{ "iss": "https://id.example","#,
                    #"  "aud": "orders-api","#,
                    #"  "sub": "42","#,
                    #"  "exp": 1798031374 }"#,
                ], color: .blue),
                .init(name: "署名", lines: ["dtQq2XDyfRBif2C1lZrT5U9…"], color: .green),
            ]),
            .init(title: "ペイロードを書き換えた場合", parts: [
                .init(name: "書き換え", lines: [#"  "sub": "77","#], color: .red),
                .init(name: "検証に失敗", lines: ["dtQq2XDyfRBif2C1lZrT5U9…"], color: .red),
            ]),
        ],
        steps: [
            .init(caption: "JWTは、ヘッダー、ペイロード、署名の3つを「.」でつないだ文字列です。ヘッダーには、署名の方式と、鍵の番号が入ります。", message: 0, parts: [0]),
            .init(caption: "ペイロードには、発行元（iss）、宛先（aud）、利用者（sub）、期限（exp）などが入ります。暗号化されておらず、だれでも読めます。", message: 0, parts: [1]),
            .init(caption: "署名は、ヘッダーとペイロードから、発行元だけが持つ秘密鍵で計算します。", message: 0, parts: [2]),
            .init(caption: "利用者を77に書き換えると、署名と合わなくなります。秘密鍵がなければ、正しい署名は作れません。", message: 1, parts: [0, 1]),
        ]
    )

    private static let revocation: TimelineDiagram = {
        let valid = DiagramTone.response.color, leftover = DiagramTone.failure.color
        return TimelineDiagram(
            groups: [
                .init(title: "セッション", lanes: [
                    .init(name: "有効", segments: [.init(start: 0, end: 15, label: "使える", color: valid)]),
                ], result: "すぐに無効"),
                .init(title: "期限が60分のトークン", lanes: [
                    .init(name: "有効", segments: [
                        .init(start: 0, end: 15, label: "使える", color: valid),
                        .init(start: 15, end: 60, label: "ログアウトの後も使える", color: leftover),
                    ]),
                ], result: "45分残る"),
                .init(title: "期限が10分のトークンを取り直す", lanes: [
                    .init(name: "有効", segments: [
                        .init(start: 0, end: 10, label: "1", color: valid),
                        .init(start: 10, end: 15, label: "2", color: valid),
                        .init(start: 15, end: 20, color: leftover),
                    ]),
                ], result: "5分残る"),
            ],
            steps: [
                .init(caption: "ログインの15分後に、ログアウトする例です。セッションは、共有ストアから消した時点で、どのサーバーでも使えなくなります。", group: 0, until: 15, motion: 2),
                .init(caption: "期限が60分のトークンは、ログアウトの後も45分間使えます。盗まれていたら、その間は使われ続けます。", group: 1, until: 60, motion: 3),
                .init(caption: "期限を10分にして、切れるたびに取り直します。ログアウトの後は取り直しを断るため、残る時間は5分で済みます。", group: 2, until: 20, motion: 2),
            ],
            end: 60,
            axisLabel: "ログインからの時間（右端が60分）"
        )
    }()

    private static let refreshRace = SequenceDiagram(
        participants: ["処理1", "認可サーバー", "処理2"],
        steps: [
            .init(caption: "アクセストークンの期限が切れたので、処理1がリフレッシュトークンR1を送ります。R1は使用済みになり、次に使うR2が返ります。", events: [
                .message(from: 0, to: 1, "R1", tone: .request),
                .note(at: 1, "R1を使用済みにする"),
                .message(from: 1, to: 0, "R2", tone: .response),
            ]),
            .init(caption: "同じアプリの処理2も期限切れに気付き、R1を送りました。認可サーバーは、盗まれたR1が使われたとみなし、R2も無効にします。", events: [
                .message(from: 2, to: 1, "R1", tone: .request),
                .note(at: 1, "再利用を検出。R2も無効", tone: .failure),
                .message(from: 1, to: 2, "invalid_grant", tone: .failure),
            ]),
            .init(caption: "どちらの処理も、もう取り直せません。利用者は、何もしていないのにログイン画面へ戻されます。", events: [
                .message(from: 0, to: 1, "R2", tone: .request),
                .message(from: 1, to: 0, "invalid_grant", tone: .failure),
            ]),
            .init(caption: "取り直す処理を、アプリの中で1つにまとめます。処理2は待ち、処理1が受け取った新しいトークンを使います。", events: [
                .message(from: 0, to: 1, "R1", tone: .request),
                .note(at: 2, "待つ", tone: .waiting),
                .message(from: 1, to: 0, "R2", tone: .response),
                .message(from: 0, to: 2, "新しいトークンを使う", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let codeFlow = SequenceDiagram(
        participants: ["ブラウザ", "自分のアプリ", "認可サーバー"],
        steps: [
            .init(caption: "ログインを始めると、アプリはランダムな値（state）を作り、認可サーバーへ移動させます。パスワードの入力は、認可サーバーの画面で行います。", events: [
                .message(from: 0, to: 1, "ログイン", tone: .request),
                .message(from: 1, to: 0, "302", detail: "state=x7f", tone: .response),
                .message(from: 0, to: 2, "GET /authorize", detail: "state=x7f", tone: .request),
                .note(at: 2, "本人を確認"),
            ]),
            .init(caption: "確認が終わると、認可コードを付けて、登録済みのURLへ戻します。アプリは、stateが最初に作った値と同じことを確かめます。", events: [
                .message(from: 2, to: 0, "302", detail: "code=Splx&state=x7f", tone: .response),
                .message(from: 0, to: 1, "/callback", detail: "code, state", tone: .request),
                .note(at: 1, "stateが一致", tone: .response),
            ], startsNewPage: true),
            .init(caption: "アプリのサーバーが、コードと自分の秘密の値を送り、トークンに交換します。ブラウザを通るのは1回だけ使えるコードで、トークンは通りません。", events: [
                .message(from: 1, to: 2, "POST /token", detail: "code", tone: .request),
                .message(from: 2, to: 1, "IDトークン", tone: .response),
            ]),
            .init(caption: "アプリは、IDトークンの署名、発行元、宛先、期限を検証します。利用者が分かったら、自分のアプリのセッションを始めます。", events: [
                .note(at: 1, "IDトークンを検証", tone: .response),
                .message(from: 1, to: 0, "Set-Cookie", tone: .response),
            ]),
        ]
    )

    private static let pkce = SequenceDiagram(
        participants: ["アプリ", "認可サーバー", "別のアプリ"],
        steps: [
            .init(caption: "スマートフォンでは、同じ戻り先のURLを登録した別のアプリに、認可コードが渡ることがあります。コードだけで交換できると、トークンを取られます。", events: [
                .message(from: 0, to: 1, "ログイン", tone: .request),
                .message(from: 1, to: 2, "code", tone: .failure),
                .message(from: 2, to: 1, "code", tone: .failure),
                .message(from: 1, to: 2, "トークン", tone: .failure),
            ], secondsPerEvent: 0.7),
            .init(caption: "PKCEでは、アプリがランダムな値を作り、ログインを始めるときに、その値のハッシュだけを送ります。", events: [
                .note(at: 0, "dBjftJeZ…を作る"),
                .message(from: 0, to: 1, "ログイン", detail: "E9Melhoa…", tone: .request),
                .note(at: 1, "ハッシュを保存"),
            ], startsNewPage: true),
            .init(caption: "別のアプリがコードを受け取っても、元の値を知らないため、交換を断られます。", events: [
                .message(from: 1, to: 2, "code", tone: .failure),
                .message(from: 2, to: 1, "code", tone: .failure),
                .message(from: 1, to: 2, "invalid_grant", tone: .failure),
            ], secondsPerEvent: 0.7),
            .init(caption: "正しいアプリは、コードと一緒に元の値を送ります。計算したハッシュが保存した値と一致すると、トークンが返ります。", events: [
                .note(at: 0, "dBjftJeZ…を作る"),
                .message(from: 0, to: 1, "ログイン", detail: "E9Melhoa…", tone: .request),
                .message(from: 1, to: 0, "code", tone: .response),
                .message(from: 0, to: 1, "code", detail: "dBjftJeZ…", tone: .request),
                .note(at: 1, "ハッシュが一致", tone: .response),
                .message(from: 1, to: 0, "トークン", tone: .response),
            ], startsNewPage: true, secondsPerEvent: 0.7),
        ]
    )

    private static let ownership: BlockDiagram = {
        let rows = [("1001", "42", "本"), ("1002", "77", "靴"), ("1003", "42", "鞄")]
        func cells(_ row: Int) -> [String] { (0 ..< 3).map { "cell\(row)-\($0)" } }
        return BlockDiagram(
            blocks: [
                .init(id: "request", text: "利用者42が /orders/1002 を開く", x: 0, width: 1, y: 0, style: .label),
                .init(id: "sql1", text: "WHERE id = 1002", x: 0, width: 1, y: 28),
                .init(id: "sql2", text: "", x: 0, width: 1, y: 56),
                .init(id: "head0", text: "id", x: 0, width: 0.32, y: 96, style: .label),
                .init(id: "head1", text: "user_id", x: 0.34, width: 0.32, y: 96, style: .label),
                .init(id: "head2", text: "商品", x: 0.68, width: 0.32, y: 96, style: .label),
            ] + rows.indices.flatMap { row -> [BlockDiagram.Block] in
                let texts = [rows[row].0, rows[row].1, rows[row].2]
                return (0 ..< 3).map { .init(id: cells(row)[$0], text: texts[$0], x: Double($0) * 0.34, width: 0.32, y: 122 + CGFloat(row) * 32) }
            } + [.init(id: "result", text: "", x: 0, width: 1, y: 230)],
            steps: [
                .init(caption: "URLの番号だけで検索すると、持ち主が77の注文も見つかります。ログインしている人なら、番号を変えるだけで、他人の注文を読めます。", events: [
                    .mark(["sql1"], .request),
                    .mark(cells(1), .failure),
                    .text("result", "200：利用者77の靴を表示"),
                    .mark(["result"], .failure),
                ]),
                .init(caption: "ログイン中の利用者の番号も、条件に入れます。1002の持ち主は42ではないので、該当する行がなく、404を返せます。", events: [
                    .text("sql2", "AND user_id = 42"),
                    .mark(["sql1", "sql2"], .request),
                    .mark(["cell1-1"], .note),
                    .text("result", "404：該当する行がない"),
                    .mark(["result"], .response),
                ], startsNewPage: true),
                .init(caption: "自分の注文は、同じSQLで読めます。更新と削除のSQLにも、同じ条件を付けます。", events: [
                    .text("request", "利用者42が /orders/1001 を開く"),
                    .text("sql1", "WHERE id = 1001"),
                    .text("sql2", "AND user_id = 42"),
                    .mark(["sql1", "sql2"], .request),
                    .mark(cells(0), .response),
                    .text("result", "200：自分の本を表示"),
                    .mark(["result"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.5),
            ]
        )
    }()

    private static let troubleshooting = BlockDiagram(
        blocks: [
            .init(id: "request", text: "リクエスト", x: 0, width: 0.56, y: 0),
            .init(id: "sent", text: "1 Cookie・トークンの有無", x: 0, width: 0.56, y: 54),
            .init(id: "sentNote", text: "", x: 0.58, width: 0.42, y: 54, style: .label),
            .init(id: "verified", text: "2 期限や署名の検証", x: 0, width: 0.56, y: 108),
            .init(id: "verifiedNote", text: "", x: 0.58, width: 0.42, y: 108, style: .label),
            .init(id: "allowed", text: "3 役割・持ち主の確認", x: 0, width: 0.56, y: 162),
            .init(id: "allowedNote", text: "", x: 0.58, width: 0.42, y: 162, style: .label),
            .init(id: "response", text: "", x: 0, width: 0.56, y: 216),
            .init(id: "responseNote", text: "", x: 0.58, width: 0.42, y: 216, style: .label),
        ],
        steps: [
            .init(caption: "401なら、認証で止まっています。先に、リクエストにCookieやトークンが付いているかを見ます。なければ、送る側の問題です。", events: [
                .link(from: "request", to: "sent", .request),
                .mark(["sent"], .failure),
                .link(from: "sent", to: "verified", .failure, isBlocked: true),
                .text("sentNote", "送る側を調べる"),
                .text("response", "401"),
                .mark(["response"], .failure),
            ]),
            .init(caption: "付いているのに401なら、検証で止まっています。期限、署名の鍵、宛先、セッションの有無を見ます。", events: [
                .link(from: "request", to: "sent", .request),
                .mark(["sent"], .response),
                .link(from: "sent", to: "verified", .request),
                .mark(["verified"], .failure),
                .link(from: "verified", to: "allowed", .failure, isBlocked: true),
                .text("verifiedNote", "期限・鍵・宛先"),
                .text("response", "401"),
                .mark(["response"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.5),
            .init(caption: "403や404なら、本人の確認は済んでいます。役割と、データの持ち主の条件を見ます。", events: [
                .link(from: "request", to: "sent", .request),
                .link(from: "sent", to: "verified", .request),
                .mark(["sent", "verified"], .response),
                .link(from: "verified", to: "allowed", .request),
                .mark(["allowed"], .failure),
                .link(from: "allowed", to: "response", .failure, isBlocked: true),
                .text("allowedNote", "SQLの条件・役割"),
                .text("response", "403・404"),
                .mark(["response"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.5),
            .init(caption: "200なのに他人のデータが返ったら、持ち主の条件がないか、途中のキャッシュが返しています。アプリのログに、そのリクエストがあるかで分けます。", events: [
                .link(from: "request", to: "sent", .request),
                .link(from: "sent", to: "verified", .request),
                .mark(["sent", "verified"], .response),
                .link(from: "verified", to: "allowed", .request),
                .link(from: "allowed", to: "response", .failure),
                .text("allowedNote", "確認がない"),
                .mark(["allowed", "allowedNote"], .failure),
                .text("response", "200"),
                .text("responseNote", "またはキャッシュ"),
                .mark(["response", "responseNote"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.4),
        ]
    )
}
