import KnowledgeUI
import SwiftUI

/// Cookie の記事に差し込むアニメーション。保存と送信の結果は、Chrome 159 で確かめたもの
enum CookieScenes {
    static let all: [KnowledgeScene] = [
        judgments.scene(id: "cookie-judgments"),
        destination.scene(id: "cookie-destination"),
        siteAndOrigin.scene(id: "cookie-site-origin"),
        sameSite.scene(id: "cookie-same-site"),
        returnFromPayment.scene(id: "cookie-return"),
        rejection.scene(id: "cookie-rejection"),
        prefix.scene(id: "cookie-prefix"),
        expiry.scene(id: "cookie-expiry"),
        deletion.scene(id: "cookie-deletion"),
        thirdParty.scene(id: "cookie-third-party"),
        troubleshooting.scene(id: "cookie-troubleshooting"),
    ]

    private static let judgments = RegionDiagram(
        regions: [.init(title: "ブラウザ", x: 0, width: 0.56, y: 0, height: 150)],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "page", text: "カートのページ", x: 0.04, width: 0.48, y: 28),
                .init(id: "store", text: "保存なし", x: 0.04, width: 0.48, y: 112),
                .init(id: "server", text: "サーバー", x: 0.74, width: 0.26, y: 70),
                .init(id: "serverNote", text: "", x: 0.66, width: 0.34, y: 98, style: .label),
                .init(id: "judgment", text: "", x: 0, width: 1, y: 160, style: .label),
            ],
            steps: [
                .init(caption: "サーバーは、前のリクエストを覚えていません。Cookieがないと、ページを移るたびに、だれのカートか分からなくなります。", events: [
                    .link(from: "page", to: "server", .request),
                    .text("serverNote", "だれのカート？"),
                    .mark(["server", "serverNote"], .failure),
                ]),
                .init(caption: "Cookieでは、サーバーが応答に値を付けます。ブラウザは、保存する条件に合うかを確かめて、保存します。", events: [
                    .link(from: "server", to: "store", .response),
                    .text("judgment", "判断1：保存するか"),
                    .mark(["judgment"], .note),
                    .text("store", "session=k3v9"),
                    .mark(["store"], .response),
                ], startsNewPage: true),
                .init(caption: "次からは、送り先に合うCookieを、ブラウザが自動で付けます。サーバーは、だれのカートか分かります。", events: [
                    .text("store", "session=k3v9"),
                    .mark(["store"], .response),
                    .text("judgment", "判断2：付けるか"),
                    .mark(["judgment"], .note),
                    .link(from: "page", to: "server", .response),
                    .text("serverNote", "利用者42"),
                    .mark(["server", "serverNote"], .response),
                ], startsNewPage: true),
                .init(caption: "どちらかの条件に合わないと、Cookieは届きません。ブラウザは、その理由をサーバーに知らせません。", events: [
                    .link(from: "server", to: "store", .failure, isBlocked: true),
                    .text("judgment", "条件に合わない"),
                    .mark(["judgment"], .failure),
                    .link(from: "page", to: "server", .request),
                    .text("serverNote", "Cookieなし"),
                    .mark(["server", "serverNote"], .failure),
                ], startsNewPage: true),
            ]
        )
    )

    private static let destination: BlockDiagram = {
        let addresses = [
            "https://shop.example.com", "https://shop.example.com:8443", "http://shop.example.com",
            "https://blog.example.com", "https://example.com",
        ]
        func results(_ sent: [Bool]) -> [BlockDiagram.Event] {
            sent.indices.flatMap { index -> [BlockDiagram.Event] in
                [.text("result\(index)", sent[index] ? "付く" : "付かない"), .mark(["result\(index)"], sent[index] ? .response : .waiting)]
            }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "cookie", text: "", x: 0, width: 1, y: 0),
                .init(id: "addressHead", text: "送り先", x: 0, width: 0.72, y: 38, style: .label),
                .init(id: "resultHead", text: "Cookie", x: 0.75, width: 0.25, y: 38, style: .label),
            ] + addresses.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 66 + CGFloat(index) * 32
                return [
                    .init(id: "address\(index)", text: addresses[index], x: 0, width: 0.72, y: y),
                    .init(id: "result\(index)", text: " ", x: 0.75, width: 0.25, y: y),
                ]
            },
            steps: [
                .init(caption: "shop.example.comが、Domainを書かずに発行しました。付くのは、同じホストだけです。ポートの違いと、httpかhttpsかは区別しません。", events: [
                    .text("cookie", "id=1; Path=/"), .mark(["cookie"], .request),
                ] + results([true, true, true, false, false]), startsNewPage: true, secondsPerEvent: 0.3),
                .init(caption: "Domain=example.comを書くと、example.comと、そのすべてのサブドメインに付きます。書くほうが、範囲は広がります。", events: [
                    .text("cookie", "id=1; Path=/; Domain=example.com"), .mark(["cookie"], .request),
                ] + results([true, true, true, true, true]), startsNewPage: true, secondsPerEvent: 0.3),
                .init(caption: "Secureを書くと、httpのURLには付きません。Domainは書かず、Secureを書くのが、最も狭い範囲です。", events: [
                    .text("cookie", "id=1; Path=/; Secure"), .mark(["cookie"], .request),
                ] + results([true, true, false, false, false]), startsNewPage: true, secondsPerEvent: 0.3),
            ]
        )
    }()

    private static let siteAndOrigin = SiteOriginDiagram(
        base: .init(subdomain: "shop.", domain: "example.com"),
        steps: [
            .init(caption: "オリジンは、スキーム（https）、ホスト、ポートの組です。サイトは、スキームと、example.comのような登録できるドメインの組です。", rows: []),
            .init(caption: "パスだけの違いなら、オリジンもサイトも同じです。サブドメインやポートが違うと、オリジンは別でも、サイトは同じです。", rows: [
                .init(subdomain: "shop.", domain: "example.com", path: "/cart"),
                .init(subdomain: "blog.", domain: "example.com"),
                .init(subdomain: "shop.", domain: "example.com", port: ":8443"),
            ]),
            .init(caption: "登録できるドメインが違うと、サイトも別です。Chromeは、httpとhttpsも別のサイトとして扱います。", rows: [
                .init(subdomain: "shop.", domain: "other.example"),
                .init(scheme: "http", subdomain: "shop.", domain: "example.com"),
            ]),
        ]
    )

    private static let sameSite: BlockDiagram = {
        let values = ["None", "Lax", "Strict"]
        let rows = ["別サイトのリンク", "別サイトからのPOST", "画像・fetch・iframe", "同じサイトから"]
        func fill(_ row: Int, _ sent: [Bool]) -> [BlockDiagram.Event] {
            [.mark(["row\(row)"], .request)] + sent.indices.flatMap { column -> [BlockDiagram.Event] in
                [.text("cell\(row)-\(column)", sent[column] ? "付く" : "付かない"), .mark(["cell\(row)-\(column)"], sent[column] ? .response : .waiting)]
            }
        }
        return BlockDiagram(
            blocks: values.indices.map { .init(id: "head\($0)", text: values[$0], x: 0.44 + Double($0) * 0.19, width: 0.18, y: 0, style: .label) }
                + rows.indices.flatMap { row -> [BlockDiagram.Block] in
                    let y = 28 + CGFloat(row) * 36
                    return [.init(id: "row\(row)", text: rows[row], x: 0, width: 0.42, y: y)]
                        + values.indices.map { .init(id: "cell\(row)-\($0)", text: " ", x: 0.44 + Double($0) * 0.19, width: 0.18, y: y) }
                },
            steps: [
                .init(caption: "別サイトのリンクから開くGETです。Strictだけが付かず、最初に開いたページでは、ログインしていない状態になります。", events: fill(0, [true, true, false]), secondsPerEvent: 0.35),
                .init(caption: "別サイトのフォームから送るPOSTです。Laxも付きません。", events: fill(1, [true, false, false]), secondsPerEvent: 0.35),
                .init(caption: "画像、埋め込み（iframe）、JavaScriptのfetchです。別サイトを開いたまま送る通信には、Noneだけが付きます。", events: fill(2, [true, false, false]), secondsPerEvent: 0.35),
                .init(caption: "同じサイトからの通信には、どの値でも付きます。サブドメインのblog.example.comから送った場合も同じです。", events: fill(3, [true, true, true]), secondsPerEvent: 0.35),
            ]
        )
    }()

    private static let returnFromPayment = SequenceDiagram(
        participants: ["決済サイト", "ブラウザ", "自分の\nサイト"],
        steps: [
            .init(caption: "支払いの後、決済サイトがPOSTで自分のサイトへ戻します。別サイトからのPOSTなので、LaxのCookieは付かず、だれか分かりません。", events: [
                .message(from: 0, to: 1, "戻るフォーム", tone: .response),
                .message(from: 1, to: 2, "POST /return", detail: "Cookieなし", tone: .failure),
                .note(at: 2, "だれか分からない", tone: .failure),
            ]),
            .init(caption: "戻り先ではログインを確かめず、303の応答で注文のページへ移動させます。移動はGETなので、LaxのCookieが付きます。", events: [
                .message(from: 2, to: 1, "303", detail: "/orders/7へ", tone: .response),
                .message(from: 1, to: 2, "GET /orders/7", detail: "Cookieあり", tone: .request),
                .note(at: 2, "利用者42", tone: .response),
            ]),
        ]
    )

    private static let rejection: MessageDiagram = {
        let saved = DiagramTone.response.color, rejected = DiagramTone.failure.color
        return MessageDiagram(
            messages: [
                .init(title: "https://shop.example.com が返すSet-Cookie", parts: [
                    .init(name: "保存", lines: ["a=1; SameSite=None; Secure"], color: saved),
                    .init(name: "断る", lines: ["b=1; SameSite=None"], color: rejected),
                    .init(name: "保存", lines: ["c=1; Domain=example.com"], color: saved),
                    .init(name: "断る", lines: ["d=1; Domain=blog.example.com"], color: rejected),
                    .init(name: "断る", lines: ["e=1; Domain=com"], color: rejected),
                    .init(name: "断る", lines: ["f=(4096バイト)"], color: rejected),
                ]),
                .init(title: "http://shop.example.com が返すSet-Cookie", parts: [
                    .init(name: "断る", lines: ["g=1; Secure"], color: rejected),
                ]),
            ],
            steps: [
                .init(caption: "SameSite=NoneのCookieは、Secureも一緒に書いたときだけ保存されます。", message: 0, parts: [0, 1]),
                .init(caption: "Domainに書けるのは、自分のホストか、その親のドメインです。隣のサブドメインや、comのような共有の範囲は断られます。", message: 0, parts: [2, 3, 4]),
                .init(caption: "名前と値の合計は、4096バイトまでです。超えると、切り詰めずに、全体が捨てられます。", message: 0, parts: [5]),
                .init(caption: "Secureを付けたCookieは、httpの応答では保存されません。手元のhttp://localhostは例外で、保存されます。", message: 1, parts: [0]),
            ]
        )
    }()

    private static let prefix = RegionDiagram(
        regions: [.init(title: "ブラウザの保存場所", x: 0, width: 1, y: 68, height: 106, isTitleAtBottom: true)],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "shop", text: "shop.example.com", x: 0, width: 0.46, y: 0),
                .init(id: "blog", text: "blog.example.com", x: 0.54, width: 0.46, y: 0),
                .init(id: "own", text: "", x: 0.03, width: 0.44, y: 92),
                .init(id: "ownNote", text: "", x: 0.03, width: 0.44, y: 120, style: .label),
                .init(id: "other", text: "", x: 0.53, width: 0.44, y: 92),
                .init(id: "otherNote", text: "", x: 0.53, width: 0.44, y: 120, style: .label),
                .init(id: "request", text: "", x: 0, width: 1, y: 190),
                .init(id: "requestNote", text: "", x: 0, width: 1, y: 218, style: .label),
            ],
            steps: [
                .init(caption: "shopが、ログインのCookieを発行しました。乗っ取られたblogも、Domain=example.comを付けて、同じ名前のCookieを作れます。", events: [
                    .link(from: "shop", to: "own", .response),
                    .text("own", "session=k3v9"),
                    .text("ownNote", "shopだけに付く"),
                    .mark(["own"], .response),
                    .link(from: "blog", to: "other", .failure),
                    .text("other", "session=x0x0"),
                    .text("otherNote", "Domain=example.com"),
                    .mark(["other"], .failure),
                ], secondsPerEvent: 0.45),
                .init(caption: "shopへのリクエストには、両方が付きます。届くのは名前と値だけなので、サーバーは、どちらが自分のCookieか区別できません。", events: [
                    .text("request", "Cookie: session=k3v9; session=x0x0"),
                    .mark(["request"], .failure),
                    .text("requestNote", "どちらが本物か、分からない"),
                    .mark(["requestNote"], .failure),
                ], secondsPerEvent: 0.6),
                .init(caption: "名前を__Host-で始めると、ブラウザは、Domainを付けたCookieを断ります。blogからは、同じ名前のCookieを作れません。", events: [
                    .link(from: "shop", to: "own", .response),
                    .text("own", "__Host-session"),
                    .text("ownNote", "shopだけに付く"),
                    .mark(["own"], .response),
                    .link(from: "blog", to: "other", .failure, isBlocked: true),
                    .text("request", "Cookie: __Host-session=k3v9"),
                    .mark(["request"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.5),
            ]
        )
    )

    private static let expiry: TimelineDiagram = {
        let request = DiagramTone.request.color, alive = DiagramTone.response.color
        let operations = TimelineDiagram.Lane(name: "操作", segments: [0.0, 9, 18, 27, 36, 45].map { .init(start: $0, end: $0 + 1.5, color: request) })
        let session = TimelineDiagram.Lane(name: "サーバー", segments: [.init(start: 0, end: 60, label: "操作のたびに延びる", color: alive)])
        return TimelineDiagram(
            groups: [
                .init(title: "ログインのときだけSet-Cookie", lanes: [
                    operations, session,
                    .init(name: "Cookie", segments: [
                        .init(start: 0, end: 30, label: "期限 30分", color: alive),
                        .init(start: 30, end: 60, label: "消える", color: DiagramTone.waiting.color, style: .waiting),
                    ]),
                ], result: "30分で切れる"),
                .init(title: "延ばすたびにSet-Cookie", lanes: [
                    operations, session,
                    .init(name: "Cookie", segments: [.init(start: 0, end: 60, label: "一緒に延びる", color: alive)]),
                ], result: "使っている間は切れない"),
            ],
            steps: [
                .init(caption: "Cookieとセッションの期限は、どちらも30分です。操作のたびに、サーバー側のセッションは延びますが、Cookieの期限は延びません。", group: 0, until: 28, motion: 2.2),
                .init(caption: "30分たつと、ブラウザがCookieを消します。セッションは残っているのに、使っている途中でログインが切れます。", group: 0, until: 60, motion: 2.2),
                .init(caption: "セッションを延ばすときに、同じCookieをもう一度返すと、ブラウザ側の期限も延びます。", group: 1, until: 60, motion: 3),
            ],
            end: 60,
            axisLabel: "ログインしてからの分数（0〜60）"
        )
    }()

    private static let deletion: BlockDiagram = {
        let columns: [(id: String, title: String, x: Double, width: Double)] = [
            ("name", "名前", 0, 0.28), ("domain", "Domain", 0.31, 0.4), ("path", "Path", 0.74, 0.26),
        ]
        func order(domain: String, path: String) -> [BlockDiagram.Event] {
            [.text("order-name", "session"), .text("order-domain", domain), .text("order-path", path)]
        }
        return BlockDiagram(
            blocks: columns.map { .init(id: "head-" + $0.id, text: $0.title, x: $0.x, width: $0.width, y: 0, style: .label) } + [
                .init(id: "saved-name", text: "session", x: 0, width: 0.28, y: 26),
                .init(id: "saved-domain", text: "example.com", x: 0.31, width: 0.4, y: 26),
                .init(id: "saved-path", text: "/", x: 0.74, width: 0.26, y: 26),
                .init(id: "savedNote", text: "保存されているCookie", x: 0, width: 1, y: 52, style: .label),
            ] + columns.map { .init(id: "order-" + $0.id, text: " ", x: $0.x, width: $0.width, y: 104) } + [
                .init(id: "orderNote", text: "消す指示（Max-Age=0）", x: 0, width: 1, y: 130, style: .label),
                .init(id: "result", text: " ", x: 0.2, width: 0.6, y: 168),
            ],
            steps: [
                .init(caption: "消すには、Max-Age=0を付けた同じCookieを返します。Domainを書き忘れると、別のCookieへの指示になり、元のCookieは残ります。", events:
                    order(domain: "（なし）", path: "/") + [
                        .mark(["order-name", "order-path"], .response), .mark(["order-domain"], .failure),
                        .text("result", "残る"), .mark(["result"], .failure),
                    ], startsNewPage: true, secondsPerEvent: 0.6),
                .init(caption: "Pathが違っても、消えません。書かないと、/account/logoutで返した指示は、/accountのCookieへの指示になります。", events:
                    order(domain: "example.com", path: "/account") + [
                        .mark(["order-name", "order-domain"], .response), .mark(["order-path"], .failure),
                        .text("result", "残る"), .mark(["result"], .failure),
                    ], startsNewPage: true, secondsPerEvent: 0.6),
                .init(caption: "名前、Domain、Pathの3つが発行したときと同じなら、消えます。", events:
                    order(domain: "example.com", path: "/") + [
                        .mark(["order-name", "order-domain", "order-path"], .response),
                        .text("result", "消える"), .mark(["result"], .response),
                    ], startsNewPage: true, secondsPerEvent: 0.6),
            ]
        )
    }()

    private static let thirdParty = RegionDiagram(
        regions: [
            .init(title: "news.example", x: 0, width: 0.47, y: 28, height: 62),
            .init(title: "recipe.example", x: 0.53, width: 0.47, y: 28, height: 62),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "browser", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "newsMap", text: "map.example", x: 0.04, width: 0.39, y: 54),
                .init(id: "recipeMap", text: "map.example", x: 0.57, width: 0.39, y: 54),
                .init(id: "newsStore", text: "", x: 0.04, width: 0.39, y: 142),
                .init(id: "shared", text: "", x: 0.3, width: 0.4, y: 142),
                .init(id: "recipeStore", text: "", x: 0.57, width: 0.39, y: 142),
                .init(id: "note", text: "", x: 0, width: 1, y: 172, style: .label),
            ],
            steps: [
                .init(caption: "2つのサイトが、同じ地図を埋め込んでいます。Chromeの初期設定では、どちらにも同じCookieが付き、地図の側は同じ人だと分かります。", events: [
                    .text("browser", "Chrome"),
                    .text("shared", "id=7"),
                    .link(from: "shared", to: "newsMap", .response),
                    .link(from: "shared", to: "recipeMap", .response),
                    .mark(["shared"], .response),
                    .text("note", "1つのCookieを、両方で使う"),
                ], startsNewPage: true),
                .init(caption: "Safariは、別のサイトに埋め込まれたページのCookieを、保存も送信もしません。埋め込んだ画面では、ログインできません。", events: [
                    .text("browser", "Safari"),
                    .text("shared", "保存なし"),
                    .link(from: "shared", to: "newsMap", .failure, isBlocked: true),
                    .link(from: "shared", to: "recipeMap", .failure, isBlocked: true),
                    .mark(["shared"], .waiting),
                    .text("note", "付かない"),
                ], startsNewPage: true),
                .init(caption: "Firefoxは、開いているサイトごとに保存場所を分けます。Partitionedを付けて発行すると、ChromeとSafariでも同じ扱いになります。", events: [
                    .text("browser", "Firefox、Partitioned"),
                    .text("newsStore", "id=7"),
                    .text("recipeStore", "id=9"),
                    .link(from: "newsStore", to: "newsMap", .response),
                    .link(from: "recipeStore", to: "recipeMap", .response),
                    .mark(["newsStore", "recipeStore"], .response),
                    .text("note", "サイトごとに、別のCookie"),
                ], startsNewPage: true),
            ]
        )
    )

    private static let troubleshooting: BlockDiagram = {
        let checks = ["1 応答にSet-Cookieがある", "2 ブラウザに保存されている", "3 次のリクエストに付く", "4 サーバーが受け付ける"]
        let causes = ["アプリかプロキシ", "保存の条件、期限", "送り先、SameSite", "セッションの期限"]
        func stop(at index: Int) -> [BlockDiagram.Event] {
            (0 ..< index).flatMap { passed -> [BlockDiagram.Event] in
                [.mark(["check\(passed)"], .response), .link(from: "check\(passed)", to: "check\(passed + 1)", .response)]
            } + [.mark(["check\(index)"], .failure), .text("cause\(index)", causes[index]), .mark(["cause\(index)"], .failure)]
        }
        return BlockDiagram(
            blocks: checks.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = CGFloat(index) * 50
                return [
                    .init(id: "check\(index)", text: checks[index], x: 0, width: 0.6, y: y),
                    .init(id: "cause\(index)", text: "", x: 0.61, width: 0.39, y: y, style: .label),
                ]
            },
            steps: [
                .init(caption: "ログインの応答に、Set-Cookieがあるかを見ます。なければ、発行する処理か、途中のプロキシを調べます。", events: stop(at: 0), secondsPerEvent: 0.5),
                .init(caption: "あるのに保存されていなければ、ブラウザが断っています。属性と大きさを見ます。", events: stop(at: 1), startsNewPage: true, secondsPerEvent: 0.5),
                .init(caption: "保存されていても、次のリクエストに付かなければ、送り先とSameSiteを見ます。", events: stop(at: 2), startsNewPage: true, secondsPerEvent: 0.4),
                .init(caption: "付いているのに401（未ログイン）になるなら、原因はサーバー側です。セッションの期限と保存場所を見ます。", events: stop(at: 3), startsNewPage: true, secondsPerEvent: 0.35),
            ]
        )
    }()
}
