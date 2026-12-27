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
        participants: ["evil.example\n悪意のあるサイト", "ブラウザ\n利用者の端末", "shop.example\nショップ"],
        steps: [
            .init(caption: "別のサイトのスクリプトも、利用者の端末で動きます。", events: [
                .note(at: 1, "ショップのログインを示すCookieを保存\nSameSite=None：別サイトからの送信にも付く"),
                .message(from: 0, to: 1, "スクリプト", detail: "ページを開くと\n自動で動く", tone: .failure),
                .message(from: 1, to: 2, "GET /orders", detail: "注文を取得\nCookie付き", tone: .request),
                .note(at: 2, "本人とみなす"),
                .message(from: 2, to: 1, "注文の一覧", tone: .response),
            ]),
            .init(caption: "読めると、注文の内容が攻撃者に渡ります。", events: [
                .marker("もし、スクリプトが読めたら"),
                .message(from: 1, to: 0, "注文の一覧", detail: "攻撃者に届く", tone: .failure),
                .note(at: 1, "利用者の端末からつながる\n社内のサーバーの応答も、同じように届く", tone: .failure),
            ]),
            .init(caption: "そのため、ブラウザが読み取りを止めます。", events: [
                .marker("実際のブラウザ（同一オリジンポリシー）"),
                .message(from: 0, to: 1, "スクリプト", tone: .failure),
                .message(from: 1, to: 2, "GET /orders", detail: "Cookie付き", tone: .request),
                .message(from: 2, to: 1, "注文の一覧", tone: .response),
                .note(at: 1, "別のオリジンの応答なので\nスクリプトに渡さない", tone: .response),
                .message(from: 1, to: 0, "注文", tone: .failure, isLost: true),
                .note(at: 0, "何も届かない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let origin: BlockDiagram = {
        let columns: [(x: Double, width: Double)] = [(0, 0.18), (0.2, 0.4), (0.62, 0.17), (0.81, 0.19)]
        let names = ["スキーム", "ホスト（サーバー名）", "ポート", "パス"]
        func row(_ name: String, y: CGFloat, texts: [String]) -> [BlockDiagram.Block] {
            columns.indices.map { .init(id: "\(name)-\($0)", text: texts[$0], x: columns[$0].x, width: columns[$0].width, y: y) }
        }
        let others = [
            ["https", "app.example.com", "省略", "/cart"], ["http", "app.example.com", "省略", "/"],
            ["https", "api.example.com", "省略", "/"], ["https", "app.example.com", "8443", "/"],
        ]
        func compare(_ index: Int, differsAt column: Int, _ text: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.mark(["other\(index)-\(column)"], tone), .text("result\(index)", text, tone)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "開いているページ　https://app.example.com/", x: 0, width: 1, y: 0, style: .label),
                .init(id: "originNote", text: "", x: 0, width: 0.79, y: 80, style: .note),
                .init(id: "otherTitle", text: "ページのJavaScriptで、ほかのURLの応答を読む", x: 0, width: 1, y: 108, style: .label),
                .init(id: "conclusion", text: "", x: 0, width: 1, y: 371, style: .note),
            ] + row("page", y: 26, texts: ["https", "app.example.com", "省略", "/"])
                + columns.indices.map {
                    .init(id: "name\($0)", text: $0 == 3 ? names[3] : "", x: columns[$0].x, width: columns[$0].width, y: 52, style: .label)
                }
                + others.indices.flatMap { index -> [BlockDiagram.Block] in
                    let y = 132 + CGFloat(index) * 60
                    return row("other\(index)", y: y, texts: others[index])
                        + [.init(id: "result\(index)", text: "", x: 0, width: 1, y: y + 27, style: .note)]
                },
            steps: [
                .init(caption: "URLの先頭にある3つを、組にして見ます。", events: (0 ..< 3).map { index in
                    .together([.mark(["page-\(index)"], .request), .text("name\(index)", names[index], .request)])
                } + [.text("originNote", "この3つの組が、オリジン", .request)]),
                .init(caption: "パスは、オリジンに入りません。", events: [
                    compare(0, differsAt: 3, "パスだけ違う → 同じオリジン。読める", .response),
                ]),
                .init(caption: "1つでも違えば、別のオリジンです。", events: [
                    compare(1, differsAt: 0, "スキームが違う → 別のオリジン", .failure),
                    compare(2, differsAt: 1, "ホストが違う → 自分のAPIでも、別のオリジン", .failure),
                    compare(3, differsAt: 2, "ポートが違う → 開発用に分けたAPIも、別のオリジン", .failure),
                    .text("conclusion", "別のオリジンの応答は、許可がないと読めない", .failure),
                ]),
            ]
        )
    }()

    private static let embeds: BlockDiagram = {
        let rows = ["画像\n<img>", "スクリプト\n<script>", "別のページ\n<iframe>", "フォーム送信\n<form>", "fetchのGET\n通信する関数", ""]
        func use(_ index: Int, _ text: String) -> BlockDiagram.Event {
            .together([.link(from: "name\(index)", to: "use\(index)", .response), .text("use\(index)", text, .response)])
        }
        func cannotRead(_ index: Int, _ text: String) -> BlockDiagram.Event {
            .together([.link(from: "use\(index)", to: "read\(index)", .failure, isBlocked: true), .text("read\(index)", text, .failure)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "headName", text: "別のオリジンへ\nすること", x: 0, width: 0.29, y: 0, style: .label, lines: 2),
                .init(id: "headUse", text: "使う・送る", x: 0.37, width: 0.27, y: 0, style: .label, lines: 2),
                .init(id: "headRead", text: "JavaScriptで\n中身を読む", x: 0.72, width: 0.28, y: 0, style: .label, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 316, style: .note, lines: 2),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 44 + CGFloat(index) * 45
                return [
                    .init(id: "name\(index)", text: rows[index], x: 0, width: 0.29, y: y, lines: 2),
                    .init(id: "use\(index)", text: "", x: 0.37, width: 0.27, y: y, lines: 2),
                    .init(id: "read\(index)", text: "", x: 0.72, width: 0.28, y: y, lines: 2),
                ]
            },
            steps: [
                .init(caption: "埋め込んで使えても、中身は読めません。", events: [
                    use(0, "表示できる"), cannotRead(0, "画素を\n読めない"),
                    use(1, "動かせる"), cannotRead(1, "中身を\n読めない"),
                    use(2, "表示できる"), cannotRead(2, "HTMLを\n読めない"),
                ]),
                .init(caption: "送った内容は届き、処理もされます。", events: [
                    use(3, "届いて\n処理される"), cannotRead(3, "応答を\n読めない"),
                    use(4, "届いて\n処理される"), cannotRead(4, "応答を\n読めない"),
                    .text("result", "どれも、止まるのは中身を読むことだけ"),
                ]),
                .init(caption: "サーバーが許可すれば、応答を読めます。", events: [
                    .together([.text("name5", "fetchのGET\n応答に許可あり", .request), .text("result", "")]),
                    use(5, "届いて\n処理される"),
                    .together([.link(from: "use5", to: "read5", .response), .text("read5", "応答を\n読める", .response)]),
                    .text("result", "サーバーが許可のヘッダーを付ける方法が、CORS\n（Cross-Origin Resource Sharing）", .response),
                ]),
            ]
        )
    }()

    private static let headers = BlockDiagram(
        blocks: [
            // 1ページ目：送り元と許可を比べる
            .init(id: "requestName", text: "", x: 0, width: 0.69, y: 0, style: .label),
            .init(id: "request", text: "", x: 0, width: 0.69, y: 26),
            .init(id: "requestNote", text: "", x: 0, width: 0.69, y: 54, style: .note, lines: 2),
            .init(id: "responseName", text: "", x: 0, width: 0.69, y: 106, style: .label),
            .init(id: "response", text: "", x: 0, width: 0.69, y: 132, lines: 2),
            .init(id: "responseNote", text: "", x: 0, width: 0.69, y: 174, style: .note),
            .init(id: "compare", text: "", x: 0.78, width: 0.22, y: 79, lines: 3),
            .init(id: "body", text: "", x: 0, width: 0.34, y: 226),
            .init(id: "script", text: "", x: 0.6, width: 0.4, y: 226),
            .init(id: "bodyNote", text: "", x: 0, width: 1, y: 258, style: .note),
            // 2ページ目：読めるヘッダー
            .init(id: "headerName", text: "", x: 0, width: 0.69, y: 0, style: .label),
            .init(id: "readName", text: "", x: 0.78, width: 0.22, y: 0, style: .label),
            .init(id: "standard", text: "", x: 0, width: 0.62, y: 26),
            .init(id: "standardRead", text: "", x: 0.78, width: 0.22, y: 26),
            .init(id: "standardNote", text: "", x: 0, width: 0.62, y: 54, style: .note),
            .init(id: "custom", text: "", x: 0, width: 0.62, y: 96),
            .init(id: "customRead", text: "", x: 0.78, width: 0.22, y: 96),
            .init(id: "customNote", text: "", x: 0, width: 0.62, y: 124, style: .note),
            .init(id: "expose", text: "", x: 0, width: 0.75, y: 172, lines: 2),
            .init(id: "exposeNote", text: "", x: 0, width: 0.75, y: 214, style: .note),
        ],
        steps: [
            .init(caption: "ブラウザは、どのページからかを伝えます。", events: [
                .text("requestName", "リクエスト（ブラウザ → API）"),
                .text("request", "Origin: https://app.example.com", .request),
                .text("requestNote", "ページのオリジンを自動で書く\nJavaScriptでは変えられない", .request),
            ], startsNewPage: true),
            .init(caption: "2つが合うと、応答の中身を読めます。", events: [
                .text("responseName", "レスポンス（API → ブラウザ）"),
                .text("response", "Access-Control-Allow-Origin:\nhttps://app.example.com", .response),
                .text("responseNote", "応答を読ませてよいオリジン", .response),
                .together([
                    .link(from: "request", to: "compare", .note), .link(from: "response", to: "compare", .note),
                    .text("compare", "ブラウザが\n比べる", .note),
                ]),
                .text("compare", "ブラウザが\n比べる\n→ 同じ", .response),
                .text("body", "応答の中身"),
                .together([.link(from: "body", to: "script", .response, label: "渡す"), .text("script", "JavaScript", .response)]),
                .text("bodyNote", "同じ値か、「*」（どこでもよい）のときだけ渡す"),
            ]),
            .init(caption: "ヘッダーは、一部しか読めません。", events: [
                .text("headerName", "応答のヘッダー（APIが付ける）"), .text("readName", "JavaScript"),
                .text("standard", "Content-Type"), .text("custom", "X-Total-Count: 120"),
                .text("standardNote", "はじめから読める一部のもの", .response),
                .together([.link(from: "standard", to: "standardRead", .response), .text("standardRead", "読める", .response)]),
                .text("customNote", "APIが決めた、独自のもの", .failure),
                .together([.link(from: "custom", to: "customRead", .failure, isBlocked: true), .text("customRead", "読めない", .failure)]),
            ], startsNewPage: true),
            .init(caption: "独自のものも、APIが指定すれば読めます。", events: [
                .text("expose", "Access-Control-Expose-Headers:\nX-Total-Count", .response),
                .text("exposeNote", "APIが、読ませるヘッダーの名前を書く", .response),
                .together([.link(from: "custom", to: "customRead", .response), .text("customRead", "読める", .response), .text("customNote", "名前を書いたので、読める", .response)]),
            ]),
        ]
    )

    private static let preflight = SequenceDiagram(
        participants: ["ブラウザ\nfetchで送る", "API\n別のオリジン"],
        steps: [
            .init(caption: "フォームで送れる内容は、すぐに送ります。", events: [
                .marker("リンクやフォームでも送れる内容"),
                .note(at: 0, "GET\nフォーム形式のPOST", tone: .request),
                .note(at: 0, "フォーム形式のContent-Type（本文の型）\napplication/x-www-form-urlencoded\nmultipart/form-data\ntext/plain", tone: .waiting),
                .message(from: 0, to: 1, "本体のリクエスト", detail: "確認なしで送る", tone: .request),
                .note(at: 1, "CORSができる前から\n届いていた内容"),
            ]),
            .init(caption: "それ以外は、先に許可を確かめます。", events: [
                .marker("フォームでは作れない内容"),
                .note(at: 0, "JSONのPOST\nPUT、DELETE\nAuthorization（認証用）付き", tone: .request),
                .message(from: 0, to: 1, "OPTIONS（プリフライト）", detail: "この内容を送ってよいか", tone: .note),
                .message(from: 1, to: 0, "許可する内容", detail: "オリジン、メソッド、\nヘッダーの名前", tone: .response),
                .note(at: 0, "許可の中にあるか比べる"),
            ], startsNewPage: true),
            .init(caption: "許可がなければ、本体を送りません。", events: [
                .marker("ある場合"),
                .message(from: 0, to: 1, "本体のリクエスト", tone: .request),
                .marker("ない場合"),
                .message(from: 0, to: 1, "本体を送らない", tone: .request, isLost: true),
            ]),
        ]
    )

    private static let maxAge: TimelineDiagram = {
        func check(at start: Double) -> TimelineDiagram.Segment {
            .init(start: start, end: start + 100, label: "確認", color: DiagramTone.note.color)
        }
        func send(at start: Double) -> TimelineDiagram.Segment {
            .init(start: start, end: start + 100, label: "POST", color: DiagramTone.request.color)
        }
        func text(_ label: String, _ start: Double, _ end: Double, _ tone: DiagramTone) -> TimelineDiagram.Segment {
            .init(start: start, end: end, label: label, color: tone.color, style: .text)
        }
        return TimelineDiagram(
            groups: [
                .init(title: "結果を保存しない（Max-Age: 0）", lanes: [
                    .init(name: "1回目", segments: [check(at: 0), send(at: 100), text("1回送るのに、2往復かかる", 200, 550, .note)]),
                    .init(name: "2回目", segments: [check(at: 200), send(at: 300)]),
                    .init(name: "3回目", segments: [check(at: 400), send(at: 500)]),
                ], result: "約600ミリ秒"),
                .init(title: "結果を600秒保存する（Max-Age: 600）", lanes: [
                    .init(name: "1回目", segments: [check(at: 0), send(at: 100), text("確認の結果を保存", 200, 400, .response)]),
                    .init(name: "2回目", segments: [text("確認は要らない", 0, 200, .response), send(at: 200)]),
                    .init(name: "3回目", segments: [text("確認は要らない", 0, 300, .response), send(at: 300)]),
                ], result: "約400ミリ秒"),
            ],
            steps: [
                .init(caption: "毎回、本体の前に確認が入ります。", group: 0, until: 600),
                .init(caption: "2回目からは、本体だけで済みます。", group: 1, until: 400),
            ],
            end: 610,
            axisLabel: "時間（確認はOPTIONS。1往復は100ミリ秒）"
        )
    }()

    private static let credentials = SequenceDiagram(
        participants: ["app.example.com\nログイン中のページ", "api.example.com\n別のオリジンのAPI"],
        steps: [
            .init(caption: "別のオリジンには、Cookieを付けません。", events: [
                .marker("fetchに、何も指定しない"),
                .message(from: 0, to: 1, "GET /orders", detail: "Cookieなし", tone: .request),
                .note(at: 1, "だれか分からない", tone: .failure),
                .message(from: 1, to: 0, "401", detail: "未ログインとして断る", tone: .failure),
            ]),
            .init(caption: "Cookieが付いても、「*」では読めません。", events: [
                .marker(#"credentials: "include" を指定"#),
                .message(from: 0, to: 1, "GET /orders", detail: "Cookieあり", tone: .request),
                .note(at: 1, "本人と分かる", tone: .response),
                .message(from: 1, to: 0, "注文の一覧", detail: "Access-Control-\nAllow-Origin: *", tone: .failure),
                .note(at: 0, "「*」（どこでもよい）は\nCookieありでは無効\n→ CORSのエラー", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "相手とCookieの両方を、許可します。", events: [
                .marker("APIの許可を直す"),
                .message(from: 0, to: 1, "GET /orders", detail: "Cookieあり", tone: .request),
                .note(at: 1, "Access-Control-Allow-Origin:\nhttps://app.example.com\n→ 相手のオリジンを、具体的に書く", tone: .response),
                .note(at: 1, "Access-Control-Allow-Credentials: true\n→ Cookieありでも、読ませてよい", tone: .response),
                .message(from: 1, to: 0, "注文の一覧", detail: "許可が2つともある", tone: .response),
                .note(at: 0, "JavaScriptで読める", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let originMatch: BlockDiagram = {
        let rows = ["https://app.example.com\n自分のアプリ", "https://evil.example\n悪意のあるサイト", "https://evilexample.com\nだれでも取得できる別のドメイン"]
        func rule(_ kind: String, _ text: String, allowed: [Bool], conclusion: String) -> [BlockDiagram.Event] {
            // 許可してよいのは、自分のアプリ（先頭の行）だけ
            let isSafe = allowed == [true, false, false]
            return [.text("ruleHead", "APIが許可する条件（\(kind)）"), .text("rule", text)] + allowed.indices.map { index in
                let tone: DiagramTone = allowed[index] == (index == 0) ? .response : .failure
                return .together([
                    .link(from: "origin\(index)", to: "result\(index)", tone),
                    .text("result\(index)", allowed[index] ? "許可する" : "断る", tone),
                ])
            } + [.text("conclusion", conclusion, isSafe ? .response : .failure)]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "ruleHead", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "rule", text: "", x: 0, width: 1, y: 26, lines: 2),
                .init(id: "originHead", text: "届いたOrigin（送り元）", x: 0, width: 0.66, y: 74, style: .label),
                .init(id: "resultHead", text: "APIの返事", x: 0.75, width: 0.25, y: 74, style: .label),
                .init(id: "conclusion", text: "", x: 0, width: 1, y: 238, style: .note, lines: 2),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 100 + CGFloat(index) * 45
                return [
                    .init(id: "origin\(index)", text: rows[index], x: 0, width: 0.66, y: y, lines: 2),
                    .init(id: "result\(index)", text: " ", x: 0.75, width: 0.25, y: y, lines: 2),
                ]
            },
            steps: [
                .init(caption: "どのサイトも許可する、危険な条件です。", events: rule(
                    "危険な例1", "届いた値を、そのまま返す\n（Cookieと一緒に使えない「*」の代わり）", allowed: [true, true, true],
                    conclusion: "Cookieも許可していると、ログイン中の\n利用者のデータを、どのサイトにも読まれる"
                ), startsNewPage: true),
                .init(caption: "似た名前のドメインが通る、危険な条件です。", events: rule(
                    "危険な例2", "末尾が example.com なら許可\n（前の部分は見ない）", allowed: [true, false, true],
                    conclusion: "evilexample.com も、末尾は example.com\n攻撃者が取得すると、読まれる"
                ), startsNewPage: true),
                .init(caption: "自分のアプリだけを許可する、安全な条件です。", events: rule(
                    "安全な例", "一覧の値と、全体が同じなら許可\n一覧：https://app.example.com", allowed: [true, false, false],
                    conclusion: "読めるのは、一覧に書いた\n自分のアプリだけ"
                ), startsNewPage: true),
            ]
        )
    }()

    private static let vary = SequenceDiagram(
        participants: ["appのページ\napp.example.com", "CDN\n応答を保存して返す", "wwwのページ\nwww.example.com"],
        steps: [
            .init(caption: "CDNは、appに返した応答を保存します。", events: [
                .message(from: 0, to: 1, "GET /data", tone: .request),
                .note(at: 1, "サーバーから取得して保存\n許可の値は、届いたOriginのapp"),
                .message(from: 1, to: 0, "データ", detail: "appを許可", tone: .response),
                .note(at: 0, "読める", tone: .response),
            ]),
            .init(caption: "wwwには、appだけを許可した応答が返ります。", events: [
                .message(from: 2, to: 1, "GET /data", tone: .request),
                .note(at: 1, "同じURLなので\n保存した応答を使い回す", tone: .failure),
                .message(from: 1, to: 2, "データ", detail: "appを許可", tone: .failure),
                .note(at: 2, "サーバーはwwwも許可しているのに\nCORSのエラー", tone: .failure),
            ]),
            .init(caption: "CDNは、Originごとに分けて保存します。", events: [
                .marker("サーバーが応答に Vary: Origin を付ける"),
                .message(from: 0, to: 1, "GET /data", tone: .request),
                .note(at: 1, "Originごとに分けて保存する指示\n→ app用として保存"),
                .message(from: 1, to: 0, "データ", detail: "appを許可", tone: .response),
                .message(from: 2, to: 1, "GET /data", tone: .request),
                .note(at: 1, "Originが違うので取り直す\nwww用として、別に保存"),
                .message(from: 1, to: 2, "データ", detail: "wwwを許可", tone: .response),
                .note(at: 2, "読める", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let notDefense: RegionDiagram = {
        let sources = ["fetch", "form", "curl"]
        let rows: [CGFloat] = [86, 124, 192]
        func arrive(_ index: Int, _ work: String, _ read: String, _ readTone: DiagramTone) -> [BlockDiagram.Event] {
            [
                .together([.link(from: sources[index], to: "work\(index)", .request), .text("work\(index)", work, .failure)]),
                .text("read\(index)", read, readTone),
            ]
        }
        return RegionDiagram(
            regions: [
                .init(title: "別のサイトのページ", x: 0, width: 0.42, y: 62, height: 96),
                .init(title: "ブラウザの外", x: 0, width: 0.42, y: 168, height: 58),
            ],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "headWork", text: "", x: 0.51, width: 0.24, y: 24, style: .label, lines: 2),
                    .init(id: "headRead", text: "", x: 0.77, width: 0.23, y: 24, style: .label, lines: 2),
                    .init(id: "fetch", text: "fetch（GET）", x: 0.03, width: 0.36, y: rows[0]),
                    .init(id: "form", text: "フォーム（POST）", x: 0.03, width: 0.36, y: rows[1]),
                    .init(id: "curl", text: "curl（コマンド）", x: 0.03, width: 0.36, y: rows[2]),
                    .init(id: "check", text: "", x: 0.54, width: 0.46, y: 82, lines: 8),
                    .init(id: "note", text: "", x: 0, width: 1, y: 236, style: .note),
                ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                    [
                        .init(id: "work\(index)", text: "", x: 0.51, width: 0.24, y: rows[index]),
                        .init(id: "read\(index)", text: "", x: 0.77, width: 0.23, y: rows[index]),
                    ]
                },
                steps: [
                    .init(caption: "許可していなくても、GETは届きます。", events: [
                        .text("title", "CORSの許可を返さないAPIに送る"), .text("headWork", "APIに\n届くと"), .text("headRead", "応答を\n読めるか"),
                    ] + arrive(0, "処理が済む", "読めない", .response) + [.text("note", "このGETで止まるのは、応答を読むことだけ", .failure)], startsNewPage: true),
                    .init(caption: "フォームでは、更新の操作も届きます。", events:
                        [.text("note", "フォームの送信は、CORSの確認を受けない", .failure)] + arrive(1, "更新が済む", "読めない", .response)),
                    .init(caption: "ブラウザ以外からは、応答も読めます。", events:
                        [.text("note", "ブラウザの外では、CORSの確認がない", .failure)] + arrive(2, "処理が済む", "読める", .failure)),
                    .init(caption: "断るのは、APIの仕事です。", events: [
                        .text("title", "毎回確かめるAPIに送る"),
                        .together(sources.map { .link(from: $0, to: "check", .request) } + [
                            .text("check", "APIが確かめる\n\n利用者はだれか\n権限があるか\n別のサイトから\n送られていないか", .request),
                        ]),
                        .text("note", "どこから届いても、合わなければ断る", .response),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let sameOrigin: RegionDiagram = {
        // 行きと帰りの矢印を並べて描くための、矢印の両端。文字は表示しない
        let ends = [("page", CGFloat(26)), ("middle", 112), ("api", 190)].flatMap { name, y -> [BlockDiagram.Block] in
            [
                .init(id: "\(name)Left", text: "", x: 0.23, width: 0.02, y: y),
                .init(id: "\(name)Right", text: "", x: 0.725, width: 0.02, y: y),
            ]
        }
        return RegionDiagram(
            regions: [.init(title: "ブラウザ", x: 0, width: 1, y: 0, height: 62)],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "page", text: "", x: 0.03, width: 0.94, y: 26),
                    .init(id: "middle", text: "", x: 0.03, width: 0.94, y: 112),
                    .init(id: "middleNote", text: "", x: 0.03, width: 0.94, y: 142, style: .note, lines: 2),
                    .init(id: "api", text: "", x: 0.03, width: 0.94, y: 190),
                    .init(id: "files", text: "", x: 0.03, width: 0.42, y: 190),
                    .init(id: "proxiedAPI", text: "", x: 0.5, width: 0.47, y: 190),
                    .init(id: "result", text: "", x: 0.03, width: 0.94, y: 222, style: .note, lines: 2),
                ] + ends,
                steps: [
                    .init(caption: "開発中は、画面とAPIのポートが違います。", events: [
                        .text("page", "画面　http://localhost:5173"), .text("middle", "API　http://localhost:8080"),
                        .link(from: "pageLeft", to: "middleLeft", .request, label: "/api/orders"),
                        .link(from: "middleRight", to: "pageRight", .failure, label: "応答", isBlocked: true),
                        .text("middleNote", "ポートが違うので、別のオリジン\n→ 許可がないと、応答を読めない", .failure),
                    ], startsNewPage: true),
                    .init(caption: "画面を配るサーバーに、中継させます。", events: [
                        .text("page", "画面　http://localhost:5173"), .text("middle", "開発用のサーバー　http://localhost:5173"),
                        .text("api", "API　http://localhost:8080"),
                        .link(from: "pageLeft", to: "middleLeft", .request, label: "/api/orders"),
                        .link(from: "middleLeft", to: "apiLeft", .request, label: "/apiは中継する"),
                        .link(from: "apiRight", to: "middleRight", .response, label: "応答"),
                        .link(from: "middleRight", to: "pageRight", .response, label: "応答"),
                        .together([
                            .mark(["page", "middle"], .response),
                            .text("result", "ブラウザから見ると、同じオリジンとの通信\n→ CORSは要らない", .response),
                        ]),
                    ], startsNewPage: true),
                    .init(caption: "本番も、同じ形にできます。", events: [
                        .text("page", "画面　https://app.example.com"), .text("middle", "プロキシ　https://app.example.com"),
                        .text("files", "画面のファイル"), .text("proxiedAPI", "API　http://api:8080"),
                        .link(from: "pageLeft", to: "middleLeft", .request, label: "リクエスト"),
                        .together([
                            .link(from: "middleLeft", to: "apiLeft", .request, label: "/api/ 以外"),
                            .link(from: "middleRight", to: "apiRight", .request, label: "/api/"),
                        ]),
                        .link(from: "middleRight", to: "pageRight", .response, label: "応答"),
                        .together([
                            .mark(["page", "middle"], .response),
                            .text("result", "本番は、プロキシがパスで振り分ける\n→ 同じオリジンなので、CORSは要らない", .response),
                        ]),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let troubleshooting: BlockDiagram = {
        let checks = ["1 OPTIONSが\n200番台か", "2 OPTIONSの\n許可が合うか", "3 本体が\n200番台か", "4 本体の\n許可が正しいか"]
        func check(_ index: Int, note: [BlockDiagram.Event] = [], _ cause: String) -> [BlockDiagram.Event] {
            let link: BlockDiagram.Event = index == 0
                ? .link(from: "start", to: "check0", .request)
                : .link(from: "check\(index - 1)", to: "check\(index)", .response, label: "はい")
            return [
                .together((index == 0 ? [] : [.mark(["check\(index - 1)"], .response)]) + [link, .text("check\(index)", checks[index], .request)]),
            ] + note + [
                .together([.link(from: "check\(index)", to: "cause\(index)", .failure, label: "いいえ"), .text("cause\(index)", cause, .failure)]),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "CORSのエラーが出たら、上から順に確かめる", x: 0, width: 1, y: 0, style: .label),
                .init(id: "start", text: "開発者ツールの\nネットワークタブ", x: 0, width: 0.4, y: 26, lines: 2),
                .init(id: "skip", text: "", x: 0.54, width: 0.46, y: 26, style: .note, lines: 2),
            ] + checks.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 74 + CGFloat(index) * 82
                return [
                    .init(id: "check\(index)", text: "", x: 0, width: 0.4, y: y + 14, lines: 2),
                    .init(id: "cause\(index)", text: "", x: 0.54, width: 0.46, y: y, style: .note, lines: 4),
                ]
            },
            steps: [
                .init(caption: "OPTIONSが失敗なら、本体は送られません。", events:
                    check(
                        0, note: [.text("skip", "OPTIONSは許可の確認\nなければ、3から始める", .note)],
                        "401、404、301など\n本体は送られていない\nOPTIONSに未対応か、\n先に認証で断っている"
                    )),
                .init(caption: "次に、OPTIONSの応答の中身を見ます。", events:
                    check(1, "オリジン、メソッド、\nヘッダーのどれかが\n送る内容と違う\n本体は送られていない")),
                .init(caption: "本体が失敗なら、サーバーを先に調べます。", events:
                    check(2, "500、502なら、\n原因はサーバーの障害\n失敗の応答に許可がなく\nCORSのエラーに見える")),
                .init(caption: "最後に、本体の応答の許可を見ます。", events:
                    check(3, "処理は成功している\n許可のヘッダーが\nない、2つある、\n値が違うのどれか")),
            ]
        )
    }()
}
