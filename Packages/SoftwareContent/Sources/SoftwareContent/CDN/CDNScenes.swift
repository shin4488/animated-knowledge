import KnowledgeUI
import SwiftUI

/// CDN の記事に差し込むアニメーション。保存・キー・期限切れ・障害の動きと件数は、nginx 1.31 を2段に置いて確かめたもの
enum CDNScenes {
    static let all: [KnowledgeScene] = [
        distance.scene(id: "cdn-distance"),
        load.scene(id: "cdn-load"),
        request.scene(id: "cdn-request"),
        tier.scene(id: "cdn-tier"),
        directives.scene(id: "cdn-directives"),
        key.scene(id: "cdn-key"),
        leak.scene(id: "cdn-leak"),
        update.scene(id: "cdn-update"),
        purgeLoad.scene(id: "cdn-purge-load"),
        revalidate.scene(id: "cdn-revalidate"),
        originError.scene(id: "cdn-origin-error"),
        headers.scene(id: "cdn-headers"),
    ]

    /// 日本から HTTPS で新しく接続し、curl で5回計った中央値
    private static let distance: RoundTripDiagram = {
        let connect = DiagramTone.request.color, secure = DiagramTone.note.color, response = DiagramTone.response.color
        return RoundTripDiagram(
            user: "利用者\n日本",
            routes: [
                .init(
                    caption: "遠いと、1往復に約180ミリ秒かかります。",
                    title: "遠くのサーバーから直接", server: "サーバー\n米国東部", distance: 0.58,
                    periods: [
                        .init(milliseconds: 180, label: "180ミリ秒", color: connect, trips: [.init(name: "1往復目：接続する", color: connect)], motion: 2.4),
                        .init(milliseconds: 210, label: "210ミリ秒", color: secure, trips: [.init(name: "2往復目：暗号化の準備", color: secure)], motion: 2.8),
                        .init(milliseconds: 190, label: "190ミリ秒", color: response, trips: [.init(name: "3往復目：応答を受け取る", color: response)], motion: 2.5),
                    ],
                    result: "合計 580ミリ秒"
                ),
                .init(
                    caption: "近ければ、同じ3往復でもすぐに終わります。",
                    title: "応答を保存した、近くのCDNの拠点から", server: "拠点\n利用者の近く", distance: 0.16,
                    periods: [
                        .init(milliseconds: 28, color: response, trips: [.init(color: connect), .init(color: secure), .init(color: response)], motion: 1.2),
                    ],
                    note: "往復の回数は同じ\n1往復は約5ミリ秒\n残りは処理の時間", result: "合計 28ミリ秒"
                ),
            ],
            end: 600,
            axisLabel: "帯の長さは、接続を始めてからの時間"
        )
    }()

    /// 上下に並べた四角の間で、行きと帰りの矢印が重ならないよう、矢印の端にする見えない四角。`down` は下へ向かう矢印、`up` は上へ向かう矢印に使う
    private static func ports(_ name: String, y: CGFloat) -> [BlockDiagram.Block] {
        (0 ..< 3).flatMap { index -> [BlockDiagram.Block] in
            let x = Double(index) * 0.35
            return [
                .init(id: "\(name)\(index)-down", text: "", x: x + 0.05, width: 0.1, y: y, lines: 2),
                .init(id: "\(name)\(index)-up", text: "", x: x + 0.195, width: 0.1, y: y, lines: 2),
            ]
        }
    }

    private static func down(_ index: Int, from: String, to: String, _ label: String) -> BlockDiagram.Event {
        .link(from: "\(from)\(index)-down", to: "\(to)\(index)-down", .request, label: label)
    }

    private static func up(_ index: Int, from: String, to: String, _ label: String) -> BlockDiagram.Event {
        .link(from: "\(from)\(index)-up", to: "\(to)\(index)-up", .response, label: label)
    }

