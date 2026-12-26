import KnowledgeUI
import SwiftUI

/// CSRF の記事に差し込むアニメーション。リクエストが届くか、Cookie が付くかは、Chrome 159 で確かめたもの
enum CSRFScenes {
    static let all: [KnowledgeScene] = [
        flow.scene(id: "csrf-flow"),
        conditions.scene(id: "csrf-conditions"),
        cors.scene(id: "csrf-cors"),
        contentType.scene(id: "csrf-content-type"),
        sameSiteGaps.scene(id: "csrf-same-site-gaps"),
        token.scene(id: "csrf-token"),
        fetchSite.scene(id: "csrf-fetch-site"),
        authorization.scene(id: "csrf-authorization"),
        staleToken.scene(id: "csrf-stale-token"),
        review.scene(id: "csrf-review"),
    ]

    private static let flow = SequenceDiagram(
        participants: ["別サイト", "ブラウザ", "アプリ"],
        steps: [
            .init(caption: "利用者がログインすると、ブラウザがCookieを保存します。この例は、別サイトからでも付く設定（SameSite=None）です。", events: [
                .message(from: 1, to: 2, "ログイン", tone: .request),
                .message(from: 2, to: 1, "Set-Cookie", tone: .response),
            ]),
            .init(caption: "ログインしたまま、別のサイトを開きます。そのページには、開いただけでアプリへ送信するフォームがあります。", events: [
                .message(from: 1, to: 0, "ページを開く", tone: .request),
                .message(from: 0, to: 1, "自動で送るフォーム", tone: .failure),
            ]),
            .init(caption: "ブラウザは、アプリのCookieを付けて送ります。アプリには本人の操作と同じに見え、メールアドレスが変わります。", events: [
                .message(from: 1, to: 2, "POST /email", detail: "Cookieあり", tone: .failure),
                .note(at: 2, "アドレスを変更", tone: .failure),
            ]),
        ]
    )

