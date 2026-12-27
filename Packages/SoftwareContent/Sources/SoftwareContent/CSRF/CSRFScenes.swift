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
        participants: ["別サイト\n攻撃者のページ", "ブラウザ\n利用者の端末", "アプリ\n狙われるサイト"],
        steps: [
            .init(caption: "ログインすると、Cookieが保存されます。", events: [
                .message(from: 1, to: 2, "ログイン", tone: .request),
                .message(from: 2, to: 1, "Cookie", detail: "ログインを示す", tone: .response),
                .note(at: 1, "Cookieを保存\nSameSite=None：別サイトからの送信にも付く"),
            ]),
            .init(caption: "別サイトは、開くだけで動くフォームを返します。", events: [
                .marker("ログインしたまま、別サイトを開く"),
                .message(from: 1, to: 0, "ページを開く", tone: .request),
                .message(from: 0, to: 1, "フォーム", detail: "開くと自動で、\nアプリへ送る", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "本人が知らないうちに、設定が変わります。", events: [
                .message(from: 1, to: 2, "POST /email", detail: "アドレスの変更\nCookie付き", tone: .failure),
                .note(at: 2, "Cookieを見て、本人とみなす\nメールアドレスが変わる", tone: .failure),
                .note(at: 1, "本人は、変更の操作をしていない", tone: .waiting),
                .note(at: 0, "Cookieの値も、応答も見ていない\n→ それでも、退会や購入までさせられる", tone: .failure),
            ]),
        ]
    )

    private static let conditions: BlockDiagram = {
        let conditions = ["Cookieだけで、本人とみなす", "別サイトから送れる形で動く", "送り元を確かめない"]
        func hold(_ index: Int) -> BlockDiagram.Event {
            .together([.mark(["condition\(index)"], .failure), .link(from: "condition\(index)", to: "result", .failure)])
        }
        func defend(_ index: Int, _ text: String, _ method: String) -> [BlockDiagram.Event] {
            [
                .text("condition\(index)", text, .response),
                .text("method\(index)", method, .response),
                .together([
                    .link(from: "condition\(index)", to: "result", .failure, isBlocked: true),
                    .text("result", "攻撃は\n成立しない", .response),
                ]),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "head", text: "", x: 0, width: 0.66, y: 0, style: .label),
                .init(id: "result", text: " ", x: 0.76, width: 0.24, y: 88, lines: 3),
                .init(id: "note", text: "", x: 0, width: 1, y: 236, style: .note),
            ] + conditions.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(index) * 64
                return [
                    .init(id: "condition\(index)", text: "", x: 0, width: 0.66, y: y),
                    .init(id: "method\(index)", text: "", x: 0, width: 0.66, y: y + 28, style: .note, lines: index == 2 ? 2 : 1),
                ]
            },
            steps: [
                .init(caption: "3つがそろう処理は、攻撃されます。", events:
                    [.text("head", "攻撃される処理の条件")] + conditions.indices.map { .text("condition\($0)", conditions[$0]) }
                        + conditions.indices.map(hold)
                        + [.text("result", "3つそろう\n→ 攻撃が\n成立する", .failure)], startsNewPage: true),
                .init(caption: "主な対策は、送り元を確かめることです。", events:
                    [.text("head", "条件を、1つずつなくす"), .text("result", "攻撃が\n成立する")] + conditions.indices.map { .text("condition\($0)", conditions[$0]) }
                        + defend(2, "送り元を確かめる", "主な対策：トークン（推測できない値）\nか、ブラウザが付けるヘッダーを使う"), startsNewPage: true),
                .init(caption: "ほかの2つは、対策の漏れに備えます。", events:
                    defend(0, "別サイトからは、Cookieを付けない", "重ねる対策：SameSiteを使う")
                        + defend(1, "JSON形式だけで動く", "重ねる対策：Content-Typeを確かめる")
                        + [.text("note", "条件が1つ欠ければ成立しない。重ねて漏れを防ぐ", .response)]),
            ]
        )
    }()

    private static let cors = SequenceDiagram(
        participants: ["別サイト\n攻撃者のページ", "ブラウザ\n利用者の端末", "アプリ\nCORSの許可なし"],
        steps: [
            .init(caption: "フォーム形式は、確かめずに送られます。", events: [
                .marker("フォーム形式で送る"),
                .message(from: 0, to: 1, "fetch", detail: "スクリプトが送る", tone: .failure),
                .note(at: 1, "フォームでも送れる形式\n→ 許可を確かめない"),
                .message(from: 1, to: 2, "POST /email", detail: "Cookie付き", tone: .failure),
                .note(at: 2, "メールアドレスを変更", tone: .failure),
            ]),
            .init(caption: "止まるのは、応答の読み取りだけです。", events: [
                .message(from: 2, to: 1, "応答", detail: "許可なし", tone: .response),
                .message(from: 1, to: 0, "応答", tone: .response, isLost: true),
                .note(at: 0, "応答は読めないが\n変更は終わっている", tone: .failure),
            ]),
            .init(caption: "JSON形式は、許可がないと送られません。", events: [
                .marker("JSON形式で送る"),
                .message(from: 0, to: 1, "fetch", detail: "スクリプトが送る", tone: .failure),
                .note(at: 1, "フォームでは送れない形式\n→ 先に許可を確かめる"),
                .message(from: 1, to: 2, "OPTIONS", detail: "送ってよいか", tone: .request),
                .message(from: 2, to: 1, "許可なし", tone: .response),
                .message(from: 1, to: 2, "POST", tone: .failure, isLost: true),
                .note(at: 2, "何も変わらない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let contentType: BlockDiagram = {
        let rows = ["<form>\na=b の形", "text/plain\nただの文字", "JSON形式"]
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "JSONを受け取るAPIに、別サイトからPOSTする", x: 0, width: 1, y: 0, style: .label),
                .init(id: "headFormat", text: "送る型\nContent-Type", x: 0, width: 0.27, y: 24, style: .label, lines: 2),
                .init(id: "headBrowser", text: "ブラウザが\n許可を確認", x: 0.33, width: 0.19, y: 24, style: .label, lines: 2),
                .init(id: "headAPI", text: "APIの動き", x: 0.62, width: 0.38, y: 24, style: .label, lines: 2),
                .init(id: "conclusion", text: "", x: 0, width: 1, y: 374, style: .note),
            ] + rows.indices.flatMap { row -> [BlockDiagram.Block] in
                let y = 66 + CGFloat(row) * 106
                return [
                    .init(id: "format\(row)", text: rows[row], x: 0, width: 0.27, y: y + 7, lines: 2),
                    .init(id: "browser\(row)", text: "", x: 0.33, width: 0.19, y: y + 7, lines: 2),
                    .init(id: "ignore\(row)", text: "", x: 0.62, width: 0.38, y: y),
                    .init(id: "check\(row)", text: "", x: 0.62, width: 0.38, y: y + 29),
                    .init(id: "note\(row)", text: "", x: 0, width: 1, y: y + 59, style: .note, lines: row == 2 ? 1 : 2),
                ]
            },
            steps: [
                .init(caption: "a=b の形の本文は届きますが、処理されません。", events: [
                    .together([.link(from: "format0", to: "browser0", .request), .text("browser0", "しない", .note)]),
                    .together([.link(from: "browser0", to: "ignore0", .request), .text("ignore0", "型を見ない：エラー", .response)]),
                    .together([.link(from: "browser0", to: "check0", .request), .text("check0", "型を見る：415で断る", .response)]),
                    .text("note0", "a=b の形の本文は、JSONとして読めない\n415は、対応しない型を断るステータス", .response),
                ]),
                .init(caption: "型を見ないAPIだけが、攻撃されます。", events: [
                    .together([.link(from: "format1", to: "browser1", .request), .text("browser1", "しない", .note)]),
                    .together([.link(from: "browser1", to: "ignore1", .failure), .text("ignore1", "型を見ない：処理する", .failure)]),
                    .text("note1", "fetchなら本文をJSONの形にして送れる → 読めてしまう\nフォームの型を付けても、同じように送れる", .failure),
                    .together([.link(from: "browser1", to: "check1", .request), .text("check1", "型を見る：415で断る", .response)]),
                ]),
                .init(caption: "JSON形式は、ブラウザが先に止めます。", events: [
                    .together([.link(from: "format2", to: "browser2", .request), .text("browser2", "する\n許可なし", .response)]),
                    .together([
                        .link(from: "browser2", to: "ignore2", .failure, isBlocked: true), .link(from: "browser2", to: "check2", .failure, isBlocked: true),
                        .text("ignore2", "型を見ない：届かない", .response), .text("check2", "型を見る：届かない", .response),
                    ]),
                    .text("note2", "許可がないので、ブラウザが送らない", .response),
                    .text("conclusion", "APIが型を見て断れば、どの形式も処理されない", .response),
                ]),
            ]
        )
    }()

    private static let sameSiteGaps: RegionDiagram = {
        func page(_ title: String, setting: String) -> [BlockDiagram.Event] {
            [
                .text("title", title), .text("setting", setting),
                .text("other", "別サイト\n攻撃者のページ"), .text("blog", "blog\nサブドメイン"), .text("shop", "shop\nログイン中のアプリ"),
            ]
        }
        return RegionDiagram(
            regions: [.init(title: "example.com（同じサイト）", x: 0.52, width: 0.48, y: 28, height: 164)],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "other", text: "", x: 0, width: 0.29, y: 140, lines: 2),
                    .init(id: "blog", text: "", x: 0.55, width: 0.42, y: 54, lines: 2),
                    .init(id: "shop", text: "", x: 0.55, width: 0.42, y: 140, lines: 2),
                    .init(id: "setting", text: "", x: 0, width: 1, y: 202, lines: 2),
                    .init(id: "reason", text: "", x: 0, width: 1, y: 246, style: .note, lines: 2),
                ],
                steps: [
                    .init(caption: "リンクを開いただけで、退会になります。", events: page("SameSiteで防げない例1：GETで更新する処理", setting: "Cookieの設定：SameSite=Lax\n（別サイトからのPOSTには付けない）") + [
                        .link(from: "other", to: "shop", .failure, label: "リンクを開く\nGET"),
                        .text("reason", "Laxでも、別サイトのリンクには\nCookieを付ける", .failure),
                        .text("shop", "shop\n退会してしまう", .failure),
                    ], startsNewPage: true),
                    .init(caption: "blogに入られると、shopも攻撃されます。", events: page("SameSiteで防げない例2：サブドメインからの送信", setting: "Cookieの設定：SameSite=Strict\n（別サイトからは、まったく付けない）") + [
                        .text("blog", "blog\n不正なスクリプト", .failure),
                        .link(from: "blog", to: "shop", .failure, label: "POST"),
                        .text("reason", "サブドメインは、同じサイトなので\nCookieが付く", .failure),
                        .text("shop", "shop\nアドレスが変わる", .failure),
                    ], startsNewPage: true),
                    .init(caption: "書かないときの動きは、ブラウザで違います。", events: page("SameSiteで防げない例3：SameSiteの書き忘れ", setting: "Cookieの設定：SameSiteの指定なし\n（ブラウザの初期設定になる）") + [
                        .link(from: "other", to: "shop", .failure, label: "フォーム\nPOST"),
                        .text("reason", "FirefoxとSafariは、Cookieを付ける\nChromeも、保存から2分間は付ける", .failure),
                        .text("shop", "shop\nアドレスが変わる", .failure),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let token = SequenceDiagram(
        participants: ["別サイト\n攻撃者のページ", "ブラウザ\n利用者の端末", "アプリ"],
        steps: [
            .init(caption: "アプリは、画面にCSRFトークンを入れます。", events: [
                .message(from: 1, to: 2, "GET /settings", detail: "設定画面を開く", tone: .request),
                .note(at: 2, "推測できない値 9f2c を作る\nセッション（利用者ごとの記録）に保存"),
                .message(from: 2, to: 1, "フォーム", detail: "CSRFトークン\n9f2c入り", tone: .response),
            ]),
            .init(caption: "アプリの画面からなら、値が一致します。", events: [
                .note(at: 1, "画面の9f2cを、一緒に送る\nJavaScriptなら、ヘッダーに入れる", tone: .request),
                .message(from: 1, to: 2, "POST /email", detail: "9f2c付き", tone: .request),
                .note(at: 2, "保存した値と同じ\n→ 変更を受け付ける", tone: .response),
            ]),
            .init(caption: "別サイトからの送信は、値がなく断られます。", events: [
                .marker("別サイトが送らせる場合"),
                .note(at: 0, "アプリの画面を読めない\n→ 9f2cを知らない", tone: .failure),
                .message(from: 0, to: 1, "フォーム", detail: "自動で送る", tone: .failure),
                .message(from: 1, to: 2, "POST /email", detail: "Cookieはあるが\n9f2cはない", tone: .failure),
                .note(at: 2, "値がない → 断る", tone: .response),
                .message(from: 2, to: 1, "403", detail: "変更されない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let fetchSite: BlockDiagram = {
        let rows: [(source: String, value: String)] = [
            ("アプリの画面", "same-origin\n同じオリジン"), ("サブドメイン", "same-site\n同じサイト"),
            ("別サイト", "cross-site\n別のサイト"), ("古い\nブラウザ", "付かない"),
        ]
        func show(_ row: Int, _ result: String, _ tone: DiagramTone, valueTone: DiagramTone = .request, note: String? = nil) -> [BlockDiagram.Event] {
            [
                .together([.link(from: "source\(row)", to: "value\(row)", .request), .text("value\(row)", rows[row].value, valueTone)]),
                .together([.link(from: "value\(row)", to: "result\(row)", tone), .text("result\(row)", result, tone)]),
            ] + (note.map { [.text("note", $0)] } ?? [])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "sourceHead", text: "更新の\n送り元", x: 0, width: 0.28, y: 0, style: .label, lines: 3),
                .init(id: "valueHead", text: "ブラウザが付ける\nヘッダー\nSec-Fetch-Site", x: 0.34, width: 0.33, y: 0, style: .label, lines: 3),
                .init(id: "resultHead", text: "アプリの\n判断", x: 0.73, width: 0.27, y: 0, style: .label, lines: 3),
                .init(id: "note", text: "", x: 0, width: 1, y: 246, style: .note, lines: 3),
            ] + rows.indices.flatMap { row -> [BlockDiagram.Block] in
                let y = 60 + CGFloat(row) * 46
                return [
                    .init(id: "source\(row)", text: rows[row].source, x: 0, width: 0.28, y: y, lines: 2),
                    .init(id: "value\(row)", text: " ", x: 0.34, width: 0.33, y: y, lines: 2),
                    .init(id: "result\(row)", text: " ", x: 0.73, width: 0.27, y: y, lines: 2),
                ]
            },
            steps: [
                .init(caption: "送り元との関係を、ブラウザが伝えます。", events: show(
                    0, "受け付ける", .response, note: "ページのJavaScriptでは変えられない\n→ 送り元の判断に使える"
                )),
                .init(caption: "アプリの画面以外からの更新は、断ります。", events: show(1, "断る", .response) + show(2, "断る", .response)),
                .init(caption: "ヘッダーがなければ、Originで確かめます。", events: show(
                    3, "Originを\n比べる", .note, valueTone: .waiting,
                    note: "Origin（送り元のオリジン）ヘッダーを見る\n自分のオリジンと同じ → 受け付ける\n違う、またはOriginもない → 断る"
                )),
            ]
        )
    }()

    private static let authorization = SequenceDiagram(
        participants: ["ページ\n送り元", "ブラウザ\n利用者の端末", "アプリ・API"],
        steps: [
            .init(caption: "Cookieは、別サイトからでも付きます。", events: [
                .marker("別サイトのページ → Cookieで確かめるアプリ"),
                .message(from: 0, to: 1, "フォーム", detail: "自動で送る", tone: .failure),
                .note(at: 1, "Cookieを自動で付ける\n（SameSite=Noneの場合）", tone: .failure),
                .message(from: 1, to: 2, "POST /email", detail: "Cookie付き", tone: .failure),
                .note(at: 2, "本人とみなしてしまう\n→ 送り元の確認が要る", tone: .failure),
            ]),
            .init(caption: "トークンは、自動では付きません。", events: [
                .marker("別サイトのページ → トークンで確かめるAPI"),
                .message(from: 0, to: 1, "フォーム", detail: "自動で送る", tone: .failure),
                .note(at: 1, "本人を示すトークンは\nAuthorizationヘッダーに\n自動では付けない", tone: .response),
                .message(from: 1, to: 2, "POST /api/email", detail: "トークンなし", tone: .failure),
                .note(at: 2, "ログインしていない\n→ 断る", tone: .response),
            ], startsNewPage: true),
            .init(caption: "このAPIには、CSRFの対策が要りません。", events: [
                .marker("自分のページ → トークンで確かめるAPI"),
                .message(from: 0, to: 1, "fetch", detail: "コードで\nトークンを付ける", tone: .request),
                .message(from: 1, to: 2, "POST /api/email", detail: "Authorization:\nBearer 7Qd…", tone: .request),
                .note(at: 2, "本人と分かる\n付けられるのは自分のコードだけ\n→ 送り元の確認は要らない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let staleToken = SequenceDiagram(
        participants: ["タブA\n開いたままの画面", "タブB\n同じ人の別の画面", "アプリ"],
        steps: [
            .init(caption: "ログインし直すと、有効な値が変わります。", events: [
                .message(from: 2, to: 0, "フォーム", detail: "CSRFトークン 9f2c 入り", tone: .response),
                .note(at: 2, "有効なトークンは 9f2c"),
                .message(from: 1, to: 2, "ログインし直す", tone: .request),
                .note(at: 2, "有効なトークンが変わる\n9f2c → 71ab"),
            ]),
            .init(caption: "古い画面から送ると、本人でも断られます。", events: [
                .note(at: 0, "画面の中は、古い9f2cのまま", tone: .waiting),
                .message(from: 0, to: 2, "本人が送信", detail: "9f2c付き", tone: .request),
                .note(at: 2, "有効な71abと違う", tone: .failure),
                .message(from: 2, to: 0, "403", detail: "本人なのに断られる", tone: .failure),
            ]),
            .init(caption: "画面を開き直すと、受け付けられます。", events: [
                .marker("本人が送れるようにするには"),
                .note(at: 0, "403の画面で、開き直すよう案内\n入力した内容は残しておく"),
                .message(from: 0, to: 2, "画面を開き直す", tone: .request),
                .message(from: 2, to: 0, "フォーム", detail: "CSRFトークン 71ab 入り", tone: .response),
                .message(from: 0, to: 2, "本人が送信", detail: "71ab付き", tone: .request),
                .note(at: 2, "有効な値と同じ\n→ 受け付ける", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let review: BlockDiagram = {
        let rows: [(url: String, lines: Int)] = [
            ("GET /orders", 1), ("GET /unsubscribe", 4), ("POST /email", 2), ("POST /api/email", 3), ("POST /webhook/payment", 3),
        ]
        func judge(_ row: Int, _ text: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.mark(["url\(row)"], tone), .text("judge\(row)", text, tone)])
        }
        var y: CGFloat = 50
        var blocks: [BlockDiagram.Block] = [
            .init(id: "title", text: "別サイトから送られると危ない処理を探す", x: 0, width: 1, y: 0, style: .label),
            .init(id: "urlHead", text: "URLの一覧", x: 0, width: 0.48, y: 24, style: .label),
            .init(id: "judgeHead", text: "見分け方と、直し方", x: 0.51, width: 0.49, y: 24, style: .label),
        ]
        for (index, row) in rows.enumerated() {
            let judge = BlockDiagram.Block(id: "judge\(index)", text: "", x: 0.51, width: 0.49, y: y, style: .note, lines: row.lines)
            blocks += [.init(id: "url\(index)", text: row.url, x: 0, width: 0.48, y: y + (judge.height - 26) / 2), judge]
            y += judge.height + 8
        }
        return BlockDiagram(blocks: blocks, steps: [
            .init(caption: "1つ目に、GETで更新する処理を探します。", events: [
                judge(0, "読むだけ → そのまま", .waiting),
                judge(1, "GETで退会（更新）する\nフレームワークは、GETの\n送り元を確かめない\n→ POSTに変える", .failure),
            ]),
            .init(caption: "2つ目に、確認を外した処理を探します。", events: [
                judge(2, "送り元の確認あり\n→ そのまま", .response),
                judge(3, "送り元の確認を外した\nログインをCookieで見るなら\n→ 確認を戻す", .failure),
            ]),
            .init(caption: "Webhookは、確認を外してかまいません。", events: [
                judge(4, "外部のサーバーからの通知\nブラウザを使わない\n→ 署名で送り主を確かめる", .response),
            ]),
        ])
    }()
}
