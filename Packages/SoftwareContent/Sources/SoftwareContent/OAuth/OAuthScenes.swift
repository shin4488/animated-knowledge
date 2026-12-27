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
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "パスワードを渡す場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "user", text: "利用者\nsakura", x: 0, width: 0.32, y: 36, lines: 2),
                .init(id: "app", text: "日程調整アプリ\n予定を読みたい", x: 0.62, width: 0.38, y: 36, lines: 2),
                .init(id: "head", text: "日程調整アプリができること", x: 0, width: 1, y: 84, style: .label),
            ] + rows.indices.flatMap { row -> [BlockDiagram.Block] in [
                .init(id: "row\(row)", text: rows[row], x: 0, width: 0.42, y: 110 + CGFloat(row) * 32),
                .init(id: "result\(row)", text: " ", x: 0.46, width: 0.54, y: 110 + CGFloat(row) * 32),
            ] } + [
                .init(id: "range", text: "", x: 0, width: 1, y: 206, style: .note),
                .init(id: "stop", text: "", x: 0, width: 0.42, y: 244, lines: 2),
                .init(id: "stopResult", text: "", x: 0.46, width: 0.54, y: 244, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "渡したアプリは、本人と同じ操作ができます。", events: [
                    .together([.link(from: "user", to: "app", .failure, label: "パスワード"), .mark(["app"], .failure)]),
                    .text("result0", "できる", .response),
                    .text("result1", "できてしまう", .failure),
                    .text("result2", "できてしまう", .failure),
                    .text("range", "予定を読むだけでよくても、範囲を絞れない", .failure),
                ]),
                .init(caption: "渡すのをやめると、ほかにも影響します。", events: [
                    .text("stop", "やめるには\nパスワードを変える", .failure),
                    .text("stopResult", "同じパスワードを渡した\nほかのアプリも動かない", .failure),
                ]),
                .init(caption: "OAuthでは、API用の値だけを渡します。", events: [
                    .text("title", "OAuthを使う場合：代わりに、API用の値を渡す"),
                    .text("user", "カレンダーの会社\nsakuraが許可した"),
                    .together([.link(from: "user", to: "app", .response, label: "アクセストークン\n予定を読むだけ用"), .mark(["app"], .response)]),
                    .text("result0", "できる", .response),
                    .text("result1", "断られる", .waiting),
                    .text("result2", "断られる", .waiting),
                    .text("range", "許した範囲だけ。使える期限も決まっている", .response),
                ], startsNewPage: true),
                .init(caption: "許可は、アプリごとに取り消せます。", events: [
                    .text("stop", "やめるには\nトークンを無効にする", .response),
                    .text("stopResult", "このアプリだけが止まる\nパスワードはそのまま", .response),
                ]),
            ]
        )
    }()

    /// 値が通る3つの場所。ブラウザを通る道と、サーバーの間だけの道を見分けられるよう、三角形に置く
    private static func places(y: CGFloat) -> [BlockDiagram.Block] {
        [
            .init(id: "browser", text: "ブラウザ\n利用者が操作", x: 0.3, width: 0.4, y: y, lines: 2),
            .init(id: "app", text: "日程調整アプリ\nのサーバー", x: 0, width: 0.38, y: y + 94, lines: 2),
            .init(id: "auth", text: "認可サーバー\n許可を確かめる", x: 0.62, width: 0.38, y: y + 94, lines: 2),
        ]
    }

    private static let messages: BlockDiagram = {
        func row(_ index: Int, _ value: String, _ meaning: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.text("value\(index)", value, tone), .text("meaning\(index)", meaning, tone)])
        }
        return BlockDiagram(
            blocks: places(y: 0) + [.init(id: "title", text: "", x: 0, width: 1, y: 144, style: .label)]
                + (0 ..< 4).flatMap { index -> [BlockDiagram.Block] in [
                    .init(id: "value\(index)", text: "", x: 0, width: 0.6, y: 172 + CGFloat(index) * 30),
                    .init(id: "meaning\(index)", text: "", x: 0.61, width: 0.39, y: 172 + CGFloat(index) * 30, style: .label),
                ] },
            steps: [
                .init(caption: "アプリは、利用者を許可の画面へ移動させます。", events: [
                    .text("title", "1. 許可を求めるURL（GET /authorize）"),
                    .link(from: "app", to: "browser", .request, label: "移動させる"),
                    .link(from: "browser", to: "auth", .request, label: "許可を求める"),
                    row(0, "client_id=scheduler", "アプリのID", .request),
                    row(1, "redirect_uri=https://…", "許可後の戻り先", .response),
                    row(2, "scope=calendar.read", "使いたい範囲", .note),
                    row(3, "response_type=code", "結果はコードで返す", .request),
                ], startsNewPage: true),
                .init(caption: "許可すると、認可コードが付いて戻ります。", events: [
                    .text("title", "2. アプリへ戻るURL（GET /callback）"),
                    .text("auth", "認可サーバー\n利用者が許可した", .response),
                    .link(from: "auth", to: "browser", .response, label: "アプリへ戻す"),
                    .link(from: "browser", to: "app", .response, label: "コードを運ぶ"),
                    row(0, "code=KQOZn7Tt…", "1回だけ使える認可コード", .note),
                ], startsNewPage: true),
                .init(caption: "コードを、トークンに交換してもらいます。", events: [
                    .text("title", "3. ブラウザを通さずに送る（POST /token）"),
                    .link(from: "app", to: "auth", .request, label: "直接送る"),
                    row(0, "code=KQOZn7Tt…", "受け取ったコード", .note),
                    row(1, "Authorization: Basic c2No…", "アプリの秘密の値", .request),
                    .text("auth", "認可サーバー\nどちらも正しい", .response),
                ], startsNewPage: true),
                .init(caption: "アプリは、APIに付けるトークンを受け取ります。", events: [
                    .text("title", "4. /token の応答"),
                    .text("auth", "認可サーバー\n正しいと確かめた"),
                    .link(from: "auth", to: "app", .response, label: "トークン"),
                    row(0, #""access_token": "eyJhbGci…""#, "APIに付けて送る値", .response),
                    row(1, #""expires_in": 600"#, "期限（600秒）", .note),
                    row(2, #""scope": "calendar.read""#, "許された範囲", .note),
                    row(3, #""refresh_token": "…""#, "期限後の取り直し用", .request),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let exposure = BlockDiagram(
        blocks: [
            .init(id: "title", text: "パスワード", x: 0, width: 1, y: 0, style: .label),
        ] + places(y: 28) + [
            .init(id: "browserNote", text: "", x: 0.72, width: 0.28, y: 28, style: .note, lines: 2),
            .init(id: "appNote", text: "", x: 0, width: 0.38, y: 170, style: .note, lines: 2),
            .init(id: "authNote", text: "", x: 0.62, width: 0.38, y: 170, style: .note, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 222, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "パスワードは、アプリには届きません。", events: [
                .text("title", "パスワードが通る場所"),
                .link(from: "browser", to: "auth", .request, label: "パスワード"),
                .text("authNote", "自分の画面で\n本人か確かめる", .response),
                .text("appNote", "受け取らない", .response),
            ], startsNewPage: true),
            .init(caption: "認可コードは、ブラウザのURLを通ります。", events: [
                .text("title", "認可コードが通る場所"),
                .link(from: "auth", to: "browser", .note, label: "認可コード"),
                .text("browserNote", "URLに入るので\n漏れることもある"),
                .link(from: "browser", to: "app", .note, label: "認可コード"),
                .text("result", "漏れたときの被害を減らすため\n1回だけ、短い時間しか使えない"),
            ], startsNewPage: true),
            .init(caption: "交換は、サーバー同士で行います。", events: [
                .text("title", "秘密の値とトークンが通る場所"),
                .link(from: "app", to: "auth", .request, label: "コードと\n秘密の値"),
                .text("authNote", "秘密の値を\n確かめる", .request),
                .together([.link(from: "authNote", to: "appNote", .response, label: "トークン"), .text("appNote", "トークンを\n受け取る", .response)]),
                .text("browserNote", "どちらも\n通らない", .response),
                .text("result", "コードを盗んだ人は、アプリの秘密の値がないので\n自分ではトークンに交換できない", .response),
            ], startsNewPage: true),
            .init(caption: "トークンをURLで返す方式は、今は避けます。", events: [
                .text("title", "以前の方式（response_type=token）"),
                .text("app", "日程調整アプリ\n画面のJavaScript"),
                .link(from: "auth", to: "browser", .failure, label: "トークン"),
                .text("browserNote", "URLが履歴に\n残る", .failure),
                .link(from: "browser", to: "app", .failure, label: "トークン"),
                .text("result", "漏れると、秘密の値がなくても\nそのままAPIで使われる", .failure),
            ], startsNewPage: true),
        ]
    )

    private static let scope: RegionDiagram = {
        func page(_ caption: String, _ events: [BlockDiagram.Event]) -> BlockDiagram.Step {
            .init(caption: caption, events: events, startsNewPage: true)
        }
        return RegionDiagram(
            regions: [.init(title: "カレンダーのAPI", x: 0, width: 1, y: 98, height: 148)],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "token", text: "トークン：sakuraが、予定を読むことだけを許可\nscope（範囲）＝calendar.read", x: 0, width: 1, y: 0, style: .label, lines: 2),
                    .init(id: "request", text: " ", x: 0.03, width: 0.57, y: 46, lines: 2),
                    .init(id: "scope", text: "範囲の確認\nアプリに許した操作か", x: 0.03, width: 0.57, y: 124, lines: 2),
                    .init(id: "scopeNote", text: "", x: 0.62, width: 0.36, y: 124, style: .note, lines: 2),
                    .init(id: "owner", text: "持ち主の確認\nsakuraの予定か", x: 0.03, width: 0.57, y: 198, lines: 2),
                    .init(id: "ownerNote", text: "", x: 0.62, width: 0.36, y: 198, style: .note, lines: 2),
                    .init(id: "result", text: "", x: 0.03, width: 0.57, y: 276, lines: 2),
                    .init(id: "resultNote", text: "", x: 0.62, width: 0.36, y: 262, style: .note, lines: 3),
                ],
                steps: [
                    page("範囲も持ち主も合うので、予定を返します。", [
                        .text("request", "アプリ：予定1を読みたい\nGET /events/1"),
                        .together([.link(from: "request", to: "scope", .request), .mark(["scope"], .response)]),
                        .text("scopeNote", "読むことは\n許されている", .response),
                        .together([.link(from: "scope", to: "owner", .request), .mark(["owner"], .response)]),
                        .text("ownerNote", "sakuraの予定", .response),
                        .together([.link(from: "owner", to: "result", .response), .text("result", "200\n予定を返す", .response)]),
                    ]),
                    page("許していない操作は、範囲の確認で止まります。", [
                        .text("request", "アプリ：予定1を消したい\nDELETE /events/1"),
                        .together([.link(from: "request", to: "scope", .request), .mark(["scope"], .failure)]),
                        .text("scopeNote", "calendar.write\n（消す許可）がない", .failure),
                        .link(from: "scope", to: "owner", .failure, isBlocked: true),
                        .text("result", "403（範囲が足りない）\ninsufficient_scope", .failure),
                        .text("resultNote", "sakura本人なら\n消せる予定でも\nアプリは消せない", .failure),
                    ]),
                    page("他人の予定は、持ち主の確認で止まります。", [
                        .text("request", "アプリ：予定9を読みたい\nGET /events/9"),
                        .together([.link(from: "request", to: "scope", .request), .mark(["scope"], .response)]),
                        .text("scopeNote", "読むことは\n許されている", .response),
                        .together([.link(from: "scope", to: "owner", .request), .mark(["owner"], .failure)]),
                        .text("ownerNote", "別の人の予定", .failure),
                        .link(from: "owner", to: "result", .failure, isBlocked: true),
                        .text("result", "404\n返さない", .failure),
                        .text("resultNote", "scopeは、本人が\n持つ権限を\n増やさない", .note),
                    ]),
                ]
            )
        )
    }()

    private static let state = SequenceDiagram(
        participants: ["攻撃者", "sakura\n利用者のブラウザ", "日程調整アプリ\n予定を読み書き"],
        steps: [
            .init(caption: "攻撃者が、他人に開かせるURLを用意します。", events: [
                .marker("stateを確かめない場合"),
                .note(at: 0, "自分のカレンダーの\n利用を許可する"),
                .note(at: 0, "戻り先のURLは開かず\n取っておく（コードA入り）"),
            ]),
            .init(caption: "そのURLを、sakuraに開かせます。", events: [
                .message(from: 0, to: 1, "URLを送る", tone: .failure),
                .message(from: 1, to: 2, "URLを開く", detail: "攻撃者のコードA", tone: .failure),
                .note(at: 2, "sakuraのアカウントに\n攻撃者のカレンダーをつなぐ", tone: .failure),
            ]),
            .init(caption: "sakuraの予定が、攻撃者に渡ります。", events: [
                .message(from: 1, to: 2, "予定を登録", tone: .request),
                .message(from: 2, to: 0, "攻撃者のカレンダーに書く", detail: "攻撃者に予定を読まれる", tone: .failure),
            ]),
            .init(caption: "stateで、始めたブラウザかを確かめます。", events: [
                .marker("stateを確かめる場合"),
                .message(from: 1, to: 2, "連携を始める", tone: .request),
                .note(at: 2, "毎回、新しい値を作り\nこのブラウザ用に保存"),
                .message(from: 2, to: 1, "許可の画面へ", detail: "state=x7f", tone: .response),
                .message(from: 1, to: 2, "戻ったURL", detail: "state=x7f", tone: .request),
                .note(at: 2, "保存した値と同じ\n→ 始めたのと同じブラウザ", tone: .response),
            ], startsNewPage: true),
            .init(caption: "攻撃者のURLは、stateが合いません。", events: [
                .marker("stateを確かめる場合"),
                .message(from: 0, to: 1, "URLを送る", tone: .failure),
                .message(from: 1, to: 2, "URLを開く", detail: "コードA\nstate=m2q", tone: .failure),
                .note(at: 2, "sakuraのブラウザ用に\n保存した値ではない", tone: .failure),
                .message(from: 2, to: 1, "断る（400）", detail: "コードAは\n使わない", tone: .response),
                .note(at: 0, "カレンダーを\nつなげない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let pkce = SequenceDiagram(
        participants: ["攻撃者", "日程調整アプリ\nログイン先", "認可サーバー\nトークンを作る"],
        steps: [
            .init(caption: "攻撃者が、盗んだコードを自分のログインに使います。", events: [
                .marker("PKCEを使わない場合"),
                .note(at: 0, "sakuraの認可コードSを\n使われる前に盗む", tone: .failure),
                .note(at: 0, "自分のログインを始め\nコードだけをSに替える", tone: .failure),
                .message(from: 0, to: 1, "コードS", detail: "＋攻撃者のstate", tone: .failure),
                .note(at: 1, "stateは攻撃者自身の値\n→ 一致してしまう", tone: .note),
            ]),
            .init(caption: "正しいアプリが、盗まれたコードを交換します。", events: [
                .marker("PKCEを使わない場合"),
                .message(from: 1, to: 2, "コードS", detail: "＋正しい秘密の値", tone: .request),
                .note(at: 2, "送ったのは正しいアプリ\n→ 秘密の値では断れない", tone: .failure),
                .message(from: 2, to: 1, "トークン", detail: "sakuraのもの", tone: .response),
                .message(from: 1, to: 0, "ログイン成功", detail: "sakuraとして", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "PKCEは、コードをログインと結び付けます。", events: [
                .marker("PKCEを使う場合：sakuraのログイン"),
                .note(at: 1, "このログインだけの値1を作る\n（verifier）"),
                .message(from: 1, to: 2, "値1のハッシュ", detail: "元に戻せない値\nブラウザ経由", tone: .request),
                .note(at: 2, "コードSと一緒に\n値1のハッシュを記録", tone: .response),
            ], startsNewPage: true),
            .init(caption: "別のログインでは、コードを使えません。", events: [
                .marker("PKCEを使う場合：攻撃者のログイン"),
                .note(at: 1, "このログインだけの値2を作る"),
                .message(from: 0, to: 1, "コードS", detail: "盗んだもの", tone: .failure),
                .message(from: 1, to: 2, "コードSと値2", tone: .request),
                .note(at: 2, "Sの記録は、値1のハッシュ\n→ 値2のハッシュとは違う", tone: .failure),
                .message(from: 2, to: 1, "交換を断る", detail: "invalid_grant", tone: .response),
                .note(at: 0, "sakuraとして入れない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let nonce = SequenceDiagram(
        participants: ["sakura\nスマートフォン", "日程調整アプリ\nのサーバー", "攻撃者"],
        steps: [
            .init(caption: "IDトークンを送って、ログインします。", events: [
                .marker("nonceがない場合"),
                .note(at: 0, "IDトークンを受け取る\n＝だれがログインしたかの証明\n（認可サーバーの署名付き）"),
                .message(from: 0, to: 1, "IDトークン", detail: "sakuraだと示す", tone: .request),
                .note(at: 1, "署名・宛先・期限が正しい\n→ ログイン成功", tone: .response),
            ]),
            .init(caption: "漏れると、期限まで他人にも使えます。", events: [
                .note(at: 2, "同じIDトークンを\nログなどから盗む", tone: .failure),
                .message(from: 2, to: 1, "IDトークン", detail: "盗んだもの", tone: .failure),
                .note(at: 1, "署名・宛先・期限が正しい", tone: .note),
                .message(from: 1, to: 2, "ログイン成功", detail: "sakuraとして", tone: .failure),
            ]),
            .init(caption: "nonceは、ログインごとの使い捨ての値です。", events: [
                .marker("nonceがある場合"),
                .message(from: 1, to: 0, "nonce=n1", detail: "今回だけの値", tone: .response),
                .note(at: 0, "認可サーバーが、n1を書いて\n署名したIDトークンを作る\n→ 後から変えられない"),
                .message(from: 0, to: 1, "IDトークン", detail: "nonce=n1", tone: .request),
                .note(at: 1, "渡したn1と同じ → 成功\nn1は使用済みにする", tone: .response),
            ], startsNewPage: true),
            .init(caption: "攻撃者には、別の値が渡されます。", events: [
                .message(from: 1, to: 2, "nonce=n2", tone: .response),
                .message(from: 2, to: 1, "盗んだIDトークン", detail: "nonce=n1", tone: .failure),
                .note(at: 1, "渡したn2と違う\n→ ログインを断る", tone: .failure),
            ]),
        ]
    )

    private static let tokenForLogin = SequenceDiagram(
        participants: ["占いアプリ\n悪意がある", "日程調整アプリ\nログイン先", "認可サーバー\nトークンを作る"],
        steps: [
            .init(caption: "sakuraは、占いアプリにも許可を出しました。", events: [
                .marker("アクセストークンでログインさせる場合"),
                .message(from: 2, to: 0, "アクセストークン", detail: "sakuraが、情報を読むのを許可", tone: .response),
                .note(at: 0, "示すのは「APIを使ってよい」だけ\n→ だれがログインしたかは示さない"),
            ]),
            .init(caption: "それを使うと、sakuraとして入れます。", events: [
                .message(from: 0, to: 1, "同じトークン", detail: "ログインに使う", tone: .failure),
                .message(from: 1, to: 2, "利用者はだれか", detail: "GET /userinfo", tone: .request),
                .message(from: 2, to: 1, "sakura", tone: .response),
                .note(at: 1, "どのアプリ用のトークンかを\n確かめていない", tone: .failure),
                .message(from: 1, to: 0, "ログイン成功", detail: "sakuraとして", tone: .failure),
            ]),
            .init(caption: "IDトークンなら、宛先を確かめられます。", events: [
                .marker("IDトークンでログインさせる場合"),
                .message(from: 2, to: 0, "IDトークン", detail: "占いアプリのログイン用\n宛先（aud）＝占いアプリ", tone: .response),
                .message(from: 0, to: 1, "同じトークン", detail: "ログインに使う", tone: .failure),
                .note(at: 1, "宛先が、自分ではない", tone: .failure),
                .message(from: 1, to: 0, "断る（401）", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let accountLink = BlockDiagram(
        blocks: [
            .init(id: "title", text: "A社でもB社でもログインできるアプリ\nメールアドレスで、同じ人かを決める場合", x: 0, width: 1, y: 0, style: .label, lines: 2),
            .init(id: "person", text: "攻撃者\nB社に登録", x: 0, width: 0.27, y: 54, lines: 2),
            .init(id: "token", text: " ", x: 0.48, width: 0.52, y: 54, lines: 2),
            .init(id: "note", text: "", x: 0, width: 0.44, y: 104, style: .note, lines: 2),
            .init(id: "table", text: "アプリに登録済みの利用者", x: 0, width: 0.48, y: 150, style: .label),
            .init(id: "key1", text: " ", x: 0.32, width: 0.68, y: 178, lines: 2),
            .init(id: "user1", text: "利用者42\nsakura本人", x: 0, width: 0.3, y: 178, lines: 2),
            .init(id: "key2", text: "", x: 0.32, width: 0.68, y: 222, lines: 2),
            .init(id: "user2", text: "", x: 0, width: 0.3, y: 222, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 270, style: .note),
        ],
        steps: [
            .init(caption: "他人のアドレスで登録した人が入れます。", events: [
                .text("key1", "メールアドレス\nsakura@example.com"),
                .together([.link(from: "person", to: "token", .failure, label: "B社で\nログイン"), .text("token", "B社の利用者5501\nsakura@example.com", .failure)]),
                .text("note", "sakuraのアドレスで登録\nB社は持ち主を確かめない", .failure),
                .together([.link(from: "token", to: "key1", .failure, label: "同じアドレスを探す"), .mark(["key1", "user1"], .failure)]),
                .text("result", "攻撃者が、sakuraのアカウントに入れる", .failure),
            ], startsNewPage: true),
            .init(caption: "発行元と番号の組なら、間違えません。", events: [
                .text("title", "発行元（iss）と、発行元が付けた番号（sub）の\n組で、同じ人かを決める場合"),
                .text("key1", "発行元 A社\n番号 1069"),
                .together([.link(from: "person", to: "token", .request, label: "B社で\nログイン"), .text("token", "発行元 B社\n番号 5501", .request)]),
                .together([.link(from: "token", to: "key1", .failure, label: "同じ組がない", isBlocked: true), .mark(["key1", "user1"], .waiting)]),
                .text("result", "sakuraとは別の、新しい利用者として扱う", .response),
            ], startsNewPage: true),
            .init(caption: "本人は、設定画面で組を追加します。", events: [
                .text("title", "sakura本人が、B社のログインも使いたい場合"),
                .text("person", "sakura本人"),
                .text("key1", " "),
                .text("user1", " "),
                .text("key2", "発行元 A社\n番号 1069"),
                .text("user2", "利用者42\nsakura本人"),
                .together([.text("person", "sakura本人\nA社で入る", .request), .mark(["key2", "user2"], .request)]),
                .together([.link(from: "person", to: "token", .response, label: "設定画面で\nB社にも入る"), .text("token", "発行元 B社\n番号 8820", .response)]),
                .together([
                    .link(from: "token", to: "key1", .response, label: "組を追加"),
                    .text("key1", "発行元 B社\n番号 8820", .response), .text("user1", "利用者42\nsakura本人", .response),
                ]),
                .text("note", "両方に入れる本人だけが\n追加できる", .response),
                .text("result", "どちらでログインしても、利用者42になる", .response),
            ], startsNewPage: true),
        ]
    )

    private static let clientCredentials = SequenceDiagram(
        participants: ["夜間の処理\n利用者はいない", "認可サーバー\nトークンを作る", "在庫API\n在庫の数を返す"],
        steps: [
            .init(caption: "プログラムが、自分の権限で許可を得ます。", events: [
                .message(from: 0, to: 1, "IDと秘密の値", detail: "処理自身のもの", tone: .request),
                .message(from: 1, to: 0, "トークン", detail: "60分有効", tone: .response),
                .note(at: 0, "許可を押す人がいないので\n画面も認可コードも使わない"),
            ]),
            .init(caption: "期限までは、同じトークンを使います。", events: [
                .message(from: 0, to: 2, "在庫1を読む", detail: "トークンを付ける", tone: .request),
                .message(from: 0, to: 2, "在庫2を読む", detail: "同じトークンを付ける", tone: .request),
                .note(at: 2, "呼び出したのは\n夜間の処理だと分かる\n（sub=night-batch）", tone: .response),
            ]),
            .init(caption: "期限が近づいたら、同じ方法で取り直します。", events: [
                .marker("60分の期限が近づく"),
                .message(from: 0, to: 1, "IDと秘密の値", detail: "もう一度送る", tone: .request),
                .message(from: 1, to: 0, "新しいトークン", tone: .response),
                .note(at: 0, "いつでも取り直せる\n→ 取り直し専用の値\n（リフレッシュトークン）は不要", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let logout = BlockDiagram(
        blocks: [
            .init(id: "title", text: "ログインしたとき", x: 0, width: 1, y: 0, style: .label),
            .init(id: "user", text: "利用者のブラウザ", x: 0.3, width: 0.4, y: 32),
            .init(id: "app", text: " ", x: 0, width: 0.37, y: 136, lines: 2),
            .init(id: "auth", text: " ", x: 0.63, width: 0.37, y: 136, lines: 2),
            .init(id: "appName", text: "日程調整アプリ", x: 0, width: 0.37, y: 178, style: .label),
            .init(id: "authName", text: "認可サーバー", x: 0.63, width: 0.37, y: 178, style: .label),
            .init(id: "result", text: "", x: 0, width: 1, y: 212, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "ログインの状態は、2か所に残ります。", events: [
                .together([.link(from: "user", to: "auth", .request, label: "パスワード"), .text("auth", "セッション\nログイン中", .response)]),
                .together([.link(from: "user", to: "app", .request, label: "ログイン"), .text("app", "セッション\nログイン中", .response)]),
                .text("result", "ログインの状態の記録（セッション）を\n別々に持つ"),
            ]),
            .init(caption: "片方が残ると、次の人が入れてしまいます。", events: [
                .text("title", "アプリだけログアウトした場合"),
                .text("app", "セッション\nログイン中"),
                .text("auth", "セッション\nログイン中"),
                .together([.link(from: "user", to: "app", .request, label: "ログアウト"), .text("app", "セッション\n削除した", .waiting)]),
                .text("auth", "セッション\nログイン中のまま", .failure),
                .link(from: "user", to: "auth", .failure, label: "次の人が\nログインを押す"),
                .text("result", "パスワードを聞かれずに入れる\n（共用のPCでは、他人が入れる）", .failure),
            ], startsNewPage: true),
            .init(caption: "両方の記録を消すと、安全に終われます。", events: [
                .text("title", "認可サーバーもログアウトした場合"),
                .text("app", "セッション\nログイン中"),
                .text("auth", "セッション\nログイン中"),
                .together([.link(from: "user", to: "app", .request, label: "ログアウト"), .text("app", "セッション\n削除した", .waiting)]),
                .together([.link(from: "user", to: "auth", .request, label: "ログアウトの\nURLへ移動"), .text("auth", "セッション\n削除した", .waiting)]),
                .text("result", "次にログインを押すと\nログイン画面が出て、パスワードを聞かれる", .response),
            ], startsNewPage: true),
            .init(caption: "トークンを取り直す値が、残っています。", events: [
                .text("title", "連携をやめ、リフレッシュトークンを無効にし忘れた場合"),
                .text("app", "リフレッシュ\nトークン"),
                .text("auth", "リフレッシュ\nトークンは有効"),
                .link(from: "user", to: "app", .request, label: "連携をやめる"),
                .together([.link(from: "app", to: "auth", .failure, label: "トークンを\n取り直せる"), .mark(["app", "auth"], .failure)]),
                .text("result", "アプリは、カレンダーのAPIを\n使い続けられる", .failure),
            ], startsNewPage: true),
            .init(caption: "無効にすると、取り直せなくなります。", events: [
                .text("title", "連携をやめ、リフレッシュトークンを無効にした場合"),
                .text("app", "リフレッシュ\nトークン"),
                .text("auth", "リフレッシュ\nトークンは有効"),
                .link(from: "user", to: "app", .request, label: "連携をやめる"),
                .together([.link(from: "app", to: "auth", .request, label: "無効にする"), .text("auth", "リフレッシュ\nトークンは無効", .waiting)]),
                .text("result", "今のアクセストークンの期限が切れると\nAPIを使えなくなる", .response),
            ], startsNewPage: true),
        ]
    )

    private static let errors: BlockDiagram = {
        let stages = [
            ("1. 認可サーバーの画面", "利用者に許可を求める"),
            ("2. アプリへ戻ったURL", "認可コードを受け取る"),
            ("3. /token の応答", "コードを交換する"),
            ("4. APIの応答", "トークンで呼び出す"),
        ]
        func stop(at stage: Int, _ note: String) -> [BlockDiagram.Event] {
            [.together([.mark(["stage\(stage)"], .failure)] + (stage < 3 ? [.link(from: "stage\(stage)", to: "stage\(stage + 1)", .failure, isBlocked: true)] : [])),
             .text("note\(stage)", note, .failure)]
        }
        func pass(_ stage: Int) -> BlockDiagram.Event {
            .together([.link(from: "stage\(stage)", to: "stage\(stage + 1)", .request), .mark(["stage\(stage)"], .response)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "head", text: "進む順番", x: 0, width: 0.49, y: 0, style: .label),
                .init(id: "noteHead", text: "止まったときに見る所と原因", x: 0.51, width: 0.49, y: 0, style: .label),
            ] + stages.indices.flatMap { index -> [BlockDiagram.Block] in [
                .init(id: "stage\(index)", text: "\(stages[index].0)\n\(stages[index].1)", x: 0, width: 0.49, y: 35 + CGFloat(index) * 72, lines: 2),
                .init(id: "note\(index)", text: "", x: 0.51, width: 0.49, y: 28 + CGFloat(index) * 72, style: .note, lines: 3),
            ] },
            steps: [
                .init(caption: "登録と違うと、アプリには戻りません。", events: stop(at: 0, "アプリのIDか戻り先が違う\n知らないURLへ送らないよう\nこの画面で止める")),
                .init(caption: "許可されないと、URLにerrorが付きます。", events: [pass(0)] + stop(at: 1, "URLのerrorを見る\n利用者が断ったか\nscopeが正しくない")),
                .init(caption: "交換に失敗した原因は、画面には出ません。", events: [pass(1)] + stop(at: 2, "画面でなくアプリのログを見る\ninvalid_grantなら\nコードの期限切れなど")),
                .init(caption: "APIが断った理由は、ヘッダーで分かります。", events: [pass(2)] + stop(at: 3, "WWW-Authenticateヘッダー\n401なら期限や宛先\n403ならscopeが原因")),
            ]
        )
    }()
}