    private static let conditions: BlockDiagram = {
        let rows = [
            (condition: "Cookieだけで本人とみなす", broken: "Cookieが付かない", defense: "SameSite"),
            (condition: "別サイトから送れる形で動く", broken: "JSON形式だけで動く", defense: "Content-Typeの確認"),
            (condition: "送り元を確かめない", broken: "送り元を確かめる", defense: "トークン、ヘッダー"),
        ]
        return BlockDiagram(
            blocks: rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(index) * 36
                return [
                    .init(id: "condition\(index)", text: rows[index].condition, x: 0, width: 0.56, y: y),
                    .init(id: "defense\(index)", text: "", x: 0.6, width: 0.4, y: y, style: .label),
                ]
            } + [
                .init(id: "conditionHead", text: "条件", x: 0, width: 0.56, y: 0, style: .label),
                .init(id: "defenseHead", text: "", x: 0.6, width: 0.4, y: 0, style: .label),
                .init(id: "result", text: "", x: 0, width: 0.56, y: 172),
            ],
            steps: [
                .init(caption: "3つの条件がそろうと、攻撃が成立します。Cookieだけで本人とみなし、別サイトから送れる形で動き、送り元を確かめない処理です。", events: [
                    .mark(["condition0"], .failure),
                    .mark(["condition1"], .failure),
                    .mark(["condition2"], .failure),
                    .link(from: "condition2", to: "result", .failure),
                    .text("result", "攻撃が成立する"),
                    .mark(["result"], .failure),
                ], secondsPerEvent: 0.6),
                .init(caption: "どれか1つを崩せば防げます。主な対策は、送り元を確かめることです。ほかの2つは、漏れに備えて重ねます。", events: [
                    .text("defenseHead", "崩す方法"),
                    .mark(["condition0", "condition1", "condition2"], .failure),
                ] + [2, 0, 1].flatMap { index -> [BlockDiagram.Event] in
                    [
                        .text("defense\(index)", rows[index].defense), .text("condition\(index)", rows[index].broken),
                        .mark(["condition\(index)", "defense\(index)"], .response),
                    ]
                } + [
                    .text("result", "成立しない"),
                    .mark(["result"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.4),
            ]
        )
    }()

    private static let cors = SequenceDiagram(
        participants: ["別サイトの\nページ", "ブラウザ", "アプリ"],
        steps: [
            .init(caption: "別サイトのJavaScriptが、フォームと同じ形式のPOSTを送ります。ブラウザは、許可を確かめずに、Cookieを付けて送ります。", events: [
                .message(from: 0, to: 1, "fetch", detail: "フォーム形式", tone: .failure),
                .message(from: 1, to: 2, "POST /email", detail: "Cookieあり", tone: .failure),
                .note(at: 2, "アドレスを変更", tone: .failure),
            ]),
            .init(caption: "アプリはCORSの許可を返さないので、ページは応答を読めません。止まるのは読み取りだけで、変更は終わっています。", events: [
                .message(from: 2, to: 1, "200", detail: "許可なし", tone: .response),
                .message(from: 1, to: 0, "応答", tone: .response, isLost: true),
            ]),
            .init(caption: "JSONのPOSTは、フォームでは送れない形式です。ブラウザが先にOPTIONSで許可を確かめ、許可がなければPOSTを送りません。", events: [
                .message(from: 0, to: 1, "fetch", detail: "JSON", tone: .failure),
                .message(from: 1, to: 2, "OPTIONS", tone: .request),
                .message(from: 2, to: 1, "許可なし", tone: .response),
                .note(at: 1, "POSTを送らない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let contentType: BlockDiagram = {
        let rows = ["フォーム", "text/plain", "JSON"]
        let columns = ["届くか", "型を見ない", "型を見る"]
        func fill(_ row: Int, _ cells: [(String, DiagramTone)]) -> [BlockDiagram.Event] {
            [.mark(["row\(row)"], .request)] + cells.indices.flatMap { column -> [BlockDiagram.Event] in
                [.text("cell\(row)-\(column)", cells[column].0), .mark(["cell\(row)-\(column)"], cells[column].1)]
            }
        }
        return BlockDiagram(
            blocks: [.init(id: "head", text: "別サイトのPOST", x: 0, width: 0.31, y: 0, style: .label)]
                + columns.indices.map { .init(id: "head\($0)", text: columns[$0], x: 0.34 + Double($0) * 0.225, width: 0.21, y: 0, style: .label) }
                + rows.indices.flatMap { row -> [BlockDiagram.Block] in
                    let y = 28 + CGFloat(row) * 38
                    return [.init(id: "row\(row)", text: rows[row], x: 0, width: 0.31, y: y)]
                        + columns.indices.map { .init(id: "cell\(row)-\($0)", text: " ", x: 0.34 + Double($0) * 0.225, width: 0.21, y: y) }
                },
            steps: [
                .init(caption: "JSONを受け取るAPIに、別サイトから3つの形式で送ります。フォーム形式は届きますが、JSONとして読めず、エラーになります。", events: fill(0, [
                    ("届く", .note), ("エラー", .response), ("415", .response),
                ]), secondsPerEvent: 0.35),
                .init(caption: "ただの文字を示すtext/plainも、許可を確かめずに届きます。本文がJSONの形なら、型を見ないアプリは、そのまま処理します。", events: fill(1, [
                    ("届く", .note), ("処理する", .failure), ("415", .response),
                ]), secondsPerEvent: 0.35),
                .init(caption: "JSONの型を付けると、ブラウザが止めます。型を見て、JSON以外を415で断れば、どの形式でも処理されません。", events: fill(2, [
                    ("届かない", .response), ("ー", .waiting), ("ー", .waiting),
                ]), secondsPerEvent: 0.35),
            ]
        )
    }()

    private static let sameSiteGaps = RegionDiagram(
        regions: [.init(title: "example.com（同じサイト）", x: 0.42, width: 0.58, y: 0, height: 164)],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "other", text: "別サイト", x: 0, width: 0.26, y: 126),
                .init(id: "blog", text: "blog", x: 0.48, width: 0.46, y: 32),
                .init(id: "shop", text: "shop", x: 0.48, width: 0.46, y: 126),
                .init(id: "request", text: "", x: 0, width: 1, y: 180),
                .init(id: "result", text: "", x: 0, width: 1, y: 208, style: .label),
            ],
            steps: [
                .init(caption: "GETで更新する処理は、リンクから動きます。Laxは、別サイトのリンクにもCookieを付けるため、開いただけで退会になります。", events: [
                    .link(from: "other", to: "shop", .failure),
                    .text("request", "GET /unsubscribe  Laxが付く"),
                    .mark(["request"], .failure),
                    .text("result", "退会する"),
                    .mark(["result", "shop"], .failure),
                ], secondsPerEvent: 0.6),
                .init(caption: "サブドメインは、同じサイトです。blogに入ったスクリプトがshopへ送ると、最も厳しいStrictでもCookieが付きます。", events: [
                    .mark(["blog"], .failure),
                    .link(from: "blog", to: "shop", .failure),
                    .text("request", "POST /email  Strictも付く"),
                    .mark(["request"], .failure),
                    .text("result", "アドレスが変わる"),
                    .mark(["result", "shop"], .failure),
                ], startsNewPage: true, secondsPerEvent: 0.6),
                .init(caption: "SameSiteを書いていないCookieは、FirefoxとSafariでは、別サイトのPOSTに付きます。Chromeでも、保存から2分間は付きます。", events: [
                    .link(from: "other", to: "shop", .failure),
                    .text("request", "POST /email  書かないと付く"),
                    .mark(["request"], .failure),
                    .text("result", "アドレスが変わる"),
                    .mark(["result", "shop"], .failure),
                ], startsNewPage: true, secondsPerEvent: 0.6),
            ]
        )
    )

    private static let token = SequenceDiagram(
        participants: ["別サイト", "ブラウザ", "アプリ"],
        steps: [
            .init(caption: "アプリは、フォームに推測できない値（CSRFトークン）を入れて返し、同じ値を利用者ごとの記録（セッション）に保存します。", events: [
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

    private static let fetchSite: BlockDiagram = {
        let rows = [
            ("アプリの画面", "same-origin"), ("サブドメイン", "same-site"), ("別サイト", "cross-site"), ("古いブラウザ", "（なし）"),
        ]
        func show(_ row: Int, _ result: String, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            [
                .link(from: "source\(row)", to: "value\(row)", .request), .text("value\(row)", rows[row].1),
                .link(from: "value\(row)", to: "result\(row)", tone), .text("result\(row)", result), .mark(["result\(row)"], tone),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "sourceHead", text: "送り元", x: 0, width: 0.3, y: 0, style: .label),
                .init(id: "valueHead", text: "Sec-Fetch-Site", x: 0.36, width: 0.31, y: 0, style: .label),
                .init(id: "resultHead", text: "アプリ", x: 0.73, width: 0.27, y: 0, style: .label),
            ] + rows.indices.flatMap { row -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(row) * 40
                return [
                    .init(id: "source\(row)", text: rows[row].0, x: 0, width: 0.3, y: y),
                    .init(id: "value\(row)", text: " ", x: 0.36, width: 0.31, y: y),
                    .init(id: "result\(row)", text: " ", x: 0.73, width: 0.27, y: y),
                ]
            },
            steps: [
                .init(caption: "ブラウザは、送り元との関係をSec-Fetch-Siteで伝えます。アプリの画面からの更新だけを受け付けます。", events: show(0, "受け付ける", .response), secondsPerEvent: 0.5),
                .init(caption: "サブドメインと別サイトからの更新は、断ります。ページのJavaScriptからは、このヘッダーを書き換えられません。", events: show(1, "断る", .failure) + show(2, "断る", .failure), secondsPerEvent: 0.35),
                .init(caption: "ヘッダーがなければ、Originを自分のオリジンと比べます。どちらもなければ、断ります。", events: show(3, "Originを見る", .note), secondsPerEvent: 0.5),
            ]
        )
    }()

    private static let authorization: MessageDiagram = {
        let plain = Color.gray, bad = DiagramTone.failure.color, good = DiagramTone.response.color
        return MessageDiagram(
            messages: [
                .init(title: "別サイトのフォーム → Cookieで確かめるアプリ", parts: [
                    .init(name: "", lines: ["POST /email"], color: plain),
                    .init(name: "自動で付く", lines: ["Cookie: session=k3v9"], color: bad),
                ]),
                .init(title: "別サイトのフォーム → トークンで確かめるAPI", parts: [
                    .init(name: "", lines: ["POST /api/email"], color: plain),
                    .init(name: "付かない", lines: ["（Authorizationなし）"], color: good),
                ]),
                .init(title: "自分のJavaScript → トークンで確かめるAPI", parts: [
                    .init(name: "", lines: ["POST /api/email"], color: plain),
                    .init(name: "コードで付ける", lines: ["Authorization: Bearer 7Qd…"], color: DiagramTone.request.color),
                ]),
            ],
            steps: [
                .init(caption: "Cookieは、別サイトのフォームから送ったリクエストにも、ブラウザが付けます。送り元の確認が要ります。", message: 0, parts: [0, 1]),
                .init(caption: "本人を示すトークンは、Authorizationヘッダーに自動では付きません。APIは、ログインしていないと判断して断ります。", message: 1, parts: [0, 1]),
                .init(caption: "付けられるのは、トークンを持つ自分のコードだけです。このAPIでは、CSRFの確認は要りません。", message: 2, parts: [0, 1]),
            ]
        )
    }()

    private static let staleToken: TimelineDiagram = {
        let form = DiagramTone.request.color, valid = DiagramTone.response.color
        return TimelineDiagram(
            groups: [
                .init(title: "古い画面から送る", lanes: [
                    .init(name: "有効な値", segments: [
                        .init(start: 0, end: 20, label: "9f2c", color: valid), .init(start: 20, end: 60, label: "71ab", color: valid),
                    ]),
                    .init(name: "タブB", segments: [.init(start: 7, end: 20, label: "ログイン", color: DiagramTone.note.color)]),
                    .init(name: "タブA", segments: [
                        .init(start: 0, end: 44, label: "9f2cのフォーム", color: form),
                        .init(start: 44, end: 52, color: DiagramTone.failure.color, style: .lost),
                    ]),
                ], result: "403"),
                .init(title: "画面を開き直して送る", lanes: [
                    .init(name: "有効な値", segments: [.init(start: 0, end: 60, label: "71ab", color: valid)]),
                    .init(name: "タブA", segments: [
                        .init(start: 0, end: 44, label: "71abのフォーム", color: form), .init(start: 44, end: 52, label: "送信", color: valid),
                    ]),
                ], result: "受け付ける"),
            ],
            steps: [
                .init(caption: "タブAで、トークン9f2cの入ったフォームを開いています。その間に、タブBでログインし直すと、有効な値が71abに変わります。", group: 0, until: 32, motion: 2.4),
                .init(caption: "タブAのフォームには、古い9f2cが残っています。送ると、本人の操作なのに403になります。", group: 0, until: 60, motion: 2),
                .init(caption: "画面を開き直すと、新しい値が入り、受け付けられます。403の画面で、開き直すことを案内し、入力した内容を残します。", group: 1, until: 60, motion: 2.6),
            ],
            end: 60,
            axisLabel: "時間"
        )
    }()

    private static let review: MessageDiagram = {
        let plain = Color.gray, bad = DiagramTone.failure.color, good = DiagramTone.response.color
        return MessageDiagram(
            messages: [
                .init(title: "URLの一覧", parts: [
                    .init(name: "読むだけ", lines: ["GET  /orders"], color: plain),
                    .init(name: "GETで更新", lines: ["GET  /unsubscribe"], color: bad),
                    .init(name: "確認あり", lines: ["POST /email"], color: good),
                    .init(name: "確認を外した", lines: ["POST /api/email"], color: bad),
                    .init(name: "署名を確認", lines: ["POST /webhook/payment"], color: good),
                ]),
            ],
            steps: [
                .init(caption: "1つ目は、GETで更新する処理です。フレームワークの対策は、GETを確かめません。POSTに変えます。", message: 0, parts: [0, 1]),
                .init(caption: "2つ目は、フレームワークの確認を外した処理です。Cookieでログインを確かめているなら、確認を戻します。", message: 0, parts: [2, 3]),
                .init(caption: "外部のサービスが呼ぶWebhookは、ブラウザから届きません。確認を外し、代わりに署名を確かめます。", message: 0, parts: [4]),
            ]
        )
    }()
}
