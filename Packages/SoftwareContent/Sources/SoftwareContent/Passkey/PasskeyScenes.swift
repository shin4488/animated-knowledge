import KnowledgeUI
import SwiftUI

/// パスキーの記事に差し込むアニメーション。値とブラウザの動作は、Chrome 159 の仮想の認証器と Node.js の検証で確かめたもの
enum PasskeyScenes {
    static let all: [KnowledgeScene] = [
        phishing.scene(id: "passkey-phishing"),
        register.scene(id: "passkey-register"),
        login.scene(id: "passkey-login"),
        rpID.scene(id: "passkey-rp-id"),
        verify.scene(id: "passkey-verify"),
        challenge.scene(id: "passkey-challenge"),
        autofill.scene(id: "passkey-autofill"),
        migration.scene(id: "passkey-migration"),
        sync.scene(id: "passkey-sync"),
        recovery.scene(id: "passkey-recovery"),
        limits.scene(id: "passkey-limits"),
        troubleshooting.scene(id: "passkey-troubleshooting"),
    ]

    private static let phishing = SequenceDiagram(
        participants: ["利用者の端末\nブラウザ", "偽サイト\n攻撃者が用意", "本物のサイト\nshop.example"],
        steps: [
            .init(caption: "偽サイトは、入力された値をすぐに使います。", events: [
                .marker("パスワードでログインする場合"),
                .note(at: 0, "本物だと思って\n入力する"),
                .message(from: 0, to: 1, "パスワード", detail: "＋使い捨てコード\n998645", tone: .request),
                .note(at: 1, "コードの期限が\n切れる前に使う", tone: .failure),
                .message(from: 1, to: 2, "同じ値を送る", tone: .failure),
                .message(from: 2, to: 1, "ログイン成功", tone: .failure),
                .note(at: 1, "攻撃者が\nログインできた", tone: .failure),
            ]),
            .init(caption: "パスキーは、作ったサイトのドメインに結び付きます。", events: [
                .marker("パスキーでログインする場合"),
                .note(at: 0, "端末に保存した鍵（パスキー）\nshop.example 用"),
                .message(from: 1, to: 0, "パスキーを要求", tone: .failure),
                .note(at: 0, "開いているのは shop-login.example\n→ ドメインが違うので使えない", tone: .response),
            ], startsNewPage: true),
            .init(caption: "攻撃者は、本物のサイトにログインできません。", events: [
                .message(from: 0, to: 1, "エラー", detail: "返すのはこれだけ", tone: .response),
                .note(at: 1, "本物のサイトに\n送れる値がない", tone: .response),
                .note(at: 0, "偽サイトだと気付かなくても\n盗まれない", tone: .response),
            ]),
        ]
    )

