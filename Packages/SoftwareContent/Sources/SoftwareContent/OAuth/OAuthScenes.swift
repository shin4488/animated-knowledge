import KnowledgeUI
import SwiftUI

/// OAuth と OpenID Connect の記事に差し込むアニメーション。起きることは、手元に作った認可サーバーとアプリで確かめた
enum OAuthScenes {
    static let all: [KnowledgeScene] = [
        why.scene(id: "oauth-why"),
        messages.scene(id: "oauth-messages"),
        exposure.scene(id: "oauth-exposure"),
        scope.scene(id: "oauth-scope"),
        state.scene(id: "oauth-state"),
        pkce.scene(id: "oauth-pkce"),
        nonce.scene(id: "oauth-nonce"),
        tokenForLogin.scene(id: "oauth-token-for-login"),
        accountLink.scene(id: "oauth-account-link"),
        clientCredentials.scene(id: "oauth-client-credentials"),
        logout.scene(id: "oauth-logout"),
        errors.scene(id: "oauth-errors"),
    ]

    private static let why: BlockDiagram = {
        let rows = ["予定を読む", "予定を消す", "メールを読む"]
        let results = rows.indices.map { "result\($0)" }
        return BlockDiagram(
            blocks: [
                .init(id: "user", text: "利用者", x: 0, width: 0.24, y: 0),
                .init(id: "given", text: "", x: 0.24, width: 0.4, y: 0, style: .label),
                .init(id: "app", text: "日程調整アプリ", x: 0.64, width: 0.36, y: 0),
                .init(id: "head", text: "日程調整アプリができること", x: 0, width: 1, y: 40, style: .label),
            ] + rows.indices.flatMap { row -> [BlockDiagram.Block] in [
                .init(id: "row\(row)", text: rows[row], x: 0, width: 0.4, y: 68 + CGFloat(row) * 32),
                .init(id: results[row], text: "", x: 0.44, width: 0.56, y: 68 + CGFloat(row) * 32),
            ] } + [
                .init(id: "stop", text: "許可をやめる", x: 0, width: 0.4, y: 176),
                .init(id: "stopResult", text: "", x: 0.44, width: 0.56, y: 176),
            ],
            steps: [
                .init(caption: "パスワードを渡すと、日程調整アプリは利用者本人と同じ操作ができます。予定を読むだけでよくても、範囲を絞れません。", events: [
                    .text("given", "パスワード →"),
                    .mark(["app", "given"], .failure),
                    .text("result0", "できる"),
                    .mark(["result0"], .response),
                    .text("result1", "できてしまう"),
                    .mark(["result1"], .failure),
                    .text("result2", "できてしまう"),
                    .mark(["result2"], .failure),
                ], secondsPerEvent: 0.4),
                .init(caption: "やめるには、パスワードを変えるしかありません。同じパスワードを渡した、ほかのアプリも動かなくなります。", events: [
                    .text("stopResult", "パスワードを変更"),
                    .mark(["stop", "stopResult"], .failure),
                ]),
                .init(caption: "OAuthでは、使える範囲と期限を決めたトークンを渡します。範囲の外の操作は断られ、このアプリの許可だけを取り消せます。", events: [
                    .text("given", "トークン →"),
                    .mark(["app", "given"], .response),
                    .text("result0", "できる"),
                    .mark(["result0"], .response),
                    .text("result1", "403で断られる"),
                    .mark(["result1"], .waiting),
                    .text("result2", "403で断られる"),
                    .mark(["result2"], .waiting),
                    .text("stopResult", "このトークンだけ無効"),
                    .mark(["stop", "stopResult"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.35),
            ]
        )
    }()

    private static let messages = MessageDiagram(
        messages: [
            .init(title: "1. ブラウザを、認可サーバーへ移動させる", parts: [
                .init(name: "アプリのID", lines: ["GET /authorize?response_type=code", "  &client_id=scheduler"], color: .blue),
                .init(name: "戻り先", lines: ["  &redirect_uri=https://app.example/…"], color: .green),
                .init(name: "範囲", lines: ["  &scope=calendar.read"], color: .orange),
            ]),
            .init(title: "2. 許可した後、アプリへ戻す", parts: [
                .init(name: "認可コード", lines: ["GET /callback?code=KQOZn7Tt…"], color: .purple),
            ]),
            .init(title: "3. アプリのサーバーが、直接送る", parts: [
                .init(name: "アプリの証明", lines: ["POST /token", "Authorization: Basic c2No…"], color: .blue),
                .init(name: "認可コード", lines: ["code=KQOZn7Tt…"], color: .purple),
            ]),
            .init(title: "4. 認可サーバーが返す", parts: [
                .init(name: "APIに送る値", lines: [#"{ "access_token": "eyJhbGci…","#], color: .green),
                .init(name: "期限（秒）", lines: [#"  "expires_in": 600,"#], color: .orange),
                .init(name: "許された範囲", lines: [#"  "scope": "calendar.read" }"#], color: .orange),
            ]),
        ],
        steps: [
            .init(caption: "アプリは、自分のID、戻り先、使いたい範囲をURLに付けて、ブラウザを認可サーバーへ移動させます。", message: 0, parts: [0, 1, 2]),
            .init(caption: "利用者が許可すると、認可サーバーは登録済みの戻り先へ移動させます。URLには、1回だけ使える認可コードが付きます。", message: 1, parts: [0]),
            .init(caption: "アプリのサーバーは、受け取ったコードを、自分の秘密の値と一緒に認可サーバーへ送ります。", message: 2, parts: [0, 1]),
            .init(caption: "コードと秘密の値が正しければ、アクセストークンが返ります。アプリは、これを付けてAPIを呼びます。", message: 3, parts: [0, 1, 2]),
        ]
    )

    private static let exposure: BlockDiagram = {
        let columns = ["ブラウザ", "アプリ", "認可サーバー"]
        let rows = ["パスワード", "認可コード", "秘密の値", "トークン"]
        func cell(_ row: Int, _ column: Int) -> String { "cell\(row)-\(column)" }
        func x(_ column: Int) -> Double { 0.25 + Double(column) * 0.255 }
        return BlockDiagram(
            blocks: columns.indices.map { .init(id: "head\($0)", text: columns[$0], x: x($0), width: 0.24, y: 0, style: .label) }
                + rows.indices.flatMap { row -> [BlockDiagram.Block] in
                    [.init(id: "row\(row)", text: rows[row], x: 0, width: 0.24, y: 28 + CGFloat(row) * 36, style: .label)]
                        + columns.indices.map { .init(id: cell(row, $0), text: "−", x: x($0), width: 0.24, y: 28 + CGFloat(row) * 36) }
                }
                + [.init(id: "note", text: "", x: 0, width: 1, y: 176, style: .label)],
            steps: [
                .init(caption: "パスワードは、認可サーバーの画面で入力します。アプリには届きません。", events: [
                    .text(cell(0, 0), "入力"),
                    .mark([cell(0, 0)], .request),
                    .text(cell(0, 2), "確かめる"),
                    .mark([cell(0, 2)], .response),
                ]),
                .init(caption: "認可コードは、ブラウザのURLを通ってアプリに届きます。漏れたときの被害を減らすため、1回だけ、短い時間しか使えません。", events: [
                    .text(cell(1, 2), "作る"),
                    .text(cell(1, 0), "通る"),
                    .text(cell(1, 1), "受け取る"),
                    .mark([cell(1, 0), cell(1, 1), cell(1, 2)], .note),
                ]),
                .init(caption: "交換は、サーバー同士で行います。秘密の値とトークンは、ブラウザを通りません。コードだけを盗んだ人は、自分でトークンに交換できません。", events: [
                    .text(cell(2, 1), "持つ"),
                    .text(cell(2, 2), "確かめる"),
                    .mark([cell(2, 1), cell(2, 2)], .request),
                    .text(cell(3, 2), "作る"),
                    .text(cell(3, 1), "受け取る"),
                    .mark([cell(3, 1), cell(3, 2)], .response),
                ], secondsPerEvent: 0.5),
                .init(caption: "以前は、トークンをURLでブラウザに直接返す方式もありました。履歴やログから漏れると、そのままAPIで使われるため、今は避けます。", events: [
                    .text("note", "以前の方式（response_type=token）"),
                    .text(cell(0, 0), "入力"),
                    .text(cell(0, 2), "確かめる"),
                    .text(cell(3, 2), "作る"),
                    .text(cell(3, 0), "URLに残る"),
                    .mark([cell(3, 0), "note"], .failure),
                    .text(cell(3, 1), "受け取る"),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let scope: BlockDiagram = {
        func texts(_ request: String, _ scope: String, _ owner: String) -> [BlockDiagram.Event] {
            [.text("request", request), .text("scopeNote", scope), .text("ownerNote", owner)]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "token", text: "トークン：sakuraが許可、scopeはcalendar.read", x: 0, width: 1, y: 0, style: .label),
                .init(id: "request", text: "", x: 0, width: 0.56, y: 30),
                .init(id: "scope", text: "アプリに許した操作か", x: 0, width: 0.56, y: 86),
                .init(id: "scopeNote", text: "", x: 0.58, width: 0.42, y: 86, style: .label),
                .init(id: "owner", text: "sakuraの予定か", x: 0, width: 0.56, y: 142),
                .init(id: "ownerNote", text: "", x: 0.58, width: 0.42, y: 142, style: .label),
                .init(id: "result", text: "", x: 0, width: 0.56, y: 198),
                .init(id: "resultNote", text: "", x: 0.58, width: 0.42, y: 198, style: .label),
            ],
            steps: [
                .init(caption: "自分の予定1を読みます。scopeで許した操作で、持ち主も合うため、APIは予定を返します。", events: [
                    .text("request", "GET /events/1"),
                    .link(from: "request", to: "scope", .request),
                    .text("scopeNote", "calendar.readでよい"),
                    .mark(["scope", "scopeNote"], .response),
                    .link(from: "scope", to: "owner", .request),
                    .text("ownerNote", "持ち主はsakura"),
                    .mark(["owner", "ownerNote"], .response),
                    .link(from: "owner", to: "result", .response),
                    .text("result", "200"),
                    .mark(["result"], .response),
                ], secondsPerEvent: 0.35),
                .init(caption: "同じ予定を消そうとすると、scopeの確認で止まります。sakura本人なら消せる予定でも、このアプリには許していません。", events: [
                    .text("request", "DELETE /events/1"),
                    .link(from: "request", to: "scope", .request),
                    .text("scopeNote", "calendar.writeがない"),
                    .mark(["scope", "scopeNote"], .failure),
                    .link(from: "scope", to: "owner", .failure, isBlocked: true),
                    .text("result", "403"),
                    .text("resultNote", "insufficient_scope"),
                    .mark(["result", "resultNote"], .failure),
                ], startsNewPage: true, secondsPerEvent: 0.45),
                .init(caption: "他人の予定9は、scopeが合っていても返しません。scopeは、利用者がもともと持っている権限を増やすものではありません。", events: [
                    .text("request", "GET /events/9"),
                    .link(from: "request", to: "scope", .request),
                    .text("scopeNote", "calendar.readでよい"),
                    .mark(["scope", "scopeNote"], .response),
                    .link(from: "scope", to: "owner", .request),
                    .text("ownerNote", "持ち主は別の人"),
                    .mark(["owner", "ownerNote"], .failure),
                    .link(from: "owner", to: "result", .failure, isBlocked: true),
                    .text("result", "404"),
                    .mark(["result"], .failure),
                ], startsNewPage: true, secondsPerEvent: 0.35),
            ]
        )
    }()

    private static let state = SequenceDiagram(
        participants: ["攻撃者", "sakuraの\nブラウザ", "日程調整\nアプリ"],
        steps: [
            .init(caption: "攻撃者は、自分のカレンダーで許可を進め、戻り先のURLを開かずに取っておきます。URLには、攻撃者の認可コードAが入っています。", events: [
                .note(at: 0, "自分の予定を許可"),
                .note(at: 0, "/callback?code=A"),
            ]),
            .init(caption: "ログイン中のsakuraに、そのURLを開かせます。stateを確かめないアプリは、sakuraのアカウントに、攻撃者のカレンダーをつなぎます。", events: [
                .message(from: 0, to: 1, "URLを送る", tone: .failure),
                .message(from: 1, to: 2, "/callback", detail: "code=A", tone: .failure),
                .note(at: 2, "攻撃者のカレンダーを登録", tone: .failure),
            ]),
            .init(caption: "sakuraが登録した予定は、攻撃者のカレンダーに書き込まれ、攻撃者に読まれます。", events: [
                .message(from: 1, to: 2, "予定を登録", tone: .request),
                .message(from: 2, to: 0, "予定の内容が見える", tone: .failure),
            ]),
            .init(caption: "stateは、許可を求めるたびに作り、始めたブラウザのセッションに保存する値です。戻ったURLの値と比べ、始めたのと同じブラウザかを確かめます。", events: [
                .message(from: 1, to: 2, "連携を始める", tone: .request),
                .note(at: 2, "state=x7fを保存"),
                .message(from: 2, to: 1, "認可サーバーへ", detail: "state=x7f", tone: .response),
            ], startsNewPage: true),
            .init(caption: "攻撃者のURLには、sakuraのブラウザに保存した値がありません。アプリは、コードを使わずに止めます。", events: [
                .message(from: 0, to: 1, "URLを送る", tone: .failure),
                .message(from: 1, to: 2, "/callback", detail: "A, state=m2q", tone: .failure),
                .note(at: 2, "x7fと一致しない", tone: .failure),
                .message(from: 2, to: 1, "400", tone: .failure),
            ], secondsPerEvent: 0.7),
        ]
    )

    private static let pkce = SequenceDiagram(
        participants: ["攻撃者", "日程調整\nアプリ", "認可\nサーバー"],
        steps: [
            .init(caption: "sakuraの認可コードSが、使われる前に、ログなどから漏れたとします。攻撃者は自分でログインを始め、戻るURLのコードだけをSに替えます。", events: [
                .message(from: 0, to: 1, "ログインを始める", tone: .request),
                .message(from: 1, to: 0, "認可サーバーへ", detail: "state=m2q", tone: .response),
                .message(from: 0, to: 1, "/callback", detail: "S, state=m2q", tone: .failure),
            ]),
            .init(caption: "stateは攻撃者自身の値なので、一致します。アプリが正しい秘密の値でコードを交換し、攻撃者をsakuraとしてログインさせます。", events: [
                .note(at: 1, "stateは一致", tone: .response),
                .message(from: 1, to: 2, "POST /token", detail: "code=S", tone: .request),
                .message(from: 2, to: 1, "トークン", detail: "sakuraのもの", tone: .response),
                .message(from: 1, to: 0, "ログイン成功", detail: "sakuraとして", tone: .failure),
            ], secondsPerEvent: 0.7),
            .init(caption: "PKCEでは、アプリがログインごとに別の値（verifier）を作り、始めるときに、そのハッシュを送ります。コードは、このハッシュと一緒に記録されます。", events: [
                .note(at: 1, "sakura用のverifier 1を作る"),
                .message(from: 1, to: 2, "ブラウザ経由", detail: "1のハッシュ", tone: .request),
                .note(at: 2, "コードSと\n1のハッシュを記録"),
            ], startsNewPage: true),
            .init(caption: "攻撃者のログインには、別のverifier 2が使われます。Sと一緒に送ってもハッシュが合わず、認可サーバーが交換を断ります。", events: [
                .message(from: 0, to: 1, "/callback", detail: "S, state=m2q", tone: .failure),
                .message(from: 1, to: 2, "POST /token", detail: "S, verifier 2", tone: .request),
                .note(at: 2, "ハッシュが不一致", tone: .failure),
                .message(from: 2, to: 1, "invalid_grant", tone: .failure),
            ], secondsPerEvent: 0.7),
        ]
    )

    private static let nonce = SequenceDiagram(
        participants: ["sakuraの\nスマートフォン", "日程調整の\nサーバー", "攻撃者"],
        steps: [
            .init(caption: "スマートフォンのアプリが認可サーバーから受け取ったIDトークンを、サーバーに送ってログインする場合です。", events: [
                .message(from: 0, to: 1, "IDトークン", tone: .request),
                .note(at: 1, "署名・宛先・期限は正しい", tone: .response),
                .message(from: 1, to: 0, "ログイン成功", tone: .response),
            ]),
            .init(caption: "そのIDトークンが、ログなどから漏れたとします。期限内に攻撃者が送ると、同じ検証を通り、sakuraとしてログインできます。", events: [
                .message(from: 2, to: 1, "同じIDトークン", tone: .failure),
                .note(at: 1, "署名・宛先・期限は正しい", tone: .response),
                .message(from: 1, to: 2, "ログイン成功", detail: "sakuraとして", tone: .failure),
            ]),
            .init(caption: "nonceは、サーバーがログインごとに渡す使い捨ての値です。認可サーバーが、署名するIDトークンの中に書くため、後から変えられません。", events: [
                .message(from: 1, to: 0, "nonce=n1", tone: .response),
                .message(from: 0, to: 1, "IDトークン", detail: "nonce=n1", tone: .request),
                .note(at: 1, "n1と一致。使用済みにする", tone: .response),
            ], startsNewPage: true),
            .init(caption: "攻撃者のログインには、別の値が渡されます。漏れたIDトークンに書かれた値と合わないため、サーバーはログインを断れます。", events: [
                .message(from: 1, to: 2, "nonce=n2", tone: .response),
                .message(from: 2, to: 1, "IDトークン", detail: "nonce=n1", tone: .failure),
                .note(at: 1, "n2と一致しない", tone: .failure),
                .message(from: 1, to: 2, "401", tone: .failure),
            ], secondsPerEvent: 0.7),
        ]
    )

    private static let tokenForLogin = SequenceDiagram(
        participants: ["占いアプリ", "日程調整\nアプリ", "認可\nサーバー"],
        steps: [
            .init(caption: "sakuraが、悪意のある占いアプリにも許可を出しました。占いアプリは、sakuraの情報を読める正しいアクセストークンを受け取ります。", events: [
                .message(from: 2, to: 0, "アクセストークン", detail: "sakuraが許可", tone: .response),
            ]),
            .init(caption: "占いアプリの作者が、それを日程調整アプリに送ります。トークンで利用者を問い合わせるだけの作りだと、sakuraとしてログインできます。", events: [
                .message(from: 0, to: 1, "ログイン", detail: "アクセストークン", tone: .failure),
                .message(from: 1, to: 2, "GET /userinfo", tone: .request),
                .message(from: 2, to: 1, "sakura", tone: .response),
                .message(from: 1, to: 0, "ログイン成功", detail: "sakuraとして", tone: .failure),
            ], secondsPerEvent: 0.7),
            .init(caption: "IDトークンには、どのアプリのログインのために作られたか（aud）が書かれています。占いアプリ向けのものは、日程調整アプリでは使えません。", events: [
                .message(from: 0, to: 1, "IDトークン", detail: "aud=占いアプリ", tone: .failure),
                .note(at: 1, "自分宛てではない", tone: .failure),
                .message(from: 1, to: 0, "401", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let accountLink: BlockDiagram = {
        let columns: [(x: Double, width: Double)] = [(0, 0.3), (0.32, 0.3), (0.64, 0.36)]
        func row(_ name: String, _ texts: [String], y: CGFloat, style: BlockDiagram.Block.Style = .box) -> [BlockDiagram.Block] {
            columns.indices.map { .init(id: "\(name)\($0)", text: texts[$0], x: columns[$0].x, width: columns[$0].width, y: y, style: style) }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "メールアドレスで探す", x: 0, width: 1, y: 0, style: .label),
                .init(id: "token", text: "B社：sub=5501、sakura@example.com", x: 0, width: 1, y: 28),
                .init(id: "tokenNote", text: "", x: 0, width: 1, y: 54, style: .label),
                .init(id: "emailHead", text: "", x: 0.32, width: 0.68, y: 92, style: .label),
                .init(id: "email", text: "", x: 0.32, width: 0.68, y: 118),
            ] + row("head", ["", "", ""], y: 92, style: .label)
                + row("first", ["", "", ""], y: 118)
                + row("second", ["", "", ""], y: 150)
                + [.init(id: "result", text: "", x: 0, width: 1, y: 196)],
            steps: [
                .init(caption: "攻撃者が、B社にsakuraのメールアドレスで登録しました。B社が持ち主を確かめていないと、アドレスで探すアプリでは、sakuraのアカウントに入れます。", events: [
                    .text("head0", "利用者"),
                    .text("emailHead", "メールアドレス"),
                    .text("first0", "42"),
                    .text("email", "sakura@example.com"),
                    .text("tokenNote", "B社は、持ち主を確かめていない"),
                    .mark(["token", "tokenNote"], .failure),
                    .mark(["first0", "email"], .failure),
                    .text("result", "利用者42としてログイン"),
                    .mark(["result"], .failure),
                ], startsNewPage: true),
                .init(caption: "発行元（iss）と、その中での利用者の番号（sub）の組で探します。B社の5501は登録がないので、別の利用者として扱います。", events: [
                    .text("title", "issとsubの組で探す"),
                    .text("head0", "iss"),
                    .text("head1", "sub"),
                    .text("head2", "利用者"),
                    .text("first0", "A社"),
                    .text("first1", "1069"),
                    .text("first2", "42"),
                    .mark(["token"], .request),
                    .mark(["first0", "first1"], .waiting),
                    .text("result", "一致なし：新しい利用者を作る"),
                    .mark(["result"], .response),
                ], startsNewPage: true),
                .init(caption: "sakura本人がB社もつなげたいときは、A社でログインした後の設定画面で行います。両方のログインができる人だけが、組を追加できます。", events: [
                    .text("title", "ログイン中の本人がつなげる"),
                    .text("token", "B社：sub=8820、sakura@example.com"),
                    .text("head0", "iss"),
                    .text("head1", "sub"),
                    .text("head2", "利用者"),
                    .text("first0", "A社"),
                    .text("first1", "1069"),
                    .text("first2", "42"),
                    .mark(["first0", "first1", "first2"], .request),
                    .text("second0", "B社"),
                    .text("second1", "8820"),
                    .text("second2", "42"),
                    .mark(["second0", "second1", "second2"], .response),
                    .text("result", "どちらでログインしても、利用者42"),
                    .mark(["result"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.5),
            ]
        )
    }()

    private static let clientCredentials = SequenceDiagram(
        participants: ["夜間の処理", "認可\nサーバー", "在庫API"],
        steps: [
            .init(caption: "夜間の処理が、自分のIDと秘密の値を送ります。利用者がいないので、画面も認可コードもありません。", events: [
                .message(from: 0, to: 1, "POST /token", detail: "IDと秘密の値", tone: .request),
                .message(from: 1, to: 0, "トークン", detail: "60分有効", tone: .response),
            ]),
            .init(caption: "APIを呼ぶたびに取り直さず、期限まで同じトークンを使います。APIには、利用者ではなく、夜間の処理からの呼び出しとして届きます。", events: [
                .message(from: 0, to: 2, "GET /stocks/1", tone: .request),
                .message(from: 0, to: 2, "GET /stocks/2", tone: .request),
                .note(at: 2, "sub=night-batch"),
            ]),
            .init(caption: "期限が近づいたら、同じ方法で新しいトークンを取ります。いつでも取り直せるので、リフレッシュトークンは使いません。", events: [
                .message(from: 0, to: 1, "POST /token", detail: "IDと秘密の値", tone: .request),
                .message(from: 1, to: 0, "新しいトークン", tone: .response),
            ]),
        ]
    )

    private static let logout: BlockDiagram = {
        let names = ["アプリのセッション", "認可サーバーのセッション", "リフレッシュトークン"]
        return BlockDiagram(
            blocks: [.init(id: "action", text: "ログイン中", x: 0, width: 1, y: 0, style: .label)]
                + names.indices.flatMap { row -> [BlockDiagram.Block] in [
                    .init(id: "name\(row)", text: names[row], x: 0, width: 0.58, y: 30 + CGFloat(row) * 34),
                    .init(id: "state\(row)", text: "有効", x: 0.62, width: 0.38, y: 30 + CGFloat(row) * 34),
                ] }
                + [
                    .init(id: "resultHead", text: "", x: 0, width: 1, y: 142, style: .label),
                    .init(id: "result", text: "", x: 0, width: 1, y: 170),
                ],
            steps: [
                .init(caption: "外部のアカウントでログインすると、ログインの状態は、アプリと認可サーバーの両方に残ります。", events: [
                    .mark(["state0"], .response),
                    .mark(["state1"], .response),
                    .mark(["state2"], .response),
                ]),
                .init(caption: "アプリのセッションだけを消すと、もう一度ログインを押した人は、パスワードを聞かれずに入れます。共用のPCでは、次の人が入れます。", events: [
                    .text("action", "アプリだけログアウトする"),
                    .text("state0", "削除"),
                    .mark(["state0"], .waiting),
                    .mark(["state1", "state2"], .response),
                    .text("resultHead", "もう一度「ログイン」を押すと"),
                    .text("result", "パスワードなしで入れる"),
                    .mark(["result"], .failure),
                ], startsNewPage: true),
                .init(caption: "認可サーバーのログアウトのURLへも移動させると、次はログイン画面が出ます。", events: [
                    .text("action", "認可サーバーもログアウトする"),
                    .text("state0", "削除"),
                    .mark(["state0"], .waiting),
                    .text("state1", "削除"),
                    .mark(["state1"], .waiting),
                    .mark(["state2"], .response),
                    .text("resultHead", "もう一度「ログイン」を押すと"),
                    .text("result", "ログイン画面が出る"),
                    .mark(["result"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.5),
                .init(caption: "カレンダーとの連携をやめるときは、リフレッシュトークンも無効にします。消し忘れると、アプリはAPIを使い続けられます。", events: [
                    .text("action", "連携をやめる"),
                    .text("state2", "無効"),
                    .mark(["state2"], .waiting),
                    .text("resultHead", "アクセストークンの期限が切れると"),
                    .text("result", "APIを使えなくなる"),
                    .mark(["result"], .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let errors = BlockDiagram(
        blocks: [
            .init(id: "screen", text: "1 認可サーバーの画面", x: 0, width: 0.52, y: 0),
            .init(id: "screenNote", text: "", x: 0.54, width: 0.46, y: 0, style: .label),
            .init(id: "callback", text: "2 戻ったURL", x: 0, width: 0.52, y: 54),
            .init(id: "callbackNote", text: "", x: 0.54, width: 0.46, y: 54, style: .label),
            .init(id: "token", text: "3 /token の応答", x: 0, width: 0.52, y: 108),
            .init(id: "tokenNote", text: "", x: 0.54, width: 0.46, y: 108, style: .label),
            .init(id: "api", text: "4 APIの応答", x: 0, width: 0.52, y: 162),
            .init(id: "apiNote", text: "", x: 0.54, width: 0.46, y: 162, style: .label),
        ],
        steps: [
            .init(caption: "アプリのIDか戻り先が登録と違うと、認可サーバーの画面で止まります。知らないURLへ利用者を移動させないため、アプリには戻りません。", events: [
                .text("screenNote", "登録と一致しない"),
                .mark(["screen", "screenNote"], .failure),
                .link(from: "screen", to: "callback", .failure, isBlocked: true),
            ]),
            .init(caption: "利用者が断ったときや、scopeが正しくないときは、戻ったURLにerrorが付きます。", events: [
                .link(from: "screen", to: "callback", .request),
                .mark(["screen"], .response),
                .text("callbackNote", "error=access_denied"),
                .mark(["callback", "callbackNote"], .failure),
                .link(from: "callback", to: "token", .failure, isBlocked: true),
            ], startsNewPage: true),
            .init(caption: "コードの交換に失敗したときは、画面には原因が出ません。アプリのサーバーで、応答のerrorをログに残します。", events: [
                .link(from: "screen", to: "callback", .request),
                .link(from: "callback", to: "token", .request),
                .mark(["screen", "callback"], .response),
                .text("tokenNote", "invalid_grant など"),
                .mark(["token", "tokenNote"], .failure),
                .link(from: "token", to: "api", .failure, isBlocked: true),
            ], startsNewPage: true, secondsPerEvent: 0.5),
            .init(caption: "ログインはできるのにAPIで断られるなら、応答のWWW-Authenticateヘッダーを見ます。401なら期限や宛先、403ならscopeです。", events: [
                .link(from: "screen", to: "callback", .request),
                .link(from: "callback", to: "token", .request),
                .link(from: "token", to: "api", .request),
                .mark(["screen", "callback", "token"], .response),
                .text("apiNote", "401・403"),
                .mark(["api", "apiNote"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.5),
        ]
    )
}