    private static let load: BlockDiagram = {
        let places = [("東京", 600), ("ロンドン", 300), ("米国", 100)]
        func each(_ event: (Int) -> [BlockDiagram.Event]) -> BlockDiagram.Event { .together(places.indices.flatMap(event)) }
        func title(_ condition: String) -> String { "\(condition)\n60秒の間に、同じページへ1,000件のリクエスト" }
        return BlockDiagram(
            blocks: [.init(id: "title", text: title("CDNがない場合"), x: 0, width: 1, y: 0, style: .label, lines: 2)]
                + places.indices.map { .init(id: "u\($0)", text: "\(places[$0].0)の利用者\n\(places[$0].1)件", x: Double($0) * 0.35, width: 0.3, y: 46, lines: 2) }
                + places.indices.map { .init(id: "e\($0)", text: "", x: Double($0) * 0.35, width: 0.3, y: 138, lines: 2) }
                + ports("u", y: 46) + ports("e", y: 138) + ports("origin", y: 230)
                + [
                    .init(id: "origin", text: "オリジン\n応答を作る元のサーバー", x: 0, width: 1, y: 230, lines: 2),
                    .init(id: "result", text: "", x: 0, width: 1, y: 280, style: .note),
                ],
            steps: [
                .init(caption: "CDNがなければ、すべて元のサーバーに届きます。", events: [
                    each { [down($0, from: "u", to: "origin", "\(places[$0].1)件")] },
                    .together([.text("result", "オリジンに、1,000件すべてが届く", .failure), .mark(["origin"], .failure)]),
                ]),
                .init(caption: "拠点は、最初の1件だけを取り寄せます。", events: [
                    .text("title", title("CDNがある場合")),
                ] + places.indices.map { .text("e\($0)", "拠点\n近くのサーバー") } + [
                    each { [down($0, from: "u", to: "e", "最初の1件")] },
                    each { [down($0, from: "e", to: "origin", "取り寄せる")] },
                    each { [up($0, from: "origin", to: "e", "応答"), .text("e\($0)", "拠点\n応答を保存", .response)] },
                    each { [up($0, from: "e", to: "u", "応答")] },
                    .text("result", "オリジンに届くのは、拠点ごとに1件", .note),
                ], startsNewPage: true),
                .init(caption: "残りは、拠点に保存した応答を返します。", events: [
                    each { [down($0, from: "u", to: "e", "残り\(places[$0].1 - 1)件")] },
                    each { [up($0, from: "e", to: "u", "応答"), .text("e\($0)", "拠点\n保存済みを返す", .response)] },
                    .text("result", "オリジンに届くのは、合計3件だけ", .response),
                ]),
            ]
        )
    }()

