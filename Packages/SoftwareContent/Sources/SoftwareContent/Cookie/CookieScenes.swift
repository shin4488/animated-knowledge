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

    private static let judgments = SequenceDiagram(
        participants: ["ブラウザ\n利用者が使う", "サーバー\n買い物のアプリ"],
        steps: [
            .init(caption: "Cookieがないと、だれか分からなくなります。", events: [
                .marker("Cookieがない場合"),
                .message(from: 0, to: 1, "商品をカートに入れる", tone: .request),
                .message(from: 1, to: 0, "入れた", tone: .response),
                .message(from: 0, to: 1, "カートを見せて", tone: .request),
                .note(at: 1, "前のリクエストを覚えていない\n→ だれのカートか分からない", tone: .failure),
            ]),
            .init(caption: "サーバーが値を渡し、ブラウザが保存します。", events: [
                .marker("Cookieがある場合"),
                .message(from: 0, to: 1, "商品をカートに入れる", tone: .request),
                .note(at: 1, "利用者42を見分ける値として\nk3v9を割り当てる", tone: .response),
                .message(from: 1, to: 0, "Set-Cookie: session=k3v9", detail: "この値を保存して", tone: .response),
                .note(at: 0, "判断1：保存するか\n条件に合うので、保存する"),
            ], startsNewPage: true),
            .init(caption: "次からは、ブラウザが自動で付けます。", events: [
                .note(at: 0, "判断2：付けるか\n送り先に合うので、付ける"),
                .message(from: 0, to: 1, "Cookie: session=k3v9", detail: "カートを見せて", tone: .request),
                .note(at: 1, "値がk3v9なので、利用者42\n→ その人のカートを返す", tone: .response),
            ]),
            .init(caption: "条件に合わないと、Cookieは届きません。", events: [
                .marker("判断1か2で、条件に合わない場合"),
                .message(from: 1, to: 0, "Set-Cookie: session=k3v9", tone: .response),
                .note(at: 0, "保存しない、または付けない\n理由は、サーバーに知らせない", tone: .failure),
                .message(from: 0, to: 1, "カートを見せて", detail: "Cookieなし", tone: .request),
                .note(at: 1, "だれのカートか分からない", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let destination: BlockDiagram = {
        let addresses = [
            "https://shop.example.com", "https://shop.example.com:8443", "http://shop.example.com",
            "https://blog.example.com", "https://example.com",
        ]
        func result(_ index: Int, _ isSent: Bool, _ reason: String) -> BlockDiagram.Event {
            .text("result\(index)", (isSent ? "付く" : "付かない") + "\n" + reason, isSent ? .response : .waiting)
        }
        func cookie(_ text: String, _ note: String) -> [BlockDiagram.Event] {
            [.text("cookie", text, .request), .text("note", note)]
        }
        /// 比べない行を消す
        func hide(_ rows: Range<Int>) -> [BlockDiagram.Event] {
            rows.flatMap { [.text("address\($0)", ""), .text("result\($0)", "")] }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "cookieHead", text: "shop.example.comが返すSet-Cookie", x: 0, width: 1, y: 0, style: .label),
                .init(id: "cookie", text: " ", x: 0, width: 1, y: 24),
                .init(id: "note", text: "", x: 0, width: 1, y: 56, style: .note, lines: 2),
                .init(id: "addressHead", text: "ブラウザが次に送る先", x: 0, width: 0.64, y: 104, style: .label),
                .init(id: "resultHead", text: "Cookie", x: 0.66, width: 0.34, y: 104, style: .label),
            ] + addresses.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 130 + CGFloat(index) * 45
                return [
                    .init(id: "address\(index)", text: addresses[index], x: 0, width: 0.64, y: y, lines: 2),
                    .init(id: "result\(index)", text: " ", x: 0.66, width: 0.34, y: y, lines: 2),
                ]
            },
            steps: [
                .init(caption: "Domainがなければ、同じホストにだけ付きます。", events: cookie("id=1", "Domainを書かない\n→ 発行したホスト（サーバー名）だけ") + [
                    result(0, true, "同じホスト"), result(1, true, "ポートは見ない"), result(2, true, "httpでもよい"),
                    .together([result(3, false, "ホストが違う"), result(4, false, "ホストが違う")]),
                ], startsNewPage: true),
                .init(caption: "Domainを書くと、付く範囲が広がります。", events: cookie("id=1; Domain=example.com", "Domainを書く\n→ example.comと、その下のホストすべて") + [
                    .together((0 ..< 4).map { result($0, true, "サブドメイン") }), result(4, true, "example.com自体"),
                ], startsNewPage: true),
                .init(caption: "Secureを書くと、httpには付きません。", events: hide(3 ..< 5) + cookie("id=1; Secure", "Secureを書く\n→ 暗号化するhttpsの送り先だけ") + [
                    .together([result(0, true, "httpsなので"), result(1, true, "httpsなので")]), result(2, false, "httpなので"),
                ], startsNewPage: true),
                .init(caption: "名前が似ていても、別のパスには付きません。", events: [
                    .text("addressHead", "ブラウザが次に送る先のパス"),
                    .text("address0", "/admin"), .text("address1", "/admin/users"), .text("address2", "/administrator"),
                ] + hide(3 ..< 5) + cookie("id=1; Path=/admin", "Pathを書く\n→ 同じパスと、その下だけ（/ の区切りで比べる）") + [
                    result(0, true, "同じパス"), result(1, true, "その下"), result(2, false, "別のパス"),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let siteAndOrigin = SiteOriginDiagram(
        base: .init(subdomain: "shop.", domain: "example.com"),
        steps: [
            .init(caption: "オリジンとサイトは、見る部分が違います。", rows: []),
            .init(caption: "サブドメインやポートが違っても、同じサイトです。", rows: [
                .init(subdomain: "shop.", domain: "example.com", path: "/cart", difference: "パスが違う"),
                .init(subdomain: "blog.", domain: "example.com", difference: "サブドメインが違う"),
                .init(subdomain: "shop.", domain: "example.com", port: ":8443", difference: "ポートが違う"),
            ]),
            .init(caption: "登録できるドメインが違うと、サイトも別です。", rows: [
                .init(subdomain: "shop.", domain: "other.example", difference: "登録できるドメインが違う"),
                .init(scheme: "http", subdomain: "shop.", domain: "example.com", difference: "スキームが違う"),
            ]),
        ],
        conclusion: "サイトのほうが、同じとみなす範囲が広い\n（httpとhttpsを別のサイトとするのはChrome）"
    )

    private static let sameSite: BlockDiagram = {
        let values = ["None", "Lax", "Strict"]
        let rows = ["リンクで移動(GET)", "フォームでPOST", "画像・iframe・fetch", "同じサイトから"]
        func cell(_ row: Int, _ column: Int, _ isSent: Bool) -> BlockDiagram.Event {
            .text("cell\(row)-\(column)", isSent ? "付く" : "付かない", isSent ? .response : .waiting)
        }
        func send(_ label: String, _ note: String, row: Int) -> BlockDiagram.Event {
            .together([.link(from: "from", to: "to", .request, label: label), .text("fromNote", note, .request), .text("result", ""), .mark(["row\(row)"], .request)])
        }
        let heads: [BlockDiagram.Block] = values.indices.map { .init(id: "head\($0)", text: values[$0], x: 0.44 + Double($0) * 0.19, width: 0.18, y: 98, style: .label) }
        let cells: [BlockDiagram.Block] = rows.indices.flatMap { row -> [BlockDiagram.Block] in
            let y = 124 + CGFloat(row) * 34
            return [.init(id: "row\(row)", text: rows[row], x: 0, width: 0.42, y: y)]
                + values.indices.map { .init(id: "cell\(row)-\($0)", text: " ", x: 0.44 + Double($0) * 0.19, width: 0.18, y: y) }
        }
        // 1行目だけを使い、残りの行を消す
        let clearedRows: [BlockDiagram.Event] = (1 ..< rows.count).flatMap { row -> [BlockDiagram.Event] in
            [.text("row\(row)", "")] + values.indices.map { .text("cell\(row)-\($0)", "") }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "from", text: "other.example\n別のサイト", x: 0, width: 0.37, y: 0, lines: 2),
                .init(id: "to", text: "shop.example.com\n自分のサイト", x: 0.63, width: 0.37, y: 0, lines: 2),
                .init(id: "fromNote", text: "", x: 0, width: 1, y: 48, style: .note),
                .init(id: "head", text: "SameSiteの値ごとに、Cookieが付くか", x: 0.3, width: 0.7, y: 78, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 264, style: .note),
                // 最後のページ：SameSiteを書かないとき
                .init(id: "chrome", text: "", x: 0, width: 1, y: 160, style: .note, lines: 2),
                .init(id: "others", text: "", x: 0, width: 1, y: 206, style: .note),
                .init(id: "always", text: "", x: 0, width: 1, y: 238, style: .note),
            ] + heads + cells,
            steps: [
                .init(caption: "別サイトのリンクでは、Strictが付きません。", events: [
                    send("リンクで移動", "リンクを押して、画面ごと移る", row: 0),
                    .together([cell(0, 0, true), cell(0, 1, true)]), cell(0, 2, false),
                    .text("result", "Strictだと、最初の画面がログインなしになる", .note),
                ]),
                .init(caption: "別サイトからのPOSTには、Laxも付きません。", events: [
                    send("POSTで送信", "フォームから送って、画面ごと移る", row: 1),
                    cell(1, 0, true), .together([cell(1, 1, false), cell(1, 2, false)]),
                    .text("result", "別サイトからLaxが付くのは、画面ごと移るGETだけ", .note),
                ]),
                .init(caption: "画面が移らない通信には、Noneだけ付きます。", events: [
                    send("画像やfetch", "開いている画面を移らずに送る", row: 2),
                    cell(2, 0, true), .together([cell(2, 1, false), cell(2, 2, false)]),
                    .text("result", "埋め込んで使うCookieには、Noneが要る", .note),
                ]),
                .init(caption: "同じサイトからなら、どの値でも付きます。", events: [
                    .together([.text("from", "blog.example.com\n同じサイト", .response), .text("fromNote", ""), .text("result", "")]),
                    send("リンクやPOST", "サブドメインが違っても、サイトは同じ", row: 3),
                    .together(values.indices.map { cell(3, $0, true) }),
                ]),
                .init(caption: "書かないときの動きは、ブラウザで違います。", events: [
                    .text("head", "SameSiteを書かないとき、Cookieが付くか"), .text("row0", rows[1]),
                    .text("head0", "Chrome"), .text("head1", "Firefox"), .text("head2", "Safari"),
                ] + clearedRows + [
                    .link(from: "from", to: "to", .request, label: "POSTで送信"),
                    cell(0, 0, false), .text("chrome", "Chromeは、Laxとして扱う\n（保存から2分間は、POSTにも付ける）", .note),
                    .together([cell(0, 1, true), cell(0, 2, true)]), .text("others", "FirefoxとSafariは、Laxとして扱わない", .note),
                    .text("always", "動きをそろえるため、必ず書く", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let returnFromPayment = SequenceDiagram(
        participants: ["決済サイト\n支払いを受ける", "ブラウザ\n利用者が使う", "自分のサイト\n注文のアプリ"],
        steps: [
            .init(caption: "POSTで戻ると、LaxのCookieが付きません。", events: [
                .marker("支払いが終わった後"),
                .message(from: 0, to: 1, "戻るフォーム", detail: "自分のサイトへ\nPOSTさせる", tone: .response),
                .message(from: 1, to: 2, "POST /return", detail: "LaxのCookieは\n付かない", tone: .failure),
                .note(at: 2, "別サイトからのPOSTなので\nログイン中の人が分からない", tone: .failure),
            ]),
            .init(caption: "もう一度移動させると、Cookieが付きます。", events: [
                .marker("直し方：GETで、もう一度移動させる"),
                .message(from: 1, to: 2, "POST /return", detail: "LaxのCookieなし", tone: .request),
                .note(at: 2, "ログインを確かめず\n移動だけを指示する", tone: .response),
                .message(from: 2, to: 1, "303", detail: "/orders/7へ\nGETで移動して", tone: .response),
                .message(from: 1, to: 2, "GET /orders/7", detail: "LaxのCookieが\n付く", tone: .request),
                .note(at: 2, "GETの移動なので付く\n→ 利用者42だと分かる", tone: .response),
            ], startsNewPage: true),
            .init(caption: "支払いの結果は、サーバーどうしで確かめます。", events: [
                .message(from: 2, to: 0, "支払いは済んだ？", detail: "戻ってきた内容は信用せず、\n決済サイトのAPIで確かめる", tone: .request),
            ]),
        ]
    )

    private static let rejection: BlockDiagram = {
        func y(_ index: Int) -> CGFloat { 52 + CGFloat(index) * 46 }
        func save(_ index: Int, _ reason: String) -> BlockDiagram.Event {
            .together([.link(from: "cookie\(index)", to: "result\(index)", .response), .text("result\(index)", "保存する\n" + reason, .response)])
        }
        func reject(_ index: Int, _ reason: String) -> BlockDiagram.Event {
            .together([.link(from: "cookie\(index)", to: "result\(index)", .failure, isBlocked: true), .text("result\(index)", "捨てる\n" + reason, .failure)])
        }
        func page(_ title: String, _ cookies: [String]) -> [BlockDiagram.Event] {
            [.text("title", title)] + cookies.indices.flatMap { [.text("cookie\($0)", cookies[$0]), .text("result\($0)", " ")] }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "cookieHead", text: "shop.example.comのSet-Cookie", x: 0, width: 0.56, y: 26, style: .label),
                .init(id: "resultHead", text: "ブラウザ", x: 0.69, width: 0.31, y: 26, style: .label),
                .init(id: "note", text: "", x: 0, width: 1, y: 194, style: .note),
            ] + (0 ..< 3).flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "cookie\(index)", text: "", x: 0, width: 0.56, y: y(index), lines: 2),
                    .init(id: "result\(index)", text: "", x: 0.69, width: 0.31, y: y(index), lines: 2),
                ]
            },
            steps: [
                .init(caption: "SameSite=Noneには、Secureが要ります。", events:
                    page("1. SameSite=Noneには、Secureも書く", ["a=1;\nSameSite=None; Secure", "b=1;\nSameSite=None"]) + [
                        save(0, "Secureがある"), reject(1, "Secureがない"),
                        .text("note", "捨てても、エラーにはならない", .failure),
                    ], startsNewPage: true),
                .init(caption: "Domainに書けるのは、自分か親だけです。", events:
                    page("2. Domainは、自分のホストか親のドメインだけ", ["c=1;\nDomain=example.com", "d=1;\nDomain=blog.example.com", "e=1;\nDomain=com"]) + [
                        save(0, "親のドメイン"), reject(1, "隣のホスト"), reject(2, "広すぎる"),
                        .text("note", "comは、多くの組織が共有する範囲", .failure),
                    ], startsNewPage: true),
                .init(caption: "大きすぎると、全体が捨てられます。", events:
                    page("3. 名前と値の合計は、4096バイトまで", ["名前 f ＋ 値4095バイト\n合計4096", "名前 f ＋ 値4096バイト\n合計4097"]) + [
                        save(0, "上限ちょうど"), reject(1, "上限を超える"),
                        .text("note", "短く切って保存することはない", .failure),
                    ], startsNewPage: true),
                .init(caption: "httpの応答では、Secureを使えません。", events:
                    [.text("cookieHead", "返す側のURLとSet-Cookie")] +
                    page("4. Secureは、httpsの応答だけ", ["http://shop.example.com\ng=1; Secure", "http://localhost\ng=1; Secure"]) + [
                        reject(0, "httpだから"), save(1, "例外"),
                        .text("note", "手元のlocalhostは、httpでも保存される", .response),
                    ], startsNewPage: true),
                .init(caption: "200個を保存すると、31個が消えました。", events:
                    [.text("cookieHead", "200個を、順に保存する")] +
                    page("5. 1つのサイトに保存できる数にも、上限がある", ["先に保存した\n1〜31個目", "後から保存した\n32〜200個目"]) + [
                        .together([.link(from: "cookie0", to: "result0", .failure, isBlocked: true), .text("result0", "消える", .failure)]),
                        .together([.link(from: "cookie1", to: "result1", .response), .text("result1", "残る", .response)]),
                        .text("note", "上限を超えると、先のものからまとめて消える", .failure),
                    ], startsNewPage: true),
            ]
        )
    }()

    private static let prefix = RegionDiagram(
        regions: [.init(title: "ブラウザの保存場所", x: 0, width: 1, y: 122, height: 82, steps: 1 ... 3, isTitleAtBottom: true)],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "名前が session の場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "shop", text: "shop.example.com\n自分のサイト", x: 0, width: 0.47, y: 26, lines: 2),
                .init(id: "blog", text: "blog.example.com\n攻撃者が乗っ取った", x: 0.53, width: 0.47, y: 26, lines: 2),
                .init(id: "own", text: "", x: 0.02, width: 0.46, y: 134, lines: 2),
                .init(id: "other", text: "", x: 0.52, width: 0.46, y: 134, lines: 2),
                .init(id: "otherNote", text: "", x: 0.52, width: 0.46, y: 134, style: .note, lines: 2),
                .init(id: "request", text: "", x: 0, width: 1, y: 240, lines: 2),
                .init(id: "requestNote", text: "", x: 0, width: 1, y: 286, style: .note),
                // 1ページ目：HttpOnly。矢印を縦に引くため、文字のない四角を両端にする
                .init(id: "script", text: "", x: 0, width: 1, y: 26, lines: 2),
                .init(id: "scriptLeft", text: "", x: 0.24, width: 0.02, y: 26, lines: 2),
                .init(id: "scriptRight", text: "", x: 0.74, width: 0.02, y: 26, lines: 2),
                .init(id: "ownNote", text: "", x: 0.02, width: 0.46, y: 180, style: .note, lines: 2),
                .init(id: "protectedNote", text: "", x: 0.52, width: 0.46, y: 180, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "HttpOnlyは、JavaScriptに値を見せません。", events: [
                    .text("title", "ページに、攻撃者のスクリプトが入り込んだ場合"), .text("shop", ""), .text("blog", ""),
                    .text("script", "攻撃者のスクリプト\nページの中で動く"),
                    .text("own", "session=k3v9\nHttpOnlyなし"), .text("other", "session=k3v9\nHttpOnlyあり"),
                    .together([.link(from: "scriptLeft", to: "own", .failure, label: "読む、書き換える"), .mark(["own"], .failure)]),
                    .text("ownNote", "値を攻撃者に\n盗まれる", .failure),
                    .together([.link(from: "scriptRight", to: "other", .failure, label: "読む、書き換える", isBlocked: true), .mark(["other"], .response)]),
                    .text("protectedNote", "JavaScriptからは\nどちらもできない", .response),
                ], startsNewPage: true),
                .init(caption: "blogからも、同じ名前のCookieを作れます。", events: [
                    .together([.link(from: "shop", to: "own", .response, label: "ログインで発行"), .text("own", "session=k3v9\nshopにだけ付く", .response)]),
                    .mark(["blog"], .failure),
                    .together([.link(from: "blog", to: "other", .failure, label: "Domain=example.com\nを付けて作る"), .text("other", "session=x0x0\nshopにも付く", .failure)]),
                ], startsNewPage: true),
                .init(caption: "両方が届き、サーバーは区別できません。", events: [
                    .together([
                        .link(from: "own", to: "request", .request), .link(from: "other", to: "request", .failure),
                        .text("request", "shopに届くリクエスト\nCookie: session=k3v9; session=x0x0", .failure),
                    ]),
                    .text("requestNote", "届くのは名前と値だけ → 本物を選べない", .failure),
                ]),
                .init(caption: "__Host-で始めると、blogのものは届きません。", events: [
                    .text("title", "名前を __Host- で始める場合"),
                    .together([.link(from: "shop", to: "own", .response, label: "ログインで発行"), .text("own", "__Host-session=k3v9\nshopにだけ付く", .response)]),
                    .mark(["blog"], .failure),
                    .link(from: "blog", to: "other", .failure, label: "Domainを付けて作る", isBlocked: true),
                    .text("otherNote", "Domainがあると\nブラウザが断る", .failure),
                    .together([.link(from: "own", to: "request", .request), .text("request", "shopに届くリクエスト\nCookie: __Host-session=k3v9", .response)]),
                    .text("requestNote", "この名前で届くのは、shopが発行したものだけ", .response),
                ], startsNewPage: true),
            ]
        )
    )

    private static let expiry: TimelineDiagram = {
        let request = DiagramTone.request.color, alive = DiagramTone.response.color, lost = DiagramTone.failure.color
        let times = [0.0, 9, 18, 27, 36, 45]
        let operations = TimelineDiagram.Lane(name: "操作", segments: times.map { .init(start: $0, end: $0 + 1.5, color: request) })
        func extended(_ name: String) -> TimelineDiagram.Lane {
            .init(name: name, segments: times.indices.map { index in
                .init(start: times[index], end: index + 1 < times.count ? times[index + 1] : 60, label: index == 0 ? "期限30分" : "延長", color: alive)
            })
        }
        // Cookieが消えた後の操作では、サーバーがどの記録か分からず、期限は27分の操作から30分で止まる
        let lastExtended = TimelineDiagram.Lane(
            name: "サーバー",
            segments: extended("サーバー").segments.prefix(3) + [.init(start: 27, end: 57, label: "ログインの記録は残る", color: alive)]
        )
        return TimelineDiagram(
            groups: [
                .init(title: "Set-Cookieを、ログイン時だけ返す", lanes: [
                    operations, lastExtended,
                    .init(name: "Cookie", segments: [
                        .init(start: 0, end: 30, label: "期限は30分のまま", color: alive),
                        .init(start: 30, end: 60, label: "ブラウザが消す", color: DiagramTone.waiting.color, style: .waiting),
                    ]),
                    .init(name: "結果", segments: [
                        .init(start: 0, end: 30, label: "使える", color: alive, style: .text),
                        .init(start: 30, end: 60, label: "操作中にログインが切れる", color: lost, style: .text),
                    ]),
                ]),
                .init(title: "Set-Cookieを、延ばすたびに返す", lanes: [
                    operations, extended("サーバー"), extended("Cookie"),
                    .init(name: "結果", segments: [.init(start: 0, end: 60, label: "使っている間は、切れない", color: alive, style: .text)]),
                ]),
            ],
            steps: [
                .init(caption: "延びるのは、サーバー側の記録の期限だけです。", group: 0, until: 30),
                .init(caption: "30分で、Cookieだけが先に消えます。", group: 0, until: 60),
                .init(caption: "もう一度返すと、Cookieの期限も延びます。", group: 1, until: 60),
            ],
            end: 60,
            axisLabel: "ログインしてからの分数（0〜60）"
        )
    }()

    private static let deletion: BlockDiagram = {
        let columns: [(id: String, name: String, value: String, x: Double, width: Double)] = [
            ("name", "名前", "session", 0, 0.28), ("domain", "Domain", "example.com", 0.31, 0.4), ("path", "Path", "/", 0.74, 0.26),
        ]
        /// 列ごとに、保存されているCookieと比べる
        func compare(_ orders: [String]) -> [BlockDiagram.Event] {
            columns.indices.map { index in
                let isSame = orders[index] == columns[index].value
                return .together([
                    .link(from: "order-" + columns[index].id, to: "saved-" + columns[index].id, isSame ? .response : .failure, label: isSame ? "同じ" : "違う"),
                    .mark(["order-" + columns[index].id], isSame ? .response : .failure),
                ])
            }
        }
        func page(_ title: String, _ orders: [String]) -> [BlockDiagram.Event] {
            [.text("title", title)] + columns.indices.map { .text("order-" + columns[$0].id, columns[$0].name + "\n" + orders[$0]) } + compare(orders)
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "savedHead", text: "ブラウザに保存されているCookie", x: 0, width: 1, y: 28, style: .label),
                .init(id: "orderHead", text: "サーバーが返す、消す指示（Max-Age=0）", x: 0, width: 1, y: 186, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 218, style: .note, lines: 2),
            ] + columns.map { .init(id: "saved-" + $0.id, text: $0.name + "\n" + $0.value, x: $0.x, width: $0.width, y: 54, lines: 2) }
                + columns.map { .init(id: "order-" + $0.id, text: " ", x: $0.x, width: $0.width, y: 144, lines: 2) },
            steps: [
                .init(caption: "Domainが違うと、別のCookieとみなされます。", events: page("Domainを書き忘れた場合", ["session", "（なし）", "/"]) + [
                    .text("result", "別のCookieへの指示になる\n→ 元のCookieは残る", .failure),
                ], startsNewPage: true),
                .init(caption: "Pathが違っても、元のCookieは残ります。", events: page("Pathを書かず、/account/logout から返した場合", ["session", "example.com", "/account"]) + [
                    .text("result", "Pathは、返したURLの階層(/account)になる\n→ 元のCookieは残る", .failure),
                ], startsNewPage: true),
                .init(caption: "3つがそろうと、元のCookieが消えます。", events: page("名前、Domain、Pathをそろえた場合", ["session", "example.com", "/"]) + [
                    .together([.text("saved-name", " "), .text("saved-domain", "消えた", .waiting), .text("saved-path", " ")]),
                    .text("result", "3つが同じなので、同じCookieとみなす\n→ 元のCookieが消える", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let thirdParty = RegionDiagram(
        regions: [
            .init(title: "news.exampleのページ", x: 0, width: 0.48, y: 28, height: 74),
            .init(title: "recipe.exampleのページ", x: 0.52, width: 0.48, y: 28, height: 74),
            .init(title: "ブラウザの保存場所", x: 0, width: 1, y: 156, height: 62, steps: 1 ... 3, isTitleAtBottom: true),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "2つのサイトが、同じ地図を埋め込んでいる", x: 0, width: 1, y: 0, style: .label),
                .init(id: "newsMap", text: "map.example\n埋め込んだ地図", x: 0.03, width: 0.42, y: 54, lines: 2),
                .init(id: "recipeMap", text: "map.example\n埋め込んだ地図", x: 0.55, width: 0.42, y: 54, lines: 2),
                .init(id: "intro", text: "", x: 0, width: 1, y: 112, style: .note, lines: 2),
                .init(id: "newsStore", text: "", x: 0.06, width: 0.36, y: 166),
                .init(id: "shared", text: "", x: 0.3, width: 0.4, y: 166),
                .init(id: "recipeStore", text: "", x: 0.58, width: 0.36, y: 166),
                .init(id: "note", text: "", x: 0, width: 1, y: 228, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "埋め込まれたサイトも、Cookieを使えます。", events: [
                    .mark(["newsMap", "recipeMap"], .note),
                    .text("intro", "地図のサイトは、開いているサイトと違う\n→ 第三者（サードパーティー）のCookieになる", .note),
                ]),
                .init(caption: "Chromeは、どちらにも同じものを付けます。", events: [
                    .text("title", "Chrome（初期設定、SameSite=None）"), .text("shared", "id=7"),
                    .together([
                        .link(from: "shared", to: "newsMap", .response, label: "付く"),
                        .link(from: "shared", to: "recipeMap", .response, label: "付く"),
                        .mark(["shared"], .response),
                    ]),
                    .text("note", "どちらもid=7\n→ 地図の側は、同じ人だと分かる", .note),
                ], startsNewPage: true),
                .init(caption: "Safariは、保存も送信もしません。", events: [
                    .text("title", "Safari（初期設定）"), .text("shared", "保存しない"),
                    .together([
                        .link(from: "shared", to: "newsMap", .failure, isBlocked: true),
                        .link(from: "shared", to: "recipeMap", .failure, isBlocked: true),
                        .mark(["shared"], .waiting),
                    ]),
                    .text("note", "Cookieが付かない\n→ 埋め込んだ画面では、ログインできない", .failure),
                ], startsNewPage: true),
                .init(caption: "サイトごとに分けて保存する方法もあります。", events: [
                    .text("title", "Firefox（初期設定）と、Partitionedを付けたCookie"), .text("newsStore", "id=7"), .text("recipeStore", "id=9"),
                    .together([.link(from: "newsStore", to: "newsMap", .response, label: "付く"), .mark(["newsStore"], .response)]),
                    .together([.link(from: "recipeStore", to: "recipeMap", .response, label: "付く"), .mark(["recipeStore"], .response)]),
                    .text("note", "開いているサイトごとに、別のCookie\nPartitionedは、ChromeとSafariでも使える", .response),
                ], startsNewPage: true),
            ]
        )
    )

    private static let troubleshooting: BlockDiagram = {
        let checks: [(question: String, next: String)] = [
            ("1. ログインの応答に\nSet-Cookieがある？", "返す処理と\n途中のプロキシ\nを見る"),
            ("2. ブラウザに\n保存されている？", "ブラウザが断った\n→ 属性と\n大きさを見る"),
            ("3. 次のリクエストに\n付いている？", "ブラウザが外した\n→ 送り先と\nSameSiteを見る"),
            ("4. サーバーが\n受け付ける？", "401(未ログイン)\nセッションの期限と\n保存場所を見る"),
        ]
        return BlockDiagram(
            blocks: [.init(id: "title", text: "ログインが切れるとき、順に確かめる", x: 0, width: 1, y: 0, style: .label)]
                + checks.indices.flatMap { index -> [BlockDiagram.Block] in
                    let y = 30 + CGFloat(index) * 84
                    return [
                        .init(id: "check\(index)", text: checks[index].question, x: 0, width: 0.45, y: y + 7, lines: 2),
                        .init(id: "next\(index)", text: "", x: 0.61, width: 0.39, y: y, style: .note, lines: 3),
                    ]
                },
            steps: zip(checks.indices, [
                "なければ、ブラウザに届いていません。", "保存されなければ、属性を見ます。",
                "付いていなければ、送る条件を見ます。", "付いているなら、原因はサーバー側です。",
            ]).map { index, caption in
                .init(caption: caption, events: (index == 0 ? [] : [
                    .together([.link(from: "check\(index - 1)", to: "check\(index)", .response, label: "はい"), .mark(["check\(index - 1)"], .response)]),
                ]) + [
                    .mark(["check\(index)"], .request),
                    .together([.link(from: "check\(index)", to: "next\(index)", .failure, label: "いいえ"), .text("next\(index)", checks[index].next, .failure)]),
                ])
            }
        )
    }()
}