    private static let register = RegionDiagram(
        regions: [
            .init(title: "ログイン済みの利用者の端末", x: 0, width: 0.5, y: 0, height: 262),
            .init(title: "ショップのサーバー", x: 0.66, width: 0.34, y: 0, height: 262),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "button", text: "「パスキーを作る」", x: 0.02, width: 0.46, y: 26),
                .init(id: "challenge", text: "", x: 0.68, width: 0.3, y: 48),
                .init(id: "challengeNote", text: "", x: 0.68, width: 0.3, y: 78, style: .note, lines: 3),
                .init(id: "received", text: "", x: 0.02, width: 0.46, y: 70),
                .init(id: "check", text: "", x: 0.02, width: 0.46, y: 104),
                .init(id: "keysTitle", text: "", x: 0, width: 0.5, y: 132, style: .label, lines: 2),
                .init(id: "private", text: "", x: 0.02, width: 0.22, y: 174),
                .init(id: "public", text: "", x: 0.26, width: 0.22, y: 174),
                .init(id: "privateNote", text: "", x: 0.015, width: 0.23, y: 204, style: .note, lines: 2),
                .init(id: "publicNote", text: "", x: 0.255, width: 0.23, y: 204, style: .note, lines: 2),
                .init(id: "stored", text: "", x: 0.68, width: 0.3, y: 174),
                .init(id: "storedNote", text: "", x: 0.68, width: 0.3, y: 204, style: .note, lines: 3),
            ],
            steps: [
                .init(caption: "サーバーが、今回だけの値を送ります。", events: [
                    .together([.link(from: "button", to: "challenge", .request, label: "押す"), .mark(["button"], .request)]),
                    .text("challenge", "チャレンジ", .response),
                    .text("challengeNote", "今回だけ使う\nランダムな値"),
                    .together([.link(from: "challenge", to: "received", .response), .text("received", "チャレンジ", .response)]),
                ]),
                .init(caption: "端末が本人を確かめ、鍵の組を作ります。", events: [
                    .text("check", "顔・指紋・PINで本人確認", .note),
                    .together([
                        .text("keysTitle", "パスキー＝鍵の組\nこのサイト専用に作る"),
                        .text("private", "秘密鍵", .note), .text("public", "公開鍵", .note),
                    ]),
                    .text("privateNote", "署名を\n作る鍵"),
                    .text("publicNote", "署名を\n確かめる鍵"),
                ]),
                .init(caption: "サーバーに送る鍵は、公開鍵だけです。", events: [
                    .text("received", "チャレンジ"), .text("challenge", "チャレンジ"), .text("check", "顔・指紋・PINで本人確認"),
                    .text("keysTitle", "パスキー＝鍵の組\nこのサイト専用に作る"), .text("private", "秘密鍵"), .text("public", "公開鍵"),
                    .text("publicNote", "署名を\n確かめる鍵"), .text("challengeNote", "今回だけ使う\nランダムな値"),
                    .together([
                        .link(from: "public", to: "stored", .request, label: "送る"), .text("stored", "公開鍵", .request),
                        .link(from: "received", to: "challenge", .request, label: "返す"),
                    ]),
                    .text("challengeNote", "同じ値が返り\n今回の返事と\n分かる", .response),
                    .text("privateNote", "サーバーに\n送らない", .response),
                    .text("storedNote", "漏れても\nログインには\n使えない", .response),
                ], startsNewPage: true),
            ]
        )
    )

    private static let login = SequenceDiagram(
        participants: ["利用者の端末\n秘密鍵を持つ", "サーバー\n公開鍵を持つ"],
        steps: [
            .init(caption: "サーバーは、ログインのたびに新しい値を作ります。", events: [
                .message(from: 0, to: 1, "ログインを始める", tone: .request),
                .note(at: 1, "今回だけ使う\nランダムな値を作る"),
                .message(from: 1, to: 0, "チャレンジ", detail: "作った値：UGRoFvgS...", tone: .response),
            ]),
            .init(caption: "端末は、届いた値に署名して返します。", events: [
                .note(at: 0, "Face IDなどで\n本人を確かめる"),
                .note(at: 0, "チャレンジとオリジン\n（URLのパスより前の部分）に\n秘密鍵で署名する"),
                .message(from: 0, to: 1, "署名したデータ", detail: "チャレンジ UGRoFvgS...\nオリジン https://shop.example", tone: .request),
                .note(at: 0, "秘密鍵と、顔や指紋の\n情報は送らない", tone: .response),
            ], startsNewPage: true),
            .init(caption: "公開鍵で、本人の署名だと確かめます。", events: [
                .note(at: 1, "公開鍵で署名を確かめる\n→ 秘密鍵を持つ本人", tone: .response),
                .message(from: 1, to: 0, "ログイン成功", detail: "ログインの記録（セッション）\nを示すCookieを渡す", tone: .response),
            ]),
        ]
    )

    private static let rpID: BlockDiagram = {
        let pages = ["shop.example", "www.shop.example", "shop-login.example", "shop.example.net"]
        let columns = ["compare", "pageHead", "keyHead", "key"] + pages.indices.flatMap { ["page\($0)", "reason\($0)"] }
        func row(_ index: Int, _ reason: String, isUsable: Bool) -> [BlockDiagram.Event] {
            let tone = isUsable ? DiagramTone.response : .failure
            return [
                .together([
                    .link(from: "page\(index)", to: "key", tone, isBlocked: !isUsable),
                    .mark(["page\(index)"], tone),
                ]),
                .text("reason\(index)", "\(reason) → \(isUsable ? "使える" : "使えない")", tone),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "compare", text: "ブラウザが、ページとパスキーのドメインを比べる", x: 0, width: 1, y: 0, style: .label),
                .init(id: "pageHead", text: "開いているページ", x: 0, width: 0.5, y: 28, style: .label),
                .init(id: "keyHead", text: "パスキーに記録した\nドメイン（RP ID）", x: 0.6, width: 0.4, y: 110, style: .label, lines: 2),
                .init(id: "key", text: "shop.example", x: 0.67, width: 0.33, y: 154),
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "page", text: "", x: 0, width: 0.48, y: 30),
                .init(id: "browser", text: "", x: 0.04, width: 0.4, y: 120),
                .init(id: "browserNote", text: "", x: 0.52, width: 0.48, y: 113, style: .note, lines: 2),
                .init(id: "listName", text: "", x: 0.55, width: 0.45, y: 42, style: .label, lines: 4),
                .init(id: "list", text: "", x: 0.6, width: 0.4, y: 113, lines: 2),
                .init(id: "listNote", text: "", x: 0.6, width: 0.4, y: 157, style: .note),
                .init(id: "passkey", text: "", x: 0, width: 0.48, y: 200, lines: 2),
                .init(id: "result", text: "", x: 0.52, width: 0.48, y: 200, style: .note, lines: 2),
            ] + pages.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 56 + CGFloat(index) * 64
                return [
                    .init(id: "page\(index)", text: pages[index], x: 0, width: 0.5, y: y),
                    .init(id: "reason\(index)", text: "", x: 0, width: 0.5, y: y + 28, style: .note),
                ]
            },
            steps: [
                .init(caption: "同じドメインとサブドメインで使えます。", events:
                    [.mark(["key"], .note)] + row(0, "同じドメイン", isUsable: true) + row(1, "サブドメイン", isUsable: true)),
                .init(caption: "別のドメインでは、似た名前でも使えません。", events:
                    row(2, "似た名前", isUsable: false) + row(3, "自分の別のドメイン", isUsable: false)),
                .init(caption: "本物の名前を指定しても、ブラウザが断ります。", events: columns.map { .text($0, "") } + [
                    .text("title", "偽サイトが、本物のドメインを指定した場合"),
                    .text("page", "shop-login.example"), .text("browser", "ブラウザ"), .text("passkey", "パスキー\nshop.example 用"),
                    .together([.link(from: "page", to: "browser", .failure, label: "RP IDに\nshop.example を指定"), .mark(["page"], .failure)]),
                    .text("browserNote", "ページのドメインと\n合わない", .response),
                    .link(from: "browser", to: "passkey", .failure, isBlocked: true),
                    .text("result", "エラーになり\n使えない", .response),
                ], startsNewPage: true),
                .init(caption: "自分の別のドメインは、一覧に載せれば使えます。", events: columns.map { .text($0, "") } + [
                    .text("title", "自分の別のドメインでも使いたい場合"),
                    .text("page", "shop.example.net"), .text("browser", "ブラウザ"), .text("passkey", "パスキー\nshop.example 用"),
                    .text("listName", "許可するオリジンの一覧\n（関連オリジン）\nshop.example の\n/.well-known/webauthn"), .text("list", "https://\nshop.example.net"),
                    .together([.link(from: "page", to: "browser", .request, label: "RP IDに\nshop.example を指定"), .mark(["page"], .request)]),
                    .together([.link(from: "browser", to: "list", .request, label: "確かめる"), .mark(["list"], .response)]),
                    .text("listNote", "載っている", .response),
                    .together([.link(from: "browser", to: "passkey", .response, label: "使える"), .mark(["passkey"], .response)]),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let verify: BlockDiagram = {
        let rows: [(value: String, check: String, y: CGFloat)] = [
            ("type: webauthn.get", "ログイン用の応答", 50),
            ("challenge: UGRoFvgS...", "今回送った値と同じ", 80),
            ("origin: https://shop.example", "自分のサイト", 110),
            ("rpIdHash: 0f59463c...", "自分のドメイン\nから計算した値", 170),
            ("flags: 00011101", "操作と本人確認\nが済んでいる", 214),
            ("MEQCIGoPZ5gWNbLQ...", "公開鍵で検証できる", 288),
        ]
        let search = ["title", "sentHead", "savedHead", "sentID", "savedID", "keyNote", "savedKey", "sentUser", "savedUser", "found"]
        func check(_ index: Int) -> [BlockDiagram.Event] {
            [.mark(["value\(index)"], .request), .together([.mark(["value\(index)"], .response), .text("check\(index)", rows[index].check, .response)])]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "名前を入力していない人の、公開鍵を探す", x: 0, width: 1, y: 0, style: .label),
                .init(id: "sentHead", text: "届いた応答", x: 0, width: 0.38, y: 32, style: .label),
                .init(id: "savedHead", text: "登録のときに保存した値", x: 0.54, width: 0.46, y: 32, style: .label),
                .init(id: "sentID", text: "id\nパスキーの番号", x: 0, width: 0.38, y: 60, lines: 2),
                .init(id: "savedID", text: "パスキーの番号", x: 0.56, width: 0.44, y: 60, lines: 2),
                .init(id: "keyNote", text: "", x: 0, width: 0.52, y: 111, style: .note),
                .init(id: "savedKey", text: "公開鍵", x: 0.56, width: 0.44, y: 104, lines: 2),
                .init(id: "sentUser", text: "userHandle\n利用者の番号", x: 0, width: 0.38, y: 148, lines: 2),
                .init(id: "savedUser", text: "持ち主の番号\nuser.id", x: 0.56, width: 0.44, y: 148, lines: 2),
                .init(id: "found", text: "", x: 0, width: 1, y: 204, style: .note, lines: 2),
                .init(id: "valueHead", text: "", x: 0, width: 0.62, y: 0, style: .label),
                .init(id: "checkHead", text: "", x: 0.67, width: 0.33, y: 0, style: .label),
                .init(id: "client", text: "", x: 0, width: 0.62, y: 26, style: .label),
                .init(id: "device", text: "", x: 0, width: 0.62, y: 146, style: .label),
                .init(id: "signature", text: "", x: 0, width: 0.62, y: 264, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 322, style: .note, lines: 2),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "value\(index)", text: "", x: 0, width: 0.62, y: rows[index].y),
                    .init(id: "check\(index)", text: "", x: 0.67, width: 0.33, y: rows[index].y, style: .note, lines: rows[index].check.lineCount),
                ]
            },
            steps: [
                .init(caption: "届いた番号で、使う公開鍵を探します。", events: [
                    .together([.link(from: "sentID", to: "savedID", .request, label: "探す"), .mark(["savedID"], .request)]),
                    .together([.mark(["savedKey"], .response), .text("keyNote", "この鍵で、署名を検証する", .response)]),
                    .together([.link(from: "sentUser", to: "savedUser", .request, label: "同じか"), .mark(["savedUser"], .response)]),
                    .text("found", "この利用者のログインとして、続きを確かめる\n（見つからないか、持ち主が違えば断る）", .response),
                ]),
                .init(caption: "ログインを認める前に、1つずつ確かめます。", events: search.map { .text($0, "") } + [
                    .text("valueHead", "届いた応答（だれでも送れる）"), .text("checkHead", "サーバーが確かめる"),
                    .text("client", "clientDataJSON：ブラウザが作る"), .text("device", "authenticatorData：端末が作る"),
                    .text("signature", "signature：上の2つに付けた署名"),
                ] + rows.indices.map { .text("value\($0)", rows[$0].value) } + check(0) + check(1), startsNewPage: true),
                .init(caption: "署名を求めたページが、自分のサイトかを見ます。", events: check(2)),
                .init(caption: "端末が作ったデータも確かめます。", events: check(3) + check(4)),
                .init(caption: "最後に署名を検証します。", events: check(5) + [
                    .text("result", "上の値を書き換えると、署名が合わなくなる\nすべて合ったときだけ、ログインを認める", .response),
                ]),
            ]
        )
    }()

    private static let challenge = SequenceDiagram(
        participants: ["利用者の端末\n秘密鍵を持つ", "サーバー", "攻撃者"],
        steps: [
            .init(caption: "チャレンジは、応答を受け取ったら消します。", events: [
                .message(from: 1, to: 0, "チャレンジA", detail: "今回だけの値", tone: .response),
                .message(from: 0, to: 1, "応答", detail: "Aへの署名", tone: .request),
                .note(at: 1, "検証に成功しても\n失敗しても、Aを消す"),
                .message(from: 1, to: 0, "ログイン成功", tone: .response),
            ]),
            .init(caption: "同じ応答をもう一度送っても、断られます。", events: [
                .note(at: 2, "ログなどから\n応答を手に入れる", tone: .failure),
                .message(from: 2, to: 1, "同じ応答", detail: "Aへの署名", tone: .failure),
                .note(at: 1, "Aはもうない", tone: .response),
                .message(from: 1, to: 2, "401", detail: "断る", tone: .response),
            ]),
            .init(caption: "新しい値を受け取っても、前の署名は使えません。", events: [
                .marker("攻撃者が、自分でログインを始めた場合"),
                .message(from: 2, to: 1, "ログイン開始", tone: .failure),
                .message(from: 1, to: 2, "チャレンジB", detail: "新しい値", tone: .response),
                .note(at: 2, "秘密鍵がないので\nBに署名できない", tone: .failure),
                .message(from: 2, to: 1, "前の応答", detail: "Aへの署名", tone: .failure),
                .note(at: 1, "Bへの署名ではない", tone: .response),
                .message(from: 1, to: 2, "401", detail: "断る", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let autofill = RegionDiagram(
        regions: [
            .init(title: "ログイン画面：パスキーがある人", x: 0, width: 1, y: 0, height: 180, steps: 0 ... 2),
            .init(title: "同じログイン画面：パスキーがない人", x: 0, width: 1, y: 0, height: 180, steps: 3 ... 3),
            .init(title: "ページのJavaScript", x: 0, width: 1, y: 220, height: 74),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "field", text: "メールアドレスの入力欄\nautocomplete=\"…webauthn\"", x: 0.03, width: 0.62, y: 26, lines: 2),
                .init(id: "touch", text: "", x: 0.68, width: 0.29, y: 33, style: .note),
                .init(id: "passkey", text: "", x: 0.03, width: 0.94, y: 80),
                .init(id: "password", text: "", x: 0.03, width: 0.94, y: 110),
                .init(id: "screen", text: "", x: 0.03, width: 0.94, y: 146, style: .note),
                .init(id: "state", text: "", x: 0.03, width: 0.94, y: 246, lines: 2),
            ],
            steps: [
                .init(caption: "ページを開いたら、先に処理を始めておきます。", events: [
                    .text("state", "get()：パスキーを使う処理を始める", .request),
                    .text("screen", "画面にはまだ何も出ない", .waiting),
                    .text("state", "get()：選ばれるまで待つ\n（mediation: \"conditional\"）", .waiting),
                ]),
                .init(caption: "入力欄に触れると、候補が並びます。", events: [
                    .text("state", "get()：選ばれるまで待つ"),
                    .together([.text("touch", "触れる", .request), .mark(["field"], .request)]),
                    .together([.text("passkey", "パスキー　 sakura@example.com"), .text("password", "パスワード sakura@example.com")]),
                    .text("screen", "使えるものが、同じ一覧に並ぶ"),
                ], startsNewPage: true),
                .init(caption: "パスキーを選ぶと、ログインが終わります。", events: [
                    .mark(["passkey"], .response),
                    .text("screen", "Face IDなどで本人を確かめる"),
                    .together([.link(from: "screen", to: "state", .response, label: "署名"), .text("state", "署名をサーバーへ送る → ログイン完了", .response)]),
                ]),
                .init(caption: "どちらを使うか、先に選ばせずに済みます。", events: [
                    .text("state", "get()：選ばれるまで待つ"),
                    .together([.text("touch", "触れる", .request), .mark(["field"], .request)]),
                    .text("passkey", "パスワード sakura@example.com", .response),
                    .text("screen", "いつものパスワードでログインする", .response),
                    .text("state", "get()：待ったまま", .waiting),
                ], startsNewPage: true),
            ]
        )
    )

    private static let migration = RegionDiagram(
        regions: [
            .init(title: "1. 今まで", x: 0, width: 1, y: 26, height: 58),
            .init(title: "2. 両方を使う", x: 0, width: 1, y: 136, height: 92, steps: 1 ... 2),
            .init(title: "3. パスキーだけ", x: 0, width: 1, y: 280, height: 58, steps: 2 ... 2),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "methodHead", text: "ログインの方法", x: 0.02, width: 0.32, y: 0, style: .label),
                .init(id: "fakeHead", text: "偽サイトでは", x: 0.56, width: 0.42, y: 0, style: .label),
                .init(id: "password1", text: "パスワード", x: 0.02, width: 0.32, y: 50),
                .init(id: "fake1", text: "", x: 0.56, width: 0.42, y: 50, style: .note),
                .init(id: "toBoth", text: "", x: 0, width: 1, y: 90, style: .note, lines: 2),
                .init(id: "password2", text: "", x: 0.02, width: 0.32, y: 160),
                .init(id: "fake2", text: "", x: 0.56, width: 0.42, y: 160, style: .note),
                .init(id: "passkey2", text: "", x: 0.02, width: 0.32, y: 194),
                .init(id: "fakePasskey2", text: "", x: 0.56, width: 0.42, y: 194, style: .note),
                .init(id: "toPasskey", text: "", x: 0, width: 1, y: 234, style: .note, lines: 2),
                .init(id: "passkey3", text: "", x: 0.02, width: 0.32, y: 304),
                .init(id: "fake3", text: "", x: 0.56, width: 0.42, y: 304, style: .note),
            ],
            steps: [
                .init(caption: "パスワードは、偽サイトに入力すると盗まれます。", events: [
                    .mark(["password1"], .request),
                    .link(from: "password1", to: "fake1", .failure, label: "入力する"),
                    .text("fake1", "盗まれる", .failure),
                ]),
                .init(caption: "パスワードが残る間は、盗まれるおそれも残ります。", events: [
                    .text("toBoth", "パスワードでログインした直後に\nパスキーを作るよう勧める"),
                    .together([.text("password2", "パスワード", .request), .text("passkey2", "パスキー", .response)]),
                    .together([.link(from: "passkey2", to: "fakePasskey2", .failure, isBlocked: true), .text("fakePasskey2", "使えない", .response)]),
                    .together([.link(from: "password2", to: "fake2", .failure, label: "入力する"), .text("fake2", "まだ盗まれる", .failure)]),
                ]),
                .init(caption: "確かめてから、パスワードを消せるようにします。", events: [
                    .text("toPasskey", "パスキーでログインできていて\n予備の手段もある人は、パスワードを消せる"),
                    .text("passkey3", "パスキー", .response),
                    .link(from: "passkey3", to: "fake3", .failure, isBlocked: true),
                    .text("fake3", "盗まれる値がない", .response),
                ]),
            ]
        )
    )

    private static let sync: RegionDiagram = {
        let flags = ["0", "0", "0", "1", "1", "1", "0", "1"]
        let places = ["key1", "keyNote", "key2", "mac", "iphone", "cloud", "pc", "pcCloud"]
        return RegionDiagram(
            regions: [
                .init(title: "ショップのサーバー", x: 0, width: 1, y: 0, height: 60, steps: 0 ... 2),
                .init(title: "同じApple Account", x: 0, width: 0.56, y: 106, height: 148, steps: 0 ... 2, isTitleAtBottom: true),
                .init(title: "Windows PC", x: 0.71, width: 0.29, y: 106, height: 148, steps: 0 ... 2, isTitleAtBottom: true),
            ],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "key1", text: "公開鍵1", x: 0.02, width: 0.27, y: 26),
                    .init(id: "keyNote", text: "", x: 0.31, width: 0.37, y: 26, style: .note),
                    .init(id: "key2", text: "", x: 0.72, width: 0.26, y: 26),
                    .init(id: "mac", text: "Mac\nパスキーなし", x: 0.015, width: 0.26, y: 114, lines: 2),
                    .init(id: "iphone", text: "iPhone\nパスキー1", x: 0.285, width: 0.26, y: 114, lines: 2),
                    .init(id: "cloud", text: "iCloudキーチェーン", x: 0.05, width: 0.46, y: 202),
                    .init(id: "pc", text: "パスキーなし", x: 0.725, width: 0.26, y: 114, lines: 2),
                    .init(id: "pcCloud", text: "", x: 0.725, width: 0.26, y: 195, style: .note, lines: 2),
                    .init(id: "flagsTitle", text: "", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "flagsHead", text: "", x: 0, width: 1, y: 32, style: .label),
                    .init(id: "synced", text: "", x: 0.1, width: 0.36, y: 124, style: .note, lines: 2),
                    .init(id: "syncable", text: "", x: 0.54, width: 0.36, y: 124, style: .note, lines: 2),
                    .init(id: "advice", text: "", x: 0, width: 1, y: 188, style: .note, lines: 2),
                ] + flags.indices.map { .init(id: "bit\($0)", text: "", x: 0.02 + Double($0) * 0.12, width: 0.11, y: 60) },
                steps: [
                    .init(caption: "iPhoneで作ったパスキーを、Macでも使えます。", events: [
                        .mark(["iphone", "key1"], .response),
                        .together([.link(from: "iphone", to: "cloud", .response, label: "暗号化"), .mark(["cloud"], .response)]),
                        .together([.link(from: "cloud", to: "mac", .response, label: "同期"), .text("mac", "Mac\nパスキー1", .response)]),
                        .link(from: "mac", to: "key1", .response, label: "ログイン"),
                        .text("keyNote", "公開鍵は1つのまま", .response),
                    ]),
                    .init(caption: "PCでは、iPhoneのパスキーでログインします。", events: [
                        .text("mac", "Mac\nパスキー1"),
                        .together([.link(from: "cloud", to: "pcCloud", .failure, isBlocked: true), .text("pcCloud", "同期\nされない", .failure)]),
                        .text("pc", "QRコードを\n画面に出す", .note),
                        .link(from: "iphone", to: "pc", .note, label: "QRを\n読み取る"),
                        .together([.link(from: "iphone", to: "pc", .response, label: "署名を\n渡す"), .text("pc", "署名を\n受け取る", .response)]),
                        .together([.link(from: "pc", to: "keyNote", .response, label: "ログイン"), .text("keyNote", "公開鍵1で確かめる", .response), .mark(["key1"], .response)]),
                        .text("pc", "ログイン\nできた", .response),
                    ], startsNewPage: true),
                    .init(caption: "使い続けるPCには、別のパスキーを作ります。", events: [
                        .text("mac", "Mac\nパスキー1"),
                        .text("pc", "パスキー2\nを作る", .request),
                        .together([.link(from: "pc", to: "key2", .request, label: "登録"), .text("key2", "公開鍵2", .request)]),
                        .text("keyNote", "1人に複数の鍵を保存", .response),
                    ], startsNewPage: true),
                    .init(caption: "同期できるかは、サーバーでも分かります。", events: places.map { .text($0, "") } + [
                        .text("flagsTitle", "同期できるパスキーかを、サーバーで見分ける"),
                        .text("flagsHead", "端末が返す flags（authenticatorData の中の8桁）"),
                    ] + flags.indices.map { .text("bit\($0)", flags[$0]) } + [
                        .together([.link(from: "bit4", to: "syncable", .response), .mark(["bit4"], .response), .text("syncable", "右から4番目が1\n同期できる", .response)]),
                        .together([.link(from: "bit3", to: "synced", .response), .mark(["bit3"], .response), .text("synced", "右から5番目が1\n同期済み", .response)]),
                        .together([
                            .link(from: "bit4", to: "syncable", .failure), .text("bit4", "0", .failure), .text("syncable", "右から4番目が0\n同期できない", .failure),
                            .link(from: "bit3", to: "synced", .waiting), .text("bit3", "0", .waiting), .text("synced", "右から5番目も0\n同期していない", .waiting),
                        ]),
                        .text("advice", "同期できないパスキーだけの人には\n別の保存先に、もう1つ作るよう勧める", .note),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let recovery: BlockDiagram = {
        let devices = ["syncHead", "aloneHead", "syncSource", "aloneSource", "syncDevice", "aloneDevice", "spare", "shop"]
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "端末をなくし、新しい端末でログインする", x: 0, width: 1, y: 0, style: .label),
                .init(id: "syncHead", text: "同期するパスキー", x: 0, width: 0.48, y: 28, style: .label),
                .init(id: "aloneHead", text: "同期しないパスキー", x: 0.52, width: 0.48, y: 28, style: .label),
                .init(id: "syncSource", text: "同期先に残っている", x: 0.02, width: 0.44, y: 56),
                .init(id: "aloneSource", text: "なくした端末の中だけ", x: 0.54, width: 0.44, y: 56),
                .init(id: "syncDevice", text: "新しい端末\nパスキーなし", x: 0.02, width: 0.44, y: 138, lines: 2),
                .init(id: "aloneDevice", text: "新しい端末\nパスキーなし", x: 0.54, width: 0.44, y: 138, lines: 2),
                .init(id: "spare", text: "", x: 0.52, width: 0.48, y: 190, lines: 2),
                .init(id: "shop", text: "ショップにログイン", x: 0.25, width: 0.5, y: 268),
                .init(id: "attacker", text: "", x: 0.2, width: 0.6, y: 26, lines: 2),
                .init(id: "link", text: "", x: 0.02, width: 0.42, y: 116, lines: 2),
                .init(id: "code", text: "", x: 0.5, width: 0.5, y: 116, lines: 2),
                .init(id: "saved", text: "", x: 0.5, width: 0.5, y: 186, lines: 2),
                .init(id: "entered", text: "", x: 0.02, width: 0.42, y: 256, lines: 2),
                .init(id: "kept", text: "", x: 0.5, width: 0.5, y: 256, lines: 2),
                .init(id: "notice", text: "", x: 0, width: 1, y: 306, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "同期していれば、パスキーが戻ります。", events: [
                    .mark(["syncSource"], .response),
                    .together([
                        .link(from: "syncSource", to: "syncDevice", .response, label: "同期先で本人の確認が\n済むと、端末に戻る"),
                        .text("syncDevice", "新しい端末\nパスキーあり", .response),
                    ]),
                    .together([.link(from: "syncDevice", to: "shop", .response), .mark(["shop"], .response)]),
                ]),
                .init(caption: "同期していなければ、予備を使います。", events: [
                    .together([.link(from: "aloneSource", to: "aloneDevice", .failure, label: "戻らない", isBlocked: true), .mark(["aloneSource"], .failure)]),
                    .text("spare", "予備のパスキー\n別の端末やセキュリティキー", .response),
                    .link(from: "spare", to: "shop", .response),
                ]),
                .init(caption: "メールだけで済む手順は、攻撃者も通れます。", events: devices.map { .text($0, "") } + [
                    .text("title", "同期も予備もない人のための、復旧の手順"),
                    .text("attacker", "攻撃者\n利用者のメールを見られる"),
                    .text("link", "リンクだけの手順\nメールのリンクを開く"), .text("entered", "アカウント"),
                    .mark(["attacker"], .failure),
                    .together([.link(from: "attacker", to: "link", .failure, label: "開ける"), .mark(["link"], .failure)]),
                    .link(from: "link", to: "entered", .failure),
                    .text("entered", "アカウント\n攻撃者が入れる", .failure),
                ], startsNewPage: true),
                .init(caption: "2つの別々の方法で、本人を確かめます。", events: [
                    .together([.text("code", "2つで確かめる手順\n1. メールのコード"), .text("saved", "2. 利用者が保存したコード"), .text("kept", "アカウント")]),
                    .together([.link(from: "attacker", to: "code", .failure, label: "見られる"), .mark(["code"], .failure)]),
                    .link(from: "code", to: "saved", .failure, isBlocked: true),
                    .text("saved", "2. 利用者が保存したコード\n攻撃者は持っていない", .response),
                    .text("kept", "アカウント\n攻撃者は入れない", .response),
                    .text("notice", "復旧したら、登録済みの連絡先すべてに知らせる\n→ 本人が、身に覚えのない復旧に気付ける"),
                ]),
            ]
        )
    }()

    private static let limits = SequenceDiagram(
        participants: ["利用者の端末\n秘密鍵を持つ", "サーバー", "攻撃者\n別の端末を使う"],
        steps: [
            .init(caption: "ログインの後は、Cookieで利用者を見分けます。", events: [
                .message(from: 0, to: 1, "署名", detail: "ログインする", tone: .request),
                .message(from: 1, to: 0, "Cookie", detail: "ログイン中を示す\nsid=k3v9", tone: .response),
                .note(at: 0, "端末に入った不正な\nソフトが、Cookieを盗む", tone: .failure),
                .message(from: 0, to: 2, "盗んだCookie sid=k3v9", tone: .failure),
            ]),
            .init(caption: "盗んだCookieは、別の端末でも使えます。", events: [
                .message(from: 2, to: 1, "会員情報を見る", detail: "sid=k3v9", tone: .failure),
                .note(at: 1, "Cookieが合うので\nパスキーは求めない", tone: .failure),
                .message(from: 1, to: 2, "利用者の情報", detail: "見られてしまう", tone: .failure),
            ]),
            .init(caption: "重要な操作の前に、もう一度署名を求めます。", events: [
                .marker("重要な操作で確かめ直す場合"),
                .message(from: 2, to: 1, "連絡先を変更", detail: "sid=k3v9", tone: .failure),
                .note(at: 1, "重要な操作なので\nCookieだけでは認めない"),
                .message(from: 1, to: 2, "署名を求める", detail: "パスキーで確認", tone: .response),
                .note(at: 2, "Cookieだけでは\n署名を作れない", tone: .response),
                .note(at: 1, "変更しない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let troubleshooting: BlockDiagram = {
        let checks: [(question: String, answer: String, cause: String)] = [
            ("1. APIがあるか", "ある", "navigator.credentialsがない\nHTTPで開いている\n→ HTTPSかlocalhostで開く"),
            ("2. RP IDが合うか", "合う", "SecurityError\n指定したドメイン（RP ID）と\n開いているページが合わない"),
            ("3. 署名が返るか", "返る", "NotAllowedError\n取り消し、時間切れ、使える\nパスキーがない、のどれか\n→ 別の方法を案内する"),
            ("4. 検証に通るか", "", "サーバーがログインを断る\nオリジンやチャレンジが違う\n→ どの項目かをログに残す"),
        ]
        func check(_ index: Int) -> [BlockDiagram.Event] {
            let previous: [BlockDiagram.Event] = index == 0 ? [] : [
                .link(from: "check\(index - 1)", to: "check\(index)", .response, label: checks[index - 1].answer),
                .mark(["check\(index - 1)"], .response),
            ]
            return [
                .together(previous + [.mark(["check\(index)"], .request)]),
                .link(from: "check\(index)", to: "cause\(index)", .failure, label: "いいえ"),
                .text("cause\(index)", checks[index].cause, .failure),
            ]
        }
        return BlockDiagram(
            blocks: [.init(id: "title", text: "パスキーでログインできないとき、上から順に調べる", x: 0, width: 1, y: 0, style: .label)] + checks.indices.flatMap { index -> [BlockDiagram.Block] in
                let lines = checks[index].cause.lineCount, y = 32 + CGFloat(index) * 86
                return [
                    .init(id: "check\(index)", text: checks[index].question, x: 0, width: 0.36, y: y + 21),
                    .init(id: "cause\(index)", text: "", x: 0.49, width: 0.51, y: y + 34 - (12 + 14 * CGFloat(lines)) / 2, style: .note, lines: lines),
                ]
            },
            steps: [
                .init(caption: "まず、ブラウザの機能が使えるかを見ます。", events: check(0)),
                .init(caption: "次に、ドメインの指定を確かめます。", events: check(1)),
                .init(caption: "このエラーからは、原因を1つに絞れません。", events: check(2)),
                .init(caption: "署名が返れば、残りはサーバーの検証です。", events: check(3)),
            ]
        )
    }()
}