    private static let request = SequenceDiagram(
        participants: ["ブラウザ", "DNS\n接続先を答える", "拠点\n近くのサーバー", "オリジン\n元のサーバー"],
        steps: [
            .init(caption: "ブラウザは、近くの拠点につながります。", events: [
                .marker("前もって、サイトの名前をDNSでCDNに向けておく"),
                .message(from: 0, to: 1, "接続先は？", detail: "サイトの名前", tone: .request),
                .message(from: 1, to: 0, "IPアドレス", detail: "近くの拠点に\nつながる", tone: .response),
                .message(from: 0, to: 2, "接続する", detail: "オリジンではなく、拠点へ", tone: .request),
            ]),
            .init(caption: "拠点になければ、取り寄せて保存します。", events: [
                .marker("1回目のリクエスト"),
                .message(from: 0, to: 2, "GET /top", detail: "ページが欲しい", tone: .request),
                .note(at: 2, "保存した応答がない\n（ミス）", tone: .waiting),
                .message(from: 2, to: 3, "GET /top", detail: "取り寄せる", tone: .request),
                .message(from: 3, to: 2, "200 OK", detail: "ページ", tone: .response),
                .note(at: 2, "応答を保存する"),
                .message(from: 2, to: 0, "200 OK", detail: "取り寄せたページ", tone: .response),
            ], startsNewPage: true),
            .init(caption: "2回目からは、拠点だけで返せます。", events: [
                .marker("2回目（同じページ）"),
                .message(from: 0, to: 2, "GET /top", detail: "ページが欲しい", tone: .request),
                .note(at: 2, "保存した応答がある\n（ヒット）", tone: .response),
                .message(from: 2, to: 0, "200 OK", detail: "保存したページ", tone: .response),
                .note(at: 3, "何も届かない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let tier: BlockDiagram = {
        let places = ["東京の拠点", "ロンドンの拠点", "米国の拠点"]
        func store(_ index: Int) -> [BlockDiagram.Event] {
            [up(index, from: "mid", to: "e", "応答"), .text("e\(index)", "\(places[index])\n応答を保存", .response)]
        }
        return BlockDiagram(
            blocks: [.init(id: "title", text: "中間のキャッシュがない場合", x: 0, width: 1, y: 0, style: .label)]
                + places.indices.map { .init(id: "e\($0)", text: "\(places[$0])\n保存なし", x: Double($0) * 0.35, width: 0.3, y: 28, lines: 2) }
                + ports("e", y: 28) + ports("mid", y: 120) + ports("origin", y: 212)
                + [
                    .init(id: "mid", text: "", x: 0, width: 1, y: 120, lines: 2),
                    .init(id: "origin", text: "オリジン\n応答を作る元のサーバー", x: 0, width: 1, y: 212, lines: 2),
                    .init(id: "result", text: "", x: 0, width: 1, y: 262, style: .note, lines: 2),
                ],
            steps: [
                .init(caption: "拠点の数だけ、オリジンに届きます。", events: [
                    .together(places.indices.map { down($0, from: "e", to: "origin", "取り寄せる") }),
                    .text("result", "拠点どうしは、保存した応答を共有しない\n→ 同じページでも、オリジンに3件届く", .failure),
                ]),
                .init(caption: "通った場所のすべてに、応答を保存します。", events: [
                    .text("title", "中間のキャッシュがある場合"), .text("mid", "中間のキャッシュ\n保存なし"),
                    down(0, from: "e", to: "mid", "取り寄せる"),
                    down(0, from: "mid", to: "origin", "取り寄せる"),
                    .together([up(0, from: "origin", to: "mid", "応答"), .text("mid", "中間のキャッシュ\n応答を保存", .response)]),
                    .together(store(0)),
                ], startsNewPage: true),
                .init(caption: "ほかの拠点は、中間から受け取れます。", events: [
                    .together([1, 2].map { down($0, from: "e", to: "mid", "取り寄せる") }),
                    .together([1, 2].flatMap(store)),
                    .text("result", "中間に保存した応答を、すべての拠点が使う\n→ オリジンに届くのは1件だけ", .response),
                ]),
            ]
        )
    }()

    private static let directives: BlockDiagram = {
        struct Row {
            var key: String
            var cdn: (text: String, tone: DiagramTone)
            var browser: (text: String, tone: DiagramTone)
            var note: String
            var caption: String
        }
        let rows = [
            Row(
                key: "max-age=60", cdn: ("60秒\n使い回す", .response), browser: ("60秒\n使い回す", .response),
                note: "max-age：応答が作られてから、使える秒数", caption: "1つの指定が、CDNとブラウザの両方に効きます。"
            ),
            Row(
                key: "max-age=0,\ns-maxage=300", cdn: ("300秒\n使い回す", .response), browser: ("毎回CDNに\n確認する", .note),
                note: "s-maxage：CDNなど共有の保存先で、max-ageより優先", caption: "CDNとブラウザの秒数を、別々に決められます。"
            ),
            Row(
                key: "private", cdn: ("保存しない", .waiting), browser: ("保存できる", .response),
                note: "private：その利用者のブラウザだけが保存できる", caption: "利用者ごとに違う応答に付けます。"
            ),
            Row(
                key: "no-store", cdn: ("保存しない", .waiting), browser: ("保存しない", .waiting),
                note: "no-store：どこにも保存させない", caption: "応答をどこにも残したくないときに付けます。"
            ),
        ]
        return BlockDiagram(
            blocks: [
                .init(id: "keyHead", text: "元のサーバーの指定\nCache-Control", x: 0, width: 0.4, y: 0, style: .label, lines: 2),
                .init(id: "cdnHead", text: "CDNの\n拠点", x: 0.51, width: 0.21, y: 0, style: .label, lines: 2),
                .init(id: "browserHead", text: "利用者の\nブラウザ", x: 0.79, width: 0.21, y: 0, style: .label, lines: 2),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 46 + CGFloat(index) * 82
                return [
                    .init(id: "key\(index)", text: rows[index].key, x: 0, width: 0.4, y: y, lines: 2),
                    .init(id: "cdn\(index)", text: " ", x: 0.51, width: 0.21, y: y, lines: 2),
                    .init(id: "browser\(index)", text: " ", x: 0.79, width: 0.21, y: y, lines: 2),
                    .init(id: "note\(index)", text: "", x: 0, width: 1, y: y + 43, style: .note),
                ]
            },
            steps: rows.indices.map { index in
                let row = rows[index]
                return .init(caption: row.caption, events: [
                    .mark(["key\(index)"], .request),
                    .text("note\(index)", row.note),
                    .together([.link(from: "key\(index)", to: "cdn\(index)", .request, label: "応答"), .text("cdn\(index)", row.cdn.text, row.cdn.tone)]),
                    .together([.link(from: "cdn\(index)", to: "browser\(index)", .request), .text("browser\(index)", row.browser.text, row.browser.tone)]),
                ])
            }
        )
    }()

    private static let key: BlockDiagram = {
        let urls = ["/?lang=ja&utm=a", "/?lang=ja&utm=b", "/?lang=en&utm=c"]
        let legend = "lang：言語。ページの内容が変わる\nutm：どの広告から来たか。内容は変わらない"
        func page(
            _ policy: String, keys: [String], results: [(String, DiagramTone)], note: String, tone: DiagramTone, caption: String, isFirst: Bool = false
        ) -> BlockDiagram.Step {
            .init(
                caption: caption,
                events: [.text("policy", policy)] + (isFirst ? [.text("legend", legend, .note)] : [.text("legend", legend)])
                    + urls.indices.flatMap { index -> [BlockDiagram.Event] in
                        [
                            .together([.link(from: "u\(index)", to: "k\(index)", .request), .text("k\(index)", keys[index], .request)]),
                            .text("r\(index)", results[index].0, results[index].1),
                        ]
                    } + [.text("result", note, tone)],
                startsNewPage: true
            )
        }
        return BlockDiagram(
            blocks: [
                .init(id: "policy", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "urlHead", text: "リクエスト", x: 0, width: 0.335, y: 26, style: .label, lines: 2),
                .init(id: "keyHead", text: "キャッシュキー\n同じなら同じ応答", x: 0.395, width: 0.335, y: 26, style: .label, lines: 2),
                .init(id: "resultHead", text: "拠点の動き", x: 0.755, width: 0.245, y: 26, style: .label, lines: 2),
                .init(id: "legend", text: "", x: 0, width: 1, y: 218, style: .note, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 264, style: .note),
            ] + urls.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 70 + CGFloat(index) * 48
                return [
                    .init(id: "u\(index)", text: urls[index], x: 0, width: 0.335, y: y, lines: 2),
                    .init(id: "k\(index)", text: " ", x: 0.395, width: 0.335, y: y, lines: 2),
                    .init(id: "r\(index)", text: "", x: 0.755, width: 0.245, y: y, lines: 2),
                ]
            },
            steps: [
                page(
                    "クエリ文字列（?より後）を、すべてキーに入れる場合", keys: urls,
                    results: [("保存なし\n日本語を取得", .waiting), ("保存なし\n日本語を取得", .note), ("保存なし\n英語を取得", .waiting)],
                    note: "同じ日本語のページを、2回取り寄せてしまう", tone: .note,
                    caption: "utmまで入れると、使い回せなくなります。", isFirst: true
                ),
                page(
                    "クエリ文字列を、キーに入れない場合", keys: ["/", "/", "/"],
                    results: [("保存なし\n日本語を取得", .waiting), ("保存あり\n日本語を返す", .response), ("保存あり\n日本語を返す", .failure)],
                    note: "英語の利用者に、日本語のページが返る", tone: .failure,
                    caption: "langまで外すと、違う内容が返ります。"
                ),
                page(
                    "内容を変える lang だけを、キーに入れる場合", keys: ["/?lang=ja", "/?lang=ja", "/?lang=en"],
                    results: [("保存なし\n日本語を取得", .waiting), ("保存あり\n日本語を返す", .response), ("保存なし\n英語を取得", .waiting)],
                    note: "内容が同じときだけ、保存した応答を返す", tone: .response,
                    caption: "内容を変える値だけを、キーに入れます。"
                ),
            ]
        )
    }()

    private static let leak = SequenceDiagram(
        participants: ["利用者A", "利用者B", "拠点\n応答を保存する", "オリジン\n元のサーバー"],
        steps: [
            .init(caption: "拠点に、利用者Aの注文が保存されます。", events: [
                .marker("指定のない応答も、保存する設定の場合"),
                .message(from: 0, to: 2, "GET /orders", detail: "注文を見たい\nCookie: A（Aと分かる）", tone: .request),
                .message(from: 2, to: 3, "/orders", detail: "Cookie: A", tone: .request),
                .message(from: 3, to: 2, "Aの注文", detail: "指定なし", tone: .response),
                .note(at: 2, "/orders の応答として\nAの注文を保存", tone: .failure),
                .message(from: 2, to: 0, "Aの注文", tone: .response),
            ]),
            .init(caption: "保存したAの注文が、利用者Bに返ります。", events: [
                .marker("続けて、利用者Bが開く"),
                .message(from: 1, to: 2, "/orders", detail: "Cookie: B\n（Bと分かる）", tone: .request),
                .note(at: 2, "Cookieの違いは見ない\n同じ /orders の保存がある", tone: .failure),
                .message(from: 2, to: 1, "Aの注文", tone: .failure),
                .note(at: 1, "他人の注文が見える", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "no-storeを付ければ、保存されません。", events: [
                .marker("オリジンが no-store を付ける場合"),
                .message(from: 0, to: 2, "GET /orders", detail: "Cookie: A", tone: .request),
                .message(from: 2, to: 3, "/orders", detail: "Cookie: A", tone: .request),
                .message(from: 3, to: 2, "Aの注文", detail: "no-store\n（保存禁止）", tone: .response),
                .note(at: 2, "保存しない", tone: .response),
                .message(from: 2, to: 0, "Aの注文", tone: .response),
            ], startsNewPage: true),
            .init(caption: "Bのリクエストも、オリジンまで届きます。", events: [
                .marker("続けて、利用者Bが開く"),
                .message(from: 1, to: 2, "/orders", detail: "Cookie: B", tone: .request),
                .note(at: 2, "保存した応答がない", tone: .waiting),
                .message(from: 2, to: 3, "/orders", detail: "Cookie: B", tone: .request),
                .message(from: 3, to: 2, "Bの注文", detail: "no-store", tone: .response),
                .message(from: 2, to: 1, "Bの注文", tone: .response),
                .note(at: 1, "自分の注文が見える", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let update = BlockDiagram(
        blocks: [
            .init(id: "title", text: "CDNにもブラウザにも、60分使わせる\nmax-age=3600", x: 0, width: 1, y: 0, style: .label, lines: 2),
            .init(id: "time", text: "0分：応答を保存", x: 0.1, width: 0.8, y: 46),
            .init(id: "originName", text: "オリジン\n元のサーバー", x: 0, width: 0.25, y: 80, style: .label, lines: 2),
            .init(id: "edgeName", text: "拠点\nCDNの保存", x: 0.375, width: 0.25, y: 80, style: .label, lines: 2),
            .init(id: "browserName", text: "ブラウザ\n利用者の保存", x: 0.75, width: 0.25, y: 80, style: .label, lines: 2),
            .init(id: "origin", text: "古い内容", x: 0, width: 0.25, y: 124, lines: 2),
            .init(id: "edge", text: " ", x: 0.375, width: 0.25, y: 124, lines: 2),
            .init(id: "browser", text: " ", x: 0.75, width: 0.25, y: 124, lines: 2),
            // 確認と応答の矢印が重ならないよう、矢印の端にする見えない四角
            .init(id: "edge-in", text: "", x: 0.375, width: 0.25, y: 121),
            .init(id: "edge-out", text: "", x: 0.375, width: 0.25, y: 147),
            .init(id: "browser-out", text: "", x: 0.75, width: 0.25, y: 121),
            .init(id: "browser-in", text: "", x: 0.75, width: 0.25, y: 147),
            .init(id: "edgeNote", text: "", x: 0.31, width: 0.36, y: 170, style: .note, lines: 2),
            .init(id: "browserNote", text: "", x: 0.7, width: 0.3, y: 170, style: .note, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 218, style: .note),
        ],
        steps: [
            .init(caption: "拠点とブラウザの両方に、保存されます。", events: [
                .together([.link(from: "origin", to: "edge", .request, label: "応答"), .text("edge", "古い内容", .request)]),
                .together([.link(from: "edge", to: "browser", .request, label: "応答"), .text("browser", "古い内容", .request)]),
                .text("browserNote", "60分は\n確認せずに使う"),
            ]),
            .init(caption: "CDNから削除しても、ブラウザには残ります。", events: [
                .text("edge", "古い内容"), .text("browser", "古い内容"),
                .text("time", "10分後：内容を更新し、CDNの保存を削除", .note),
                .text("origin", "新しい内容", .response),
                .together([.text("edge", "削除", .waiting), .text("edgeNote", "次に聞かれたら\n取り寄せ直す")]),
                .text("browser", "古い内容", .failure),
                .text("browserNote", "拠点に\n聞きに行かない", .failure),
                .text("result", "あと50分、古い内容が表示される", .failure),
            ], startsNewPage: true),
            .init(caption: "毎回確認させれば、すぐに変わります。", events: [
                .text("title", "CDNには60分、ブラウザには毎回確認させる\nmax-age=0, s-maxage=3600"),
                .text("edge", "古い内容"), .text("browser", "古い内容"),
                .text("time", "10分後：内容を更新し、CDNの保存を削除", .note),
                .text("origin", "新しい内容", .response),
                .together([.text("edge", "削除", .waiting), .text("edgeNote", "次に聞かれたら\n取り寄せ直す")]),
                .together([.link(from: "browser-out", to: "edge-in", .request, label: "確認"), .text("browserNote", "毎回\n拠点に確認する")]),
                .together([
                    .link(from: "origin", to: "edge", .response, label: "応答"), .text("edge", "新しい内容", .response),
                    .text("edgeNote", "取り寄せて\nまた60分使う", .response),
                ]),
                .together([.link(from: "edge-out", to: "browser-in", .response, label: "応答"), .text("browser", "新しい内容", .response)]),
                .text("result", "次に開いたときに、新しい内容が表示される", .response),
            ], startsNewPage: true),
        ]
    )

    /// 1,000ページ（人気は順位に反比例）へ毎秒200件を送り、期限60秒の nginx からオリジンに届いた件数を1秒ごとに数えた結果
    private static let purgeLoad = OriginLoadChart(
        heading: "オリジン（元のサーバー）に届いた件数の実測、1秒ごと\n利用者からは1,000ページに毎秒200件、保存は60秒",
        series: [
            .init(title: "拠点の保存を、すべて削除", counts: [
                20, 21, 26, 19, 15, 20, 15, 16, 19, 15, 20, 14, 19, 17, 13,
                114, 69, 64, 46, 46, 49, 25, 38, 32, 27, 21, 23, 18, 13, 18, 17, 17, 11, 15, 17, 10, 12, 11, 18, 8,
            ], tone: .failure),
            .init(title: "変えた1ページだけを削除", counts: [
                18, 23, 24, 19, 16, 18, 15, 17, 18, 19, 17, 12, 23, 12, 20,
                16, 14, 12, 12, 18, 10, 13, 14, 12, 11, 8, 11, 7, 4, 9, 13, 12, 9, 8, 8, 11, 4, 11, 10, 8,
            ], tone: .response),
        ],
        secondsBefore: 15,
        steps: [
            .init(
                caption: "ふだんは、ほとんどを拠点が返しています。", series: 0, until: 15, motion: 1.6,
                note: "毎秒200件のうち\n届くのは18件ほど\n残りは拠点が返す"
            ),
            .init(
                caption: "すべてを削除すると、オリジンに集中します。", series: 0, until: 40, motion: 2.5,
                note: "直後は114件（ふだんの約6倍）\nどのページも保存がなく\nページごとに取り寄せる"
            ),
            .init(
                caption: "1ページだけの削除なら、増えません。", series: 1, until: 40, motion: 3,
                note: "ふだんから増えない\nほかのページは、拠点に残っている"
            ),
        ]
    )

    /// 応答に200ミリ秒かかるオリジンで計った結果
    private static let revalidate = SequenceDiagram(
        participants: ["利用者", "拠点\n応答を保存する", "オリジン\n元のサーバー"],
        steps: [
            .init(caption: "取り寄せが終わるまで、利用者が待ちます。", events: [
                .marker("max-age=60 だけ：60秒が過ぎた後"),
                .message(from: 0, to: 1, "GET /top", detail: "ページが欲しい", tone: .request),
                .note(at: 1, "期限切れなので\nそのまま返せない", tone: .waiting),
                .message(from: 1, to: 2, "GET /top", detail: "取り寄せ直す", tone: .request),
                .note(at: 2, "200ミリ秒かけて作る"),
                .message(from: 2, to: 1, "200 OK", detail: "新しい応答", tone: .response),
                .message(from: 1, to: 0, "200 OK", detail: "新しい応答", tone: .response),
                .note(at: 0, "209ミリ秒待った", tone: .failure),
            ]),
            .init(caption: "期限切れの応答を、先に返します。", events: [
                .marker("stale-while-revalidate も付けた場合"),
                .message(from: 0, to: 1, "GET /top", detail: "ページが欲しい", tone: .request),
                .note(at: 1, "期限切れでも\n先に返してよい", tone: .response),
                .message(from: 1, to: 0, "200 OK", detail: "期限切れの応答", tone: .response),
                .note(at: 0, "待たずに返ってきた", tone: .response),
            ], startsNewPage: true),
            .init(caption: "保存が終われば、新しい応答が返ります。", events: [
                .marker("利用者を待たせずに、裏で取り寄せる"),
                .message(from: 1, to: 2, "GET /top", detail: "取り寄せ直す", tone: .request),
                .message(from: 2, to: 1, "200 OK", detail: "新しい応答", tone: .response),
                .note(at: 1, "新しい応答を保存"),
                .marker("次のリクエスト"),
                .message(from: 0, to: 1, "GET /top", detail: "ページが欲しい", tone: .request),
                .message(from: 1, to: 0, "200 OK", detail: "新しい応答", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let originError = SequenceDiagram(
        participants: ["利用者", "拠点\n応答を保存する", "オリジン\n元のサーバー"],
        steps: [
            .init(caption: "期限切れの応答で、代わりに答えられます。", events: [
                .marker("オリジンの障害中：期限切れの応答が残っている"),
                .message(from: 0, to: 1, "GET /top", detail: "ページが欲しい", tone: .request),
                .message(from: 1, to: 2, "GET /top", detail: "取り寄せ直す", tone: .request),
                .note(at: 2, "障害が起きている", tone: .failure),
                .message(from: 2, to: 1, "500", detail: "サーバーのエラー", tone: .failure),
                .note(at: 1, "stale-if-error の指定がある\n→ 期限切れの応答を使う"),
                .message(from: 1, to: 0, "200 OK", detail: "期限切れの応答", tone: .response),
                .note(at: 0, "ページが表示される", tone: .response),
            ]),
            .init(caption: "保存がなければ、エラーがそのまま届きます。", events: [
                .marker("オリジンの障害中：一度も保存していない"),
                .message(from: 0, to: 1, "GET /new", detail: "ページが欲しい", tone: .request),
                .message(from: 1, to: 2, "GET /new", detail: "取り寄せる", tone: .request),
                .note(at: 2, "障害が起きている", tone: .failure),
                .message(from: 2, to: 1, "500", detail: "サーバーのエラー", tone: .failure),
                .note(at: 1, "代わりに返す応答がない", tone: .failure),
                .message(from: 1, to: 0, "500", detail: "サーバーのエラー", tone: .failure),
                .note(at: 0, "エラーが表示される", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let headers = MessageDiagram(
        messages: [
            .init(title: "応答ヘッダー：保存した応答を返したとき", parts: [
                .init(name: "保存の指定", lines: ["cache-control: s-maxage=300"], color: DiagramTone.request.color, note: "拠点は、300秒まで使ってよい"),
                .init(name: "経過した秒数", lines: ["age: 120"], color: DiagramTone.note.color, note: "オリジンでの作成・確認から120秒 → 保存されていた"),
                .init(
                    name: "CDN名と処理の結果", lines: ["cache-status: ExampleCDN;", "  hit; ttl=180"], color: DiagramTone.response.color,
                    note: "hit：保存した応答を返した　ttl：残り180秒"
                ),
            ]),
            .init(title: "応答ヘッダー：オリジンから取り寄せたとき", parts: [
                .init(
                    name: "CDN名と処理の結果", lines: ["cache-status: ExampleCDN;", "  fwd=uri-miss; stored"], color: DiagramTone.waiting.color,
                    note: "fwd=uri-miss：保存がなく転送　stored：今回保存した"
                ),
            ]),
        ],
        steps: [
            .init(caption: "オリジンが、保存できる秒数を指定します。", message: 0, parts: [0]),
            .init(caption: "Ageは期限まで増え、取り寄せ直すと0に戻ります。", message: 0, parts: [1]),
            .init(caption: "Cache-Statusは、キャッシュが書く結果です。", message: 0, parts: [2]),
            .init(caption: "fwdは、オリジンへ転送した理由です。", message: 1, parts: [0]),
        ]
    )
}
