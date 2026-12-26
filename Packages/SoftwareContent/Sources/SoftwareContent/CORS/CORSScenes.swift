import KnowledgeUI
import SwiftUI

/// CORS の記事に差し込むアニメーション。ブラウザの動作とエラーの文は、Chrome 159 で確かめたもの
enum CORSScenes {
    static let all: [KnowledgeScene] = [
        why.scene(id: "cors-why"),
        origin.scene(id: "cors-origin"),
        embeds.scene(id: "cors-embeds"),
        headers.scene(id: "cors-headers"),
        preflight.scene(id: "cors-preflight"),
        maxAge.scene(id: "cors-max-age"),
        credentials.scene(id: "cors-credentials"),
        originMatch.scene(id: "cors-origin-match"),
        vary.scene(id: "cors-vary"),
        notDefense.scene(id: "cors-not-defense"),
        sameOrigin.scene(id: "cors-same-origin"),
        troubleshooting.scene(id: "cors-troubleshooting"),
    ]

    private static let why = SequenceDiagram(
        participants: ["evil.example", "ブラウザ", "shop.example"],
        steps: [
            .init(caption: "ショップにログインしたまま、悪意のあるページを開きました。ページのスクリプトは、利用者のCookieで、ショップの注文を取得できます。", events: [
                .message(from: 0, to: 1, "スクリプト", tone: .failure),
                .message(from: 1, to: 2, "GET /orders", detail: "Cookie付き", tone: .request),
                .message(from: 2, to: 1, "注文の一覧", tone: .response),
            ]),
            .init(caption: "もしスクリプトが応答を読めたら、注文の一覧は、そのまま攻撃者に送られます。", events: [
                .note(at: 1, "スクリプトが読む", tone: .failure),
                .message(from: 1, to: 0, "注文の一覧", tone: .failure),
            ]),
            .init(caption: "実際のブラウザは、別のサイトの応答を、スクリプトに渡しません。", events: [
                .message(from: 0, to: 1, "スクリプト", tone: .failure),
                .message(from: 1, to: 2, "GET /orders", detail: "Cookie付き", tone: .request),
                .message(from: 2, to: 1, "注文の一覧", tone: .response),
                .note(at: 1, "スクリプトに渡さない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let origin: BlockDiagram = {
        let rows = ["https://app.example.com/cart", "http://app.example.com", "https://api.example.com", "https://app.example.com:8443"]
        func row(_ index: Int, _ text: String, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            [.text("result\(index)", text), .mark(["url\(index)", "result\(index)"], tone)]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "https://app.example.com のページと比べる", x: 0, width: 1, y: 0, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 32 + CGFloat(index) * 36
                return [
                    .init(id: "url\(index)", text: rows[index], x: 0, width: 0.66, y: y),
                    .init(id: "result\(index)", text: "", x: 0.67, width: 0.33, y: y, style: .label),
                ]
            },
            steps: [
                .init(caption: "パスだけが違うURLは、同じオリジンです。応答を、そのまま読めます。", events: row(0, "同じ", .response), secondsPerEvent: 0.8),
                .init(caption: "スキーム、ホスト、ポートの1つでも違えば、別のオリジンです。", events:
                    row(1, "スキームが違う", .failure) + row(2, "ホストが違う", .failure) + row(3, "ポートが違う", .failure), secondsPerEvent: 0.6),
                .init(caption: "そのため、サブドメインを分けた自分のAPIも、開発用に別のポートで動かすAPIも、別のオリジンです。", events: [
                    .mark(["url2", "result2"], .note), .mark(["url3", "result3"], .note),
                ], secondsPerEvent: 1),
            ]
        )
    }()

    private static let embeds: BlockDiagram = {
        let rows = ["<img> <script>", "<iframe>", "<form>", "fetch", "fetch + 許可"]
        func row(_ index: Int, _ sent: String, _ read: String, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            [
                .text("sent\(index)", sent), .mark(["sent\(index)"], .response),
                .text("read\(index)", read), .mark(["read\(index)"], tone),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "headName", text: "別のオリジンへの操作", x: 0, width: 0.42, y: 0, style: .label),
                .init(id: "headSent", text: "送る・使う", x: 0.44, width: 0.27, y: 0, style: .label),
                .init(id: "headRead", text: "中身を読む", x: 0.73, width: 0.27, y: 0, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(index) * 34
                return [
                    .init(id: "name\(index)", text: rows[index], x: 0, width: 0.42, y: y),
                    .init(id: "sent\(index)", text: "", x: 0.44, width: 0.27, y: y),
                    .init(id: "read\(index)", text: "", x: 0.73, width: 0.27, y: y),
                ]
            },
            steps: [
                .init(caption: "別のオリジンの画像、スクリプト、ページ（iframe）は、埋め込めます。JavaScriptからは、画素やHTMLを読めません。", events:
                    row(0, "できる", "できない", .failure) + row(1, "できる", "できない", .failure), secondsPerEvent: 0.35),
                .init(caption: "フォームの送信も、通信関数のfetchで送るGETも、別のオリジンに届き、処理されます。止まるのは、応答の読み取りだけです。", events:
                    row(2, "届く", "できない", .failure) + row(3, "届く", "できない", .failure), secondsPerEvent: 0.35),
                .init(caption: "応答に許可のヘッダーがあれば、fetchで中身を読めます。この許可の方法がCORSです。", events:
                    row(4, "届く", "できる", .response), secondsPerEvent: 0.5),
            ]
        )
    }()

    private static let headers = MessageDiagram(
        messages: [
            .init(title: "リクエスト", parts: [
                .init(name: "", lines: ["GET /orders HTTP/1.1", "Host: api.example.com"], color: .gray),
                .init(name: "送り元", lines: ["Origin: https://app.example.com"], color: .blue),
            ]),
            .init(title: "レスポンス", parts: [
                .init(name: "許可", lines: ["HTTP/1.1 200 OK", "Access-Control-Allow-Origin:", "  https://app.example.com"], color: .green),
                .init(name: "読めるヘッダー", lines: ["Access-Control-Expose-Headers:", "  X-Total-Count", "X-Total-Count: 120"], color: .orange),
            ]),
        ],
        steps: [
            .init(caption: "ブラウザは、ページのオリジンを、Originヘッダーに入れて送ります。JavaScriptで別の値に変えても、無視されます。", message: 0, parts: [0, 1]),
            .init(caption: "サーバーは、許可するオリジンを返します。ブラウザが2つを比べ、同じ値か、「*」であれば、応答の中身をJavaScriptに渡します。", message: 1, parts: [0]),
            .init(caption: "ヘッダーは、Content-Typeなど一部しか読めません。独自のヘッダーを読ませるには、その名前も返します。", message: 1, parts: [1]),
        ]
    )

    private static let preflight: BlockDiagram = {
        let rows = ["GET", "POST フォーム形式", "POST JSON", "GET + Authorization", "PUT・DELETE"]
        func row(_ index: Int, _ text: String, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            [.text("result\(index)", text), .mark(["name\(index)", "result\(index)"], tone)]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "headName", text: "fetchで送る内容", x: 0, width: 0.56, y: 0, style: .label),
                .init(id: "headResult", text: "最初に送るもの", x: 0.58, width: 0.42, y: 0, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(index) * 34
                return [
                    .init(id: "name\(index)", text: rows[index], x: 0, width: 0.56, y: y),
                    .init(id: "result\(index)", text: "", x: 0.58, width: 0.42, y: y),
                ]
            },
            steps: [
                .init(caption: "リンクやフォームでも送れる内容は、確認なしで送ります。CORSができる前から、別のオリジンに送れたためです。", events:
                    row(0, "そのまま送る", .response) + row(1, "そのまま送る", .response), secondsPerEvent: 0.6),
                .init(caption: "認証用のAuthorizationなど、フォームで作れない内容は、先にOPTIONSを送り、サーバーが受け付けるかを確かめます。", events:
                    row(2, "OPTIONS", .note) + row(3, "OPTIONS", .note) + row(4, "OPTIONS", .note), secondsPerEvent: 0.5),
            ]
        )
    }()

    private static let maxAge: TimelineDiagram = {
        func lane(cached: Bool) -> [TimelineDiagram.Segment] {
            var time = 0.0
            return (0 ..< 3).flatMap { index -> [TimelineDiagram.Segment] in
                var segments: [TimelineDiagram.Segment] = []
                if index == 0 || !cached {
                    segments.append(.init(start: time, end: time + 100, label: "確認", color: DiagramTone.note.color))
                    time += 100
                }
                segments.append(.init(start: time, end: time + 100, label: "POST", color: DiagramTone.request.color))
                time += 100
                return segments
            }
        }
        return TimelineDiagram(
            groups: [
                .init(title: "結果を保存しない（max-age: 0）", lanes: [.init(name: "3回送る", segments: lane(cached: false))], result: "約600ms"),
                .init(title: "結果を保存する（max-age: 600）", lanes: [.init(name: "3回送る", segments: lane(cached: true))], result: "約400ms"),
            ],
            steps: [
                .init(caption: "応答に100ミリ秒かかるAPIへ、JSONを3回送りました。毎回OPTIONSで確かめると、1回の送信が2往復になります。", group: 0, until: 600, motion: 3.6),
                .init(caption: "確認の結果を600秒保存すると、2回目からはPOSTだけで済みます。保存の時間は、Access-Control-Max-Ageで指定します。", group: 1, until: 400, motion: 2.4),
            ],
            end: 610,
            axisLabel: "経過時間"
        )
    }()

    private static let credentials = SequenceDiagram(
        participants: ["app.example.com", "api.example.com"],
        steps: [
            .init(caption: "fetchは、何も指定しないと、別のオリジンへのリクエストにCookieを付けません。ログインしていても、401になります。", events: [
                .message(from: 0, to: 1, "GET /orders", detail: "Cookieなし", tone: .request),
                .message(from: 1, to: 0, "401", tone: .failure),
            ]),
            .init(caption: "credentials: \"include\" を指定すると、Cookieが付きます。ただし、許可が「*」のままだと、応答を読めません。", events: [
                .message(from: 0, to: 1, "GET /orders", detail: "Cookie: sid=k3v9", tone: .request),
                .message(from: 1, to: 0, "200", detail: "Allow-Origin: *", tone: .failure),
                .note(at: 0, "CORSのエラー", tone: .failure),
            ]),
            .init(caption: "サーバーは、オリジンを具体的に書き、Cookieを許可するAllow-Credentialsも返します。そろうと、応答を読めます。", events: [
                .message(from: 0, to: 1, "GET /orders", detail: "Cookie: sid=k3v9", tone: .request),
                .note(at: 1, "Allow-Origin: https://app.example.com\nAllow-Credentials: true", tone: .response),
                .message(from: 1, to: 0, "200", tone: .response),
                .note(at: 0, "JavaScriptに渡す", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let originMatch: BlockDiagram = {
        let rows = ["https://app.example.com", "https://evil.example", "https://evilexample.com"]
        func rule(_ text: String, _ allowed: [Bool]) -> [BlockDiagram.Event] {
            [.text("rule", text), .mark(["rule"], .request)] + allowed.indices.flatMap { index -> [BlockDiagram.Event] in
                // 許可してよいのは、自分のアプリ（先頭の行）だけ
                let isRight = allowed[index] == (index == 0)
                return [
                    .text("result\(index)", allowed[index] ? "許可" : "許可しない"),
                    .mark(["origin\(index)", "result\(index)"], isRight ? .response : .failure),
                ]
            }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "ruleHead", text: "許可する条件", x: 0, width: 1, y: 0, style: .label),
                .init(id: "rule", text: "", x: 0, width: 1, y: 26),
                .init(id: "originHead", text: "届いたOrigin", x: 0, width: 0.66, y: 64, style: .label),
                .init(id: "resultHead", text: "返す結果", x: 0.68, width: 0.32, y: 64, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 90 + CGFloat(index) * 34
                return [
                    .init(id: "origin\(index)", text: rows[index], x: 0, width: 0.66, y: y),
                    .init(id: "result\(index)", text: "", x: 0.68, width: 0.32, y: y),
                ]
            },
            steps: [
                .init(caption: "届いたOriginをそのまま返すと、どのサイトも許可されます。Cookieも許可していれば、ログイン中の利用者のデータを、別のサイトに読まれます。", events:
                    rule("届いた値を、そのまま返す", [true, true, true]), secondsPerEvent: 0.45),
                .init(caption: "末尾だけを比べる条件も、危険です。だれでも取得できる別のドメインが、一致してしまいます。", events:
                    rule("末尾が example.com", [true, false, true]), startsNewPage: true, secondsPerEvent: 0.45),
                .init(caption: "許可するオリジンの一覧を作り、全体が一致したときだけ返します。", events:
                    rule("一覧の値と、全体が一致", [true, false, false]), startsNewPage: true, secondsPerEvent: 0.45),
            ]
        )
    }()

    private static let vary = SequenceDiagram(
        participants: ["appのページ", "CDN", "wwwのページ"],
        steps: [
            .init(caption: "appのページが、CDNからデータを取得しました。CDNは、「appを許可」と書かれた応答を保存します。", events: [
                .message(from: 0, to: 1, "GET /data", tone: .request),
                .note(at: 1, "「appを許可」を保存"),
                .message(from: 1, to: 0, "appを許可", tone: .response),
            ]),
            .init(caption: "wwwのページも、サーバーの一覧では許可されています。それでも、保存した「appを許可」が返るため、エラーになります。", events: [
                .message(from: 2, to: 1, "GET /data", tone: .request),
                .message(from: 1, to: 2, "appを許可", tone: .failure),
                .note(at: 2, "CORSのエラー", tone: .failure),
            ]),
            .init(caption: "サーバーが、応答にVary: Originを付けます。CDNは、Originの値ごとに分けて保存するので、どちらのページも読めます。", events: [
                .message(from: 0, to: 1, "GET /data", tone: .request),
                .message(from: 1, to: 0, "appを許可", detail: "Vary: Origin", tone: .response),
                .message(from: 2, to: 1, "GET /data", tone: .request),
                .note(at: 1, "Originが違うので、取り直す"),
                .message(from: 1, to: 2, "wwwを許可", detail: "Vary: Origin", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let notDefense: RegionDiagram = {
        let rows: [CGFloat] = [48, 86, 154]
        func row(_ index: Int, from id: String, _ work: String, _ read: String, isSafe: (work: Bool, read: Bool)) -> [BlockDiagram.Event] {
            [
                .link(from: id, to: "work\(index)", .request),
                .text("work\(index)", work), .mark(["work\(index)"], isSafe.work ? .response : .failure),
                .text("read\(index)", read), .mark(["read\(index)"], isSafe.read ? .response : .failure),
            ]
        }
        return RegionDiagram(
            regions: [
                .init(title: "別のサイトのページ", x: 0, width: 0.42, y: 24, height: 96),
                .init(title: "ブラウザの外", x: 0, width: 0.42, y: 130, height: 58),
            ],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "headWork", text: "API", x: 0.52, width: 0.23, y: 0, style: .label),
                    .init(id: "headRead", text: "応答", x: 0.77, width: 0.23, y: 0, style: .label),
                    .init(id: "fetch", text: "fetch", x: 0.03, width: 0.36, y: rows[0]),
                    .init(id: "form", text: "<form>", x: 0.03, width: 0.36, y: rows[1]),
                    .init(id: "curl", text: "curl", x: 0.03, width: 0.36, y: rows[2]),
                ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                    [
                        .init(id: "work\(index)", text: "", x: 0.52, width: 0.23, y: rows[index]),
                        .init(id: "read\(index)", text: "", x: 0.77, width: 0.23, y: rows[index]),
                    ]
                },
                steps: [
                    .init(caption: "どのオリジンも許可していないAPIに、別のサイトのfetchからGETが届きました。応答は読まれませんが、処理は済んでいます。", events:
                        row(0, from: "fetch", "処理する", "読めない", isSafe: (false, true)), secondsPerEvent: 0.6),
                    .init(caption: "フォームの送信は、CORSの確認を受けません。注文などの更新も、そのまま届きます。", events:
                        row(1, from: "form", "処理する", "読めない", isSafe: (false, true)), secondsPerEvent: 0.6),
                    .init(caption: "curl（リクエストを送るコマンド）やほかのサーバーには、CORSの確認がありません。応答も読めます。", events:
                        row(2, from: "curl", "処理する", "読める", isSafe: (false, false)), secondsPerEvent: 0.6),
                    .init(caption: "断るのは、APIの仕事です。リクエストごとに、利用者と権限、別のサイトから送られた操作でないかを確かめます。", events:
                        row(0, from: "fetch", "確かめる", "断る", isSafe: (true, true))
                            + row(1, from: "form", "確かめる", "断る", isSafe: (true, true))
                            + row(2, from: "curl", "確かめる", "断る", isSafe: (true, true)), startsNewPage: true, secondsPerEvent: 0.3),
                ]
            )
        )
    }()

    private static let sameOrigin = RegionDiagram(
        regions: [
            .init(title: "ブラウザ", x: 0, width: 0.44, y: 0, height: 62),
            .init(title: "ブラウザから見えるオリジン", x: 0.54, width: 0.46, y: 0, height: 62, steps: 1 ... 2, tones: [1: .response, 2: .response]),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "page", text: "localhost:5173", x: 0.03, width: 0.38, y: 28),
                .init(id: "proxy", text: "localhost:8080", x: 0.57, width: 0.4, y: 28),
                .init(id: "api", text: "", x: 0.57, width: 0.4, y: 108),
                // 並べて描く矢印の両端。文字は表示しない
                .init(id: "requestFrom", text: "", x: 0.38, width: 0.03, y: 20),
                .init(id: "requestTo", text: "", x: 0.57, width: 0.03, y: 20),
                .init(id: "responseFrom", text: "", x: 0.57, width: 0.03, y: 36),
                .init(id: "responseTo", text: "", x: 0.38, width: 0.03, y: 36),
                .init(id: "path", text: "", x: 0, width: 0.52, y: 74, style: .label),
                .init(id: "result", text: "", x: 0, width: 0.52, y: 108, style: .label),
            ],
            steps: [
                .init(caption: "開発中は、画面とAPIを別のポートで動かします。ポートが違えば別のオリジンなので、APIに許可がないと、応答を読めません。", events: [
                    .link(from: "requestFrom", to: "requestTo", .request),
                    .link(from: "responseFrom", to: "responseTo", .failure, isBlocked: true),
                    .text("path", "応答を読めない"),
                    .mark(["path"], .failure),
                ]),
                .init(caption: "画面を配る開発用のサーバーに、/apiで始まるリクエストを中継させます。ブラウザから見ると、同じオリジンだけで完結します。", events: [
                    .text("proxy", "localhost:5173"),
                    .text("api", "localhost:8080"),
                    .link(from: "page", to: "proxy", .request),
                    .text("path", "/api/orders"),
                    .link(from: "proxy", to: "api", .request),
                    .text("result", "CORSは要らない"),
                    .mark(["page", "proxy", "result"], .response),
                ], startsNewPage: true),
                .init(caption: "本番も、同じ形にできます。画面とAPIの手前に中継するプロキシを置き、パスで振り分けます。", events: [
                    .text("page", "app.example.com"),
                    .text("api", "api:8080"),
                    .text("proxy", "app.example.com"),
                    .link(from: "page", to: "proxy", .request),
                    .text("path", "/api/orders"),
                    .link(from: "proxy", to: "api", .request),
                    .text("result", "CORSは要らない"),
                    .mark(["page", "proxy", "result"], .response),
                ], startsNewPage: true),
            ]
        )
    )

    private static let troubleshooting = BlockDiagram(
        blocks: [
            .init(id: "request", text: "fetch", x: 0, width: 0.5, y: 0),
            .init(id: "status", text: "1 OPTIONSのステータス", x: 0, width: 0.5, y: 54),
            .init(id: "statusNote", text: "", x: 0.52, width: 0.48, y: 54, style: .label),
            .init(id: "allow", text: "2 OPTIONSの許可", x: 0, width: 0.5, y: 108),
            .init(id: "allowNote", text: "", x: 0.52, width: 0.48, y: 108, style: .label),
            .init(id: "main", text: "3 本体のステータス", x: 0, width: 0.5, y: 162),
            .init(id: "mainNote", text: "", x: 0.52, width: 0.48, y: 162, style: .label),
            .init(id: "header", text: "4 本体の許可", x: 0, width: 0.5, y: 216),
            .init(id: "headerNote", text: "", x: 0.52, width: 0.48, y: 216, style: .label),
        ],
        steps: [
            .init(caption: "OPTIONSが200番台でなければ、本体は送られていません。APIがOPTIONSに対応しているか、先に認証で断っていないかを見ます。", events: [
                .link(from: "request", to: "status", .request),
                .mark(["status"], .failure),
                .link(from: "status", to: "allow", .failure, isBlocked: true),
                .text("statusNote", "401・404・301"),
                .mark(["statusNote"], .failure),
            ]),
            .init(caption: "OPTIONSが200番台なら、許可の内容を見ます。オリジン、メソッド、ヘッダーのどれかが、送る内容と合っていません。", events: [
                .link(from: "request", to: "status", .request),
                .mark(["status"], .response),
                .link(from: "status", to: "allow", .request),
                .mark(["allow"], .failure),
                .link(from: "allow", to: "main", .failure, isBlocked: true),
                .text("allowNote", "Allow-で始まる値"),
                .mark(["allowNote"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.5),
            .init(caption: "本体が500や502なら、本当の原因はサーバーの障害です。エラーの応答に許可のヘッダーがないため、CORSのエラーに見えています。", events: [
                .link(from: "request", to: "status", .request),
                .link(from: "status", to: "allow", .request),
                .mark(["status", "allow"], .response),
                .link(from: "allow", to: "main", .request),
                .mark(["main"], .failure),
                .text("mainNote", "サーバーの障害"),
                .mark(["mainNote"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.5),
            .init(caption: "本体が200なら、処理は成功しています。本体の応答にも、許可のヘッダーが1つだけ付いているかを見ます。", events: [
                .link(from: "request", to: "status", .request),
                .link(from: "status", to: "allow", .request),
                .link(from: "allow", to: "main", .request),
                .mark(["status", "allow", "main"], .response),
                .link(from: "main", to: "header", .request),
                .mark(["header"], .failure),
                .text("headerNote", "ない・2つある・違う"),
                .mark(["headerNote"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.45),
        ]
    )
}
