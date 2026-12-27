import KnowledgeUI
import SwiftUI

/// 認証と認可の記事に差し込むアニメーション。ハッシュと JWT の値は、実際に計算したもの
enum AuthScenes {
    static let all: [KnowledgeScene] = [
        twoChecks.scene(id: "auth-two-checks"),
        password.scene(id: "auth-password"),
        sessionAndToken.scene(id: "auth-session-token"),
        jwt.scene(id: "auth-jwt"),
        revocation.scene(id: "auth-revocation"),
        refreshRace.scene(id: "auth-refresh-race"),
        codeFlow.scene(id: "auth-code-flow"),
        ownership.scene(id: "auth-ownership"),
        troubleshooting.scene(id: "auth-troubleshooting"),
    ]

    private static let twoChecks: BlockDiagram = {
        func pass() -> [BlockDiagram.Event] {
            [
                .link(from: "request", to: "authentication", .request),
                .together([.mark(["authentication"], .response), .text("authenticationNote", "Cookieから\n利用者42だと分かる", .response)]),
                .link(from: "authentication", to: "authorization", .request),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "ログインしていない人が、注文を開く", x: 0, width: 1, y: 0, style: .label),
                .init(id: "request", text: "注文1002を見せて\nGET /orders/1002", x: 0, width: 0.52, y: 32, lines: 2),
                .init(id: "requestNote", text: "", x: 0.56, width: 0.44, y: 32, style: .label, lines: 2),
                .init(id: "authentication", text: "1 認証\nだれかを確かめる", x: 0, width: 0.52, y: 98, lines: 2),
                .init(id: "authenticationNote", text: "", x: 0.56, width: 0.44, y: 91, style: .note, lines: 3),
                .init(id: "authorization", text: "2 認可\nしてよいかを確かめる", x: 0, width: 0.52, y: 164, lines: 2),
                .init(id: "authorizationNote", text: "", x: 0.56, width: 0.44, y: 157, style: .note, lines: 3),
                .init(id: "order", text: "注文1002\n持ち主は利用者77", x: 0, width: 0.52, y: 230, lines: 2),
                .init(id: "orderNote", text: "", x: 0.56, width: 0.44, y: 230, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "だれか分からなければ、認証で止めます。", events: [
                    .text("requestNote", "ログインを示す\nCookieがない", .failure),
                    .link(from: "request", to: "authentication", .request),
                    .mark(["authentication"], .failure),
                    .together([
                        .link(from: "authentication", to: "authorization", .failure, isBlocked: true),
                        .text("authenticationNote", "だれか分からない\n→ 401を返す\n（ログインが必要）", .failure),
                    ]),
                ]),
                .init(caption: "認証だけでは、他人の注文が見えます。", events: [
                    .text("title", "認可がない場合：利用者42が、他人の注文を開く"),
                    .text("requestNote", "利用者42の\nCookie付き"),
                    .text("authorization", "2 認可がない\n何も確かめない"),
                ] + pass() + [
                    .mark(["authorization"], .failure),
                    .together([
                        .link(from: "authorization", to: "order", .failure), .mark(["order"], .failure),
                        .text("orderNote", "他人の注文が\n表示される", .failure),
                    ]),
                ], startsNewPage: true),
                .init(caption: "認可で、注文の持ち主を確かめます。", events: [
                    .text("title", "認可がある場合：利用者42が、他人の注文を開く"),
                    .text("requestNote", "利用者42の\nCookie付き"),
                ] + pass() + [
                    .mark(["authorization"], .failure),
                    .together([
                        .link(from: "authorization", to: "order", .failure, isBlocked: true),
                        .text("authorizationNote", "持ち主は77で\n42ではない\n→ 404を返す", .failure),
                    ]),
                ], startsNewPage: true),
                .init(caption: "自分の注文なら、両方の確認を通ります。", events: [
                    .text("title", "認可がある場合：利用者42が、自分の注文を開く"),
                    .text("request", "注文1001を見せて\nGET /orders/1001"),
                    .text("requestNote", "利用者42の\nCookie付き"),
                    .text("order", "注文1001\n持ち主は利用者42"),
                ] + pass() + [
                    .together([.mark(["authorization"], .response), .text("authorizationNote", "持ち主も42\n→ 見せてよい", .response)]),
                    .together([
                        .link(from: "authorization", to: "order", .response), .mark(["order"], .response),
                        .text("orderNote", "200\n注文を返す", .response),
                    ]),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let password: BlockDiagram = {
        func save(_ name: String, _ method: String, _ value: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.link(from: "password\(name)", to: "value\(name)", tone, label: method), .text("value\(name)", value, tone)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "そのまま保存する場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "nameHead", text: "利用者", x: 0, width: 0.14, y: 34, style: .label),
                .init(id: "passwordHead", text: "利用者が決めた\nパスワード", x: 0.15, width: 0.32, y: 26, style: .label, lines: 2),
                .init(id: "valueHead", text: "データベースに\n保存する値", x: 0.62, width: 0.38, y: 26, style: .label, lines: 2),
                .init(id: "nameA", text: "A", x: 0.02, width: 0.1, y: 79),
                .init(id: "passwordA", text: "sakura123", x: 0.15, width: 0.3, y: 72, lines: 2),
                .init(id: "valueA", text: "", x: 0.64, width: 0.36, y: 72, lines: 2),
                .init(id: "nameB", text: "B", x: 0.02, width: 0.1, y: 125),
                .init(id: "passwordB", text: "sakura123", x: 0.15, width: 0.3, y: 118, lines: 2),
                .init(id: "valueB", text: "", x: 0.64, width: 0.36, y: 118, lines: 2),
                .init(id: "valueNote", text: "", x: 0, width: 1, y: 166, style: .note),
                .init(id: "leakHead", text: "", x: 0, width: 1, y: 200, style: .label),
                .init(id: "leak", text: "", x: 0, width: 1, y: 226, lines: 2),
                .init(id: "savedHead", text: "", x: 0, width: 0.58, y: 146, style: .label),
                .init(id: "saved", text: "", x: 0.64, width: 0.36, y: 146),
                .init(id: "savedNote", text: "", x: 0, width: 1, y: 186, style: .note),
            ],
            steps: [
                .init(caption: "そのまま保存すると、漏れたときに読まれます。", events: [
                    .together([save("A", "そのまま", "sakura123", .failure), save("B", "そのまま", "sakura123", .failure)]),
                    .text("leakHead", "データベースが漏れると"),
                    .text("leak", "全員のパスワードが\n読まれる", .failure),
                ]),
                .init(caption: "速く計算できると、候補を次々に試せます。", events: [
                    .text("title", "SHA-256（速く計算できるハッシュ）で保存する場合"),
                    .text("valueHead", "保存するハッシュ\n元に戻せない値"),
                    .together([save("A", "SHA-256", "0ae74d2c72af…", .failure), save("B", "SHA-256", "0ae74d2c72af…", .failure)]),
                    .text("valueNote", "同じ値なので、同じパスワードだと分かる", .failure),
                    .text("leakHead", "データベースが漏れると"),
                    .text("leak", "候補を1秒に約130万個計算して\n同じ値を探せる", .failure),
                ], startsNewPage: true),
                .init(caption: "時間のかかる計算と、乱数で守ります。", events: [
                    .text("title", "Argon2id（時間とメモリを使うハッシュ）で保存する場合"),
                    .text("passwordHead", "パスワードと\nソルト（乱数）"),
                    .text("valueHead", "ハッシュとソルト\nを保存する"),
                    .together([
                        .text("passwordA", "sakura123\n＋ソルトA", .request), .text("passwordB", "sakura123\n＋ソルトB", .request),
                        .text("valueNote", "ソルト：利用者ごとに変える乱数", .request),
                    ]),
                    .together([save("A", "Argon2id", "b371588d…\n＋ソルトA", .response), save("B", "Argon2id", "2db72564…\n＋ソルトB", .response)]),
                    .text("valueNote", "同じパスワードでも、違う値", .response),
                    .text("leakHead", "データベースが漏れても"),
                    .text("leak", "候補を1秒に約65個しか計算できず\n探し当てにくい", .response),
                ], startsNewPage: true),
                .init(caption: "ログインでは、計算し直して比べます。", events: [
                    .text("title", "ログインのとき"),
                    .text("passwordHead", "入力した値と\n保存したソルト"), .text("valueHead", "計算した値"),
                    .text("nameB", ""), .text("passwordB", ""),
                    .text("passwordA", "sakura123\n＋ソルトA", .request),
                    save("A", "Argon2id", "b371588d…", .request),
                    .text("savedHead", "登録のときに保存した値"),
                    .together([.link(from: "valueA", to: "saved", .response, label: "比べる"), .text("saved", "b371588d…", .response)]),
                    .text("savedNote", "同じ値なので、正しいパスワード", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let sessionAndToken = SequenceDiagram(
        participants: ["利用者の側", "注文API", "在庫API", "共有ストア\nIDの対応表"],
        steps: [
            .init(caption: "セッションでは、IDを毎回検索します。", events: [
                .marker("セッション：IDだけを送る"),
                .message(from: 0, to: 1, "ID k3v9", detail: "ログイン済み\nを示す値", tone: .request),
                .message(from: 1, to: 3, "k3v9はだれ？", tone: .request),
                .message(from: 3, to: 1, "利用者42", tone: .response),
                .note(at: 1, "利用者42だと分かる", tone: .response),
            ]),
            .init(caption: "消したIDは、すぐに使えなくなります。", events: [
                .marker("セッションで、ログアウトした後"),
                .note(at: 3, "k3v9を消した", tone: .note),
                .message(from: 0, to: 1, "ID k3v9", tone: .request),
                .message(from: 1, to: 3, "k3v9はだれ？", tone: .request),
                .message(from: 3, to: 1, "ない", tone: .response),
                .message(from: 1, to: 0, "401", detail: "もう使えない", tone: .response),
            ], startsNewPage: true),
            .init(caption: "トークンは、受け取ったAPIだけで確かめます。", events: [
                .marker("トークン：利用者の番号と署名を送る"),
                .message(from: 0, to: 1, "トークン", detail: "利用者42\n＋署名", tone: .request),
                .note(at: 1, "署名（発行元が作った証明）を\n公開鍵で確かめる → 利用者42", tone: .response),
                .message(from: 0, to: 2, "同じトークン", tone: .request),
                .note(at: 2, "公開鍵があれば、同じように確かめられる\n→ 共有ストアの検索は要らない", tone: .response),
            ], startsNewPage: true),
            .init(caption: "トークンは、期限が切れるまで使えます。", events: [
                .marker("トークンで、ログアウトした後"),
                .message(from: 0, to: 1, "トークン", detail: "利用者42\n＋署名", tone: .request),
                .note(at: 1, "署名は正しく、期限も切れていない\n→ ログアウトしたことは分からない", tone: .note),
                .message(from: 1, to: 0, "200", detail: "まだ使える", tone: .failure),
                .note(at: 1, "セッションと違い\n消して無効にする場所がない", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let jwt = BlockDiagram(
        blocks: [
            .init(id: "title", text: "JWT：3つの部分を「.」でつないだ文字列", x: 0, width: 1, y: 0, style: .label),
            .init(id: "headerName", text: "ヘッダー", x: 0, width: 0.21, y: 44, style: .label),
            .init(id: "payloadName", text: "ペイロード", x: 0, width: 0.21, y: 130, style: .label),
            .init(id: "signatureName", text: "署名", x: 0, width: 0.21, y: 258, style: .label),
            .init(id: "alg", text: #""alg":"ES256""#, x: 0.22, width: 0.56, y: 30),
            .init(id: "kid", text: #""kid":"k1""#, x: 0.22, width: 0.56, y: 58),
            .init(id: "iss", text: #""iss":"https://id.example""#, x: 0.22, width: 0.56, y: 96),
            .init(id: "aud", text: #""aud":"orders-api""#, x: 0.22, width: 0.56, y: 124),
            .init(id: "sub", text: #""sub":"42""#, x: 0.22, width: 0.56, y: 152),
            .init(id: "exp", text: #""exp":1798031374"#, x: 0.22, width: 0.56, y: 180),
            .init(id: "signature", text: "", x: 0.22, width: 0.56, y: 258),
            .init(id: "algNote", text: "", x: 0.79, width: 0.21, y: 30, style: .label),
            .init(id: "kidNote", text: "", x: 0.79, width: 0.21, y: 58, style: .label),
            .init(id: "issNote", text: "", x: 0.79, width: 0.21, y: 96, style: .label),
            .init(id: "audNote", text: "", x: 0.79, width: 0.21, y: 124, style: .label),
            .init(id: "subNote", text: "", x: 0.79, width: 0.21, y: 152, style: .label),
            .init(id: "expNote", text: "", x: 0.79, width: 0.21, y: 180, style: .label),
            .init(id: "note", text: "", x: 0, width: 1, y: 292, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "ヘッダーは、署名の確かめ方を示します。", events: [
                .together([.mark(["alg"], .note), .text("algNote", "署名の方式", .note)]),
                .together([.mark(["kid"], .note), .text("kidNote", "鍵の名前", .note)]),
            ]),
            .init(caption: "ペイロードに、利用者や期限が入ります。", events: [
                .together([.mark(["iss"], .request), .text("issNote", "発行元", .request)]),
                .together([.mark(["aud"], .request), .text("audNote", "宛先のAPI", .request)]),
                .together([.mark(["sub"], .request), .text("subNote", "利用者", .request)]),
                .together([.mark(["exp"], .request), .text("expNote", "期限", .request)]),
                .text("note", "暗号化していない\n→ 受け取った人は、だれでも読める"),
            ]),
            .init(caption: "署名は、上の2つの部分から計算します。", events: [
                .together([.text("note", ""), .link(from: "exp", to: "signature", .response, label: "ヘッダーとペイロードから\n発行元だけが持つ秘密鍵で計算"), .text("signature", "dtQq2XDyfRBif2C1…", .response)]),
                .text("note", "公開鍵で、内容と署名が合うかを確かめられる", .response),
            ]),
            .init(caption: "書き換えると、署名と合わなくなります。", events: [
                .together([.text("sub", #""sub":"77""#, .failure), .text("subNote", "書き換え", .failure), .text("note", "")]),
                .together([.link(from: "exp", to: "signature", .failure, label: "合わない", isBlocked: true), .mark(["signature"], .failure)]),
                .text("note", "秘密鍵がないと、合う署名を作れない\n→ 書き換えたトークンは断られる", .failure),
            ]),
        ]
    )

    private static let revocation: TimelineDiagram = {
        let valid = DiagramTone.response.color, leftover = DiagramTone.failure.color
        return TimelineDiagram(
            groups: [
                .init(title: "15分後にログアウトする利用者", lanes: [
                    .init(name: "利用者", segments: [
                        .init(start: 0, end: 15, label: "ログイン中", color: .blue),
                        .init(start: 15, end: 60, label: "ログアウトした後", color: DiagramTone.waiting.color, style: .text),
                    ]),
                ]),
                .init(title: "セッション", lanes: [
                    .init(name: "状態", segments: [
                        .init(start: 0, end: 15, label: "使える", color: valid),
                        .init(start: 15, end: 60, label: "共有ストアから消すと、もう使えない", color: valid, style: .text),
                    ]),
                ], result: "ログアウト後 0分"),
                .init(title: "期限が60分のトークン", lanes: [
                    .init(name: "状態", segments: [
                        .init(start: 0, end: 15, label: "使える", color: valid),
                        .init(start: 15, end: 60, label: "ログアウトの後も使える（盗まれた場合も）", color: leftover),
                    ]),
                ], result: "ログアウト後 45分"),
                .init(title: "期限10分のトークンを取り直す場合", lanes: [
                    .init(name: "1つ目", segments: [
                        .init(start: 0, end: 10, label: "有効", color: valid),
                        .init(start: 10, end: 60, label: "期限切れ → 新しいものを取り直す", color: DiagramTone.waiting.color, style: .text),
                    ]),
                    .init(name: "2つ目", segments: [
                        .init(start: 10, end: 15, label: "有効", color: valid),
                        .init(start: 15, end: 20, label: "5分", color: leftover),
                        .init(start: 20, end: 60, label: "ログアウトの後は、取り直しを断る", color: valid, style: .text),
                    ]),
                ], result: "ログアウト後 5分"),
            ],
            steps: [
                .init(caption: "ログアウトの後も使えるかを、比べます。", group: 0, until: 60),
                .init(caption: "セッションは、すぐに使えなくなります。", group: 1, until: 60),
                .init(caption: "期限が長いトークンは、長く残ります。", group: 2, until: 60),
                .init(caption: "期限を短くすると、残る時間が減ります。", group: 3, until: 60),
            ],
            end: 60,
            axisLabel: "ログインからの時間（右端が60分）"
        )
    }()

    private static let refreshRace = SequenceDiagram(
        participants: ["処理1\n同じアプリ", "認可サーバー\nトークンの発行元", "処理2\n同じアプリ"],
        steps: [
            .init(caption: "R1を使うと、次に使うR2が返ります。", events: [
                .marker("APIに送るアクセストークンの期限が切れた"),
                .note(at: 0, "R1：新しいトークンをもらうための値\n（リフレッシュトークン）", tone: .request),
                .message(from: 0, to: 1, "R1", detail: "取り直したい", tone: .request),
                .note(at: 1, "R1は使用済みにする"),
                .message(from: 1, to: 0, "新しいトークン", detail: "次に使うR2", tone: .response),
            ]),
            .init(caption: "使用済みのR1は、盗まれたものとして扱います。", events: [
                .message(from: 2, to: 1, "R1", detail: "処理2も取り直す", tone: .request),
                .note(at: 1, "使用済みのR1が、また来た\n→ 盗まれたとみなし、R2も無効にする", tone: .failure),
                .message(from: 1, to: 2, "invalid_grant", detail: "断る", tone: .failure),
            ]),
            .init(caption: "正しい利用者も、ログアウトさせられます。", events: [
                .marker("処理1が、次に取り直すとき"),
                .message(from: 0, to: 1, "R2", detail: "取り直したい", tone: .request),
                .message(from: 1, to: 0, "invalid_grant", detail: "断る", tone: .failure),
                .note(at: 0, "どちらの処理も取り直せない\n→ ログイン画面に戻される", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "取り直す処理を、1つにまとめます。", events: [
                .marker("アプリの中で、取り直しを1つにまとめた場合"),
                .message(from: 0, to: 1, "R1", detail: "取り直したい", tone: .request),
                .note(at: 2, "R1を送らずに\n処理1を待つ", tone: .waiting),
                .message(from: 1, to: 0, "新しいトークン", detail: "次に使うR2", tone: .response),
                .message(from: 0, to: 2, "新しいトークン", detail: "処理2も、これを使う", tone: .response),
                .note(at: 1, "R1が2回届かないので\n無効にならない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let codeFlow = SequenceDiagram(
        participants: ["ブラウザ", "自分のアプリ", "認可サーバー\n本人を確認する"],
        steps: [
            .init(caption: "パスワードは、認可サーバーにだけ入力します。", events: [
                .message(from: 0, to: 1, "ログイン", tone: .request),
                .note(at: 1, "ランダムな値 x7f を作り\nこのブラウザ用に保存（state）"),
                .message(from: 1, to: 0, "302", detail: "認可サーバーへ移動\nstate=x7f", tone: .response),
                .message(from: 0, to: 2, "GET /authorize", detail: "ログインしたい、state=x7f", tone: .request),
                .note(at: 2, "パスワードを受け取り、本人を確認\n（自分のアプリには渡さない）", tone: .response),
            ]),
            .init(caption: "確認が済むと、アプリに戻ります。", events: [
                .message(from: 2, to: 0, "302", detail: "アプリへ戻る、state=x7f\ncode=Splx（1回だけ使える認可コード）", tone: .response),
                .message(from: 0, to: 1, "/callback", detail: "code=Splx\nstate=x7f", tone: .request),
                .note(at: 1, "このブラウザ用に保存したx7fと同じ\n→ 始めたのと同じブラウザ", tone: .response),
            ], startsNewPage: true),
            .init(caption: "アプリのサーバーが、コードを交換します。", events: [
                .marker("ブラウザを通さずに交換する"),
                .message(from: 1, to: 2, "POST /token", detail: "code=Splx\nアプリの秘密の値", tone: .request),
                .message(from: 2, to: 1, "IDトークン", detail: "だれがログイン\nしたかの証明", tone: .response),
            ], startsNewPage: true),
            .init(caption: "アプリが、自分のセッションを始めます。", events: [
                .note(at: 1, "署名・発行元・宛先・期限を検証\n→ 利用者が分かる", tone: .response),
                .message(from: 1, to: 0, "Set-Cookie", detail: "ログイン済みの\nセッション", tone: .response),
            ]),
        ]
    )

    private static let ownership: BlockDiagram = {
        let rows = [("1001", "42", "本"), ("1002", "77", "靴"), ("1003", "42", "鞄")]
        func cells(_ row: Int) -> [String] { (0 ..< 3).map { "cell\(row)-\($0)" } }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "番号だけで探す場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "request", text: "利用者42が、他人の注文を開く\nGET /orders/1002", x: 0, width: 1, y: 28, lines: 2),
                .init(id: "sql1", text: "WHERE id = 1002", x: 0, width: 0.49, y: 112),
                .init(id: "sql2", text: "", x: 0.51, width: 0.49, y: 112),
                .init(id: "head0", text: "注文の番号\nid", x: 0, width: 0.32, y: 144, style: .label, lines: 2),
                .init(id: "head1", text: "持ち主\nuser_id", x: 0.34, width: 0.32, y: 144, style: .label, lines: 2),
                .init(id: "head2", text: "商品", x: 0.68, width: 0.32, y: 151, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 290, style: .note, lines: 2),
            ] + rows.indices.flatMap { row -> [BlockDiagram.Block] in
                let texts = [rows[row].0, rows[row].1, rows[row].2]
                return (0 ..< 3).map { .init(id: cells(row)[$0], text: texts[$0], x: Double($0) * 0.34, width: 0.32, y: 188 + CGFloat(row) * 32) }
            },
            steps: [
                .init(caption: "番号を変えるだけで、他人の注文を読めます。", events: [
                    .mark(["request"], .request),
                    .together([.link(from: "request", to: "sql1", .request, label: "URLの番号で探す"), .mark(["sql1"], .request)]),
                    .mark(["cell1-0"], .request),
                    .together([
                        .mark(cells(1), .failure),
                        .text("result", "持ち主を見ていないので、1件見つかる\n→ 利用者77の靴を表示してしまう（200）", .failure),
                    ]),
                ]),
                .init(caption: "条件に、ログイン中の利用者を加えます。", events: [
                    .text("title", "番号と持ち主で探す場合"),
                    .together([.mark(["request"], .request), .link(from: "request", to: "sql1", .request), .mark(["sql1"], .request)]),
                    .together([
                        .link(from: "request", to: "sql2", .request, label: "ログイン中の利用者"),
                        .text("sql2", "AND user_id = 42", .request),
                    ]),
                    .mark(["cell1-0"], .response),
                    .mark(["cell1-1"], .failure),
                    .text("result", "番号は合うが、持ち主が違う → 0件\n→ 見つからない（404）と返す", .response),
                ], startsNewPage: true),
                .init(caption: "自分の注文は、同じSQLで読めます。", events: [
                    .text("title", "番号と持ち主で探す場合"),
                    .text("request", "利用者42が、自分の注文を開く\nGET /orders/1001"),
                    .text("sql1", "WHERE id = 1001"), .text("sql2", "AND user_id = 42"),
                    .together([
                        .mark(["request", "sql1", "sql2"], .request),
                        .link(from: "request", to: "sql1", .request), .link(from: "request", to: "sql2", .request),
                    ]),
                    .together([.mark(cells(0), .response), .text("result", "番号も持ち主も合う → 自分の本を表示（200）", .response)]),
                    .text("result", "更新と削除のSQLにも\n同じ「持ち主」の条件を付ける", .note),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let troubleshooting: BlockDiagram = {
        /// 止まるまでに通る確認
        func pass(_ ids: [String]) -> BlockDiagram.Event {
            let path = ["request"] + ids
            return .together(ids.indices.map { .link(from: path[$0], to: path[$0 + 1], .request) } + [.mark(Array(ids.dropLast()), .response)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "401が返る：まず、送ったかを見る", x: 0, width: 1, y: 0, style: .label),
                .init(id: "request", text: "リクエスト", x: 0, width: 0.52, y: 32),
                .init(id: "sent", text: "1 ログインを示す値がある\n（Cookie・トークン）", x: 0, width: 0.52, y: 84, lines: 2),
                .init(id: "sentNote", text: "", x: 0.56, width: 0.44, y: 77, style: .note, lines: 3),
                .init(id: "verified", text: "2 その値が正しい\n（期限・署名など）", x: 0, width: 0.52, y: 150, lines: 2),
                .init(id: "verifiedNote", text: "", x: 0.56, width: 0.44, y: 136, style: .note, lines: 4),
                .init(id: "allowed", text: "3 その人に許している\n（役割・持ち主）", x: 0, width: 0.52, y: 216, lines: 2),
                .init(id: "allowedNote", text: "", x: 0.56, width: 0.44, y: 209, style: .note, lines: 3),
                .init(id: "response", text: "データを返す", x: 0, width: 0.52, y: 282),
                .init(id: "responseNote", text: "", x: 0.56, width: 0.44, y: 268, style: .note, lines: 3),
                .init(id: "log", text: "", x: 0, width: 1, y: 330, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "付いていなければ、送る側の問題です。", events: [
                    .link(from: "request", to: "sent", .request),
                    .together([.mark(["sent"], .failure), .link(from: "sent", to: "verified", .failure, isBlocked: true)]),
                    .text("sentNote", "付いていない\n→ 送る側を調べる", .failure),
                ]),
                .init(caption: "付いているなら、検証で止まっています。", events: [
                    .text("title", "401が返る：値は付いていた"),
                    pass(["sent", "verified"]),
                    .together([.mark(["verified"], .failure), .link(from: "verified", to: "allowed", .failure, isBlocked: true)]),
                    .text("verifiedNote", "検証に失敗\n→ 期限、署名の鍵、\n宛先、セッションの\n有無を見る", .failure),
                ], startsNewPage: true),
                .init(caption: "403なら、本人の確認は済み、許可で止まっています。", events: [
                    .text("title", "403か404が返る"),
                    pass(["sent", "verified", "allowed"]),
                    .together([.mark(["allowed"], .failure), .link(from: "allowed", to: "response", .failure, isBlocked: true)]),
                    .text("allowedNote", "許していない\n→ 役割と、SQLの\n持ち主の条件を見る", .failure),
                    .text("log", "404は、データがないときや\nURLが違うときにも返る", .note),
                ], startsNewPage: true),
                .init(caption: "ログの有無で、原因を分けます。", events: [
                    .text("title", "200なのに、他人のデータが返る"),
                    pass(["sent", "verified", "allowed", "response"]),
                    .together([.mark(["allowed"], .failure), .text("allowedNote", "原因A\n持ち主を確かめる\n条件がない", .failure)]),
                    .together([.mark(["response"], .failure), .text("responseNote", "原因B\n途中のキャッシュが\n別の人への応答を返した", .failure)]),
                    .text("log", "アプリのログに、そのリクエストがある → 原因A\nない → 原因B", .note),
                ], startsNewPage: true),
            ]
        )
    }()
}
