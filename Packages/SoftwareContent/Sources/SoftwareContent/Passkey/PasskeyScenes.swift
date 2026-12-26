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
        participants: ["利用者の端末", "偽サイト", "本物のサイト"],
        steps: [
            .init(caption: "偽サイトは、入力されたパスワードと使い捨てコードを、すぐに本物へ送ります。コードの期限内なので、攻撃者がログインできます。", events: [
                .message(from: 0, to: 1, "パスワード", detail: "コード 998645", tone: .request),
                .message(from: 1, to: 2, "同じ値を送る", tone: .failure),
                .message(from: 2, to: 1, "ログイン成功", tone: .failure),
            ]),
            .init(caption: "パスキーは、作ったサイトのドメインと一緒に保存されます。偽サイトがパスキーを要求しても、ブラウザは、使えるパスキーがないと判断します。", events: [
                .note(at: 0, "本物のサイト用のパスキー"),
                .message(from: 1, to: 0, "パスキーを要求", tone: .failure),
                .note(at: 0, "ドメインが違う", tone: .response),
            ], startsNewPage: true),
            .init(caption: "利用者が偽サイトだと気付かなくても、返るのはエラーだけです。本物のサイトに送れるものは、渡りません。", events: [
                .message(from: 0, to: 1, "エラー", tone: .response),
                .note(at: 1, "送るものがない", tone: .response),
            ]),
        ]
    )

    private static let register = RegionDiagram(
        regions: [
            .init(title: "利用者の端末", x: 0, width: 0.5, y: 0, height: 150),
            .init(title: "ショップのサーバー", x: 0.6, width: 0.4, y: 0, height: 150),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "browser", text: "ブラウザ", x: 0.03, width: 0.44, y: 28),
                .init(id: "check", text: "", x: 0.03, width: 0.44, y: 70),
                .init(id: "private", text: "", x: 0.03, width: 0.2, y: 112),
                .init(id: "public", text: "", x: 0.27, width: 0.2, y: 112),
                .init(id: "challenge", text: "チャレンジ", x: 0.63, width: 0.34, y: 28),
                .init(id: "stored", text: "", x: 0.63, width: 0.34, y: 112),
            ],
            steps: [
                .init(caption: "ログイン済みの利用者が、パスキーを作ります。サーバーは、チャレンジと呼ぶランダムな値を送ります。", events: [
                    .mark(["challenge"], .response),
                    .link(from: "challenge", to: "browser", .response),
                ], secondsPerEvent: 1),
                .init(caption: "端末は、顔や指紋、PINで本人を確かめてから、このサイト専用の鍵の組を作ります。", events: [
                    .text("check", "Face IDで確認"),
                    .mark(["check"], .note),
                    .text("private", "秘密鍵"),
                    .text("public", "公開鍵"),
                    .mark(["private", "public"], .note),
                ], secondsPerEvent: 0.5),
                .init(caption: "サーバーに送るのは、公開鍵です。秘密鍵は送らないので、サーバーのデータが漏れても、ログインには使えません。", events: [
                    .link(from: "public", to: "stored", .request),
                    .text("stored", "公開鍵"),
                    .mark(["stored"], .response),
                ]),
            ]
        )
    )

    private static let login = SequenceDiagram(
        participants: ["利用者の端末", "サーバー"],
        steps: [
            .init(caption: "ログインのたびに、サーバーは新しいチャレンジを作って送ります。", events: [
                .message(from: 0, to: 1, "ログインを始める", tone: .request),
                .message(from: 1, to: 0, "チャレンジ", detail: "UGRoFvgS...", tone: .response),
            ]),
            .init(caption: "端末は本人を確かめ、チャレンジとオリジン（URLのパスより前の部分）を含むデータに、秘密鍵で署名します。", events: [
                .note(at: 0, "Face IDで確認\n秘密鍵で署名"),
                .message(from: 0, to: 1, "署名したデータ", detail: "チャレンジ、オリジンなど", tone: .request),
            ]),
            .init(caption: "サーバーは、保存した公開鍵で署名を確かめ、セッション（ログインの記録）を始めます。顔や指紋の情報は、送られません。", events: [
                .note(at: 1, "公開鍵で検証", tone: .response),
                .message(from: 1, to: 0, "200", detail: "セッションのCookie", tone: .response),
            ]),
        ]
    )

    private static let rpID: BlockDiagram = {
        let rows = ["shop.example", "www.shop.example", "shop-login.example", "shop.example.net"]
        func row(_ index: Int, _ text: String, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            [.text("result\(index)", text), .mark(["page\(index)", "result\(index)"], tone)]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "RP ID が shop.example のパスキー", x: 0, width: 1, y: 0, style: .label),
                .init(id: "headPage", text: "開いているページ", x: 0, width: 0.62, y: 30, style: .label),
                .init(id: "headResult", text: "結果", x: 0.64, width: 0.36, y: 30, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 58 + CGFloat(index) * 34
                return [
                    .init(id: "page\(index)", text: rows[index], x: 0, width: 0.62, y: y),
                    .init(id: "result\(index)", text: "", x: 0.64, width: 0.36, y: y),
                ]
            },
            steps: [
                .init(caption: "パスキーは、RP IDと呼ぶドメインの名前に結び付きます。そのドメインと、サブドメインのページで使えます。", events:
                    row(0, "使える", .response) + row(1, "使える", .response), secondsPerEvent: 0.6),
                .init(caption: "似た名前でも、別のドメインでは使えません。RP IDに本物のドメインを書いても、ブラウザがエラーにします。", events:
                    row(2, "使えない", .failure) + row(3, "使えない", .failure), secondsPerEvent: 0.6),
                .init(caption: "自分の別のドメインでも使うなら、本物のサイトに、許可するオリジンの一覧を置きます。", events:
                    row(3, "一覧にあれば使える", .note), secondsPerEvent: 0.8),
            ]
        )
    }()

    private static let verify = MessageDiagram(
        messages: [
            .init(title: "clientDataJSON（ブラウザが作る）", parts: [
                .init(name: "種類", lines: ["type: webauthn.get"], color: .gray),
                .init(name: "チャレンジ", lines: ["challenge: UGRoFvgS3EvqFY..."], color: .blue),
                .init(name: "オリジン", lines: ["origin: https://shop.example"], color: .orange),
            ]),
            .init(title: "authenticatorData（端末が作る）", parts: [
                .init(name: "RP ID", lines: ["rpIdHash: 0f59463c606c5b0e..."], color: .purple),
                .init(name: "フラグ", lines: ["flags: 00011101"], color: .teal),
            ]),
            .init(title: "signature", parts: [
                .init(name: "署名", lines: ["MEQCIGoPZ5gWNbLQfR-OQR5o..."], color: .green),
            ]),
        ],
        steps: [
            .init(caption: "ログイン用の応答か、今回送ったチャレンジと同じ値かを確かめます。", message: 0, parts: [0, 1]),
            .init(caption: "署名を求めたページのオリジンが、自分のサイトと一致するかを確かめます。", message: 0, parts: [2]),
            .init(caption: "RP IDのハッシュと、フラグを確かめます。フラグには、利用者が操作したか、顔やPINで本人を確かめたかが入っています。", message: 1, parts: [0, 1]),
            .init(caption: "署名は、上の2つのデータから計算されています。公開鍵で検証すれば、途中で書き換えられていないことも分かります。", message: 2, parts: [0]),
        ]
    )

    private static let challenge = SequenceDiagram(
        participants: ["利用者の端末", "サーバー", "攻撃者"],
        steps: [
            .init(caption: "サーバーは、応答を受け取ったら、検証の成否に関係なく、チャレンジを消します。", events: [
                .message(from: 1, to: 0, "チャレンジ", tone: .response),
                .message(from: 0, to: 1, "署名", tone: .request),
                .note(at: 1, "チャレンジを消す"),
                .message(from: 1, to: 0, "200", tone: .response),
            ]),
            .init(caption: "同じ応答を、ログなどから手に入れて送っても、対応するチャレンジがないので、断られます。", events: [
                .message(from: 2, to: 1, "同じ署名", tone: .failure),
                .note(at: 1, "チャレンジがない", tone: .response),
                .message(from: 1, to: 2, "401", tone: .response),
            ]),
            .init(caption: "攻撃者が新しいチャレンジを受け取っても、前の署名に入っている値とは合いません。", events: [
                .message(from: 2, to: 1, "ログインを始める", tone: .failure),
                .message(from: 1, to: 2, "新しいチャレンジ", tone: .response),
                .message(from: 2, to: 1, "前の署名", tone: .failure),
                .note(at: 1, "値が合わない", tone: .response),
                .message(from: 1, to: 2, "401", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let autofill = RegionDiagram(
        regions: [
            .init(title: "ログイン画面", x: 0.08, width: 0.84, y: 0, height: 158),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "field", text: "メールアドレスの入力欄", x: 0.12, width: 0.76, y: 28),
                .init(id: "passkey", text: "", x: 0.12, width: 0.76, y: 68),
                .init(id: "password", text: "", x: 0.12, width: 0.76, y: 98),
                .init(id: "screen", text: "", x: 0.12, width: 0.76, y: 128, style: .label),
                .init(id: "state", text: "", x: 0, width: 1, y: 168, style: .label),
            ],
            steps: [
                .init(caption: "ページを開いたら、パスキーを使う処理を始めておきます。画面には何も出ず、利用者が選ぶのを待ちます。", events: [
                    .text("state", "get() は、選ばれるのを待つ"),
                    .mark(["state"], .waiting),
                ], secondsPerEvent: 0.8),
                .init(caption: "入力欄に触れると、保存したパスキーとパスワードが、同じ候補の一覧に並びます。", events: [
                    .mark(["field"], .request),
                    .text("passkey", "sakura@example.com パスキー"),
                    .text("password", "sakura@example.com パスワード"),
                ], secondsPerEvent: 0.6),
                .init(caption: "パスキーを選ぶと、Face IDなどで確認して、ログインが終わります。", events: [
                    .mark(["passkey"], .response),
                    .text("screen", "Face IDで確認"),
                    .mark(["screen"], .note),
                    .text("state", "get() が署名を返す"),
                    .mark(["state"], .response),
                ], secondsPerEvent: 0.5),
                .init(caption: "パスキーがない人は、同じ画面で、パスワードを使います。どちらを使うかを、先に選ばせずに済みます。", events: [
                    .text("passkey", "sakura@example.com パスワード"),
                    .text("state", "get() は、待ったまま"),
                    .mark(["field"], .request),
                    .mark(["passkey"], .response),
                    .mark(["state"], .waiting),
                ], startsNewPage: true, secondsPerEvent: 0.6),
            ]
        )
    )

    private static let migration: BlockDiagram = {
        let stages = ["1 今まで", "2 両方を使う", "3 パスキーだけ"]
        func row(_ index: Int, _ methods: String, _ stolen: String, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            [
                .text("methods\(index)", methods), .mark(["methods\(index)"], .request),
                .text("stolen\(index)", stolen), .mark(["stolen\(index)"], tone),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "headMethods", text: "ログインの方法", x: 0.36, width: 0.34, y: 0, style: .label),
                .init(id: "headStolen", text: "偽サイトに渡る値", x: 0.72, width: 0.28, y: 0, style: .label),
            ] + stages.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(index) * 38
                return [
                    .init(id: "stage\(index)", text: stages[index], x: 0, width: 0.34, y: y),
                    .init(id: "methods\(index)", text: "", x: 0.36, width: 0.34, y: y),
                    .init(id: "stolen\(index)", text: "", x: 0.72, width: 0.28, y: y),
                ]
            },
            steps: [
                .init(caption: "パスワードだけを使う間は、偽サイトに入力すると、そのまま盗まれます。", events:
                    row(0, "パスワード", "パスワード", .failure), secondsPerEvent: 0.5),
                .init(caption: "パスワードでログインした直後に、パスキーを作るよう勧めます。パスワードが残る間は、偽サイトに入力するおそれも残ります。", events:
                    row(1, "どちらでも", "パスワード", .failure), secondsPerEvent: 0.5),
                .init(caption: "パスキーでログインできていて、予備の手段もあることを確かめてから、パスワードを消せるようにします。", events:
                    row(2, "パスキー", "なし", .response), secondsPerEvent: 0.5),
            ]
        )
    }()

    private static let sync = RegionDiagram(
        regions: [
            .init(title: "同じApple Account", x: 0, width: 0.62, y: 0, height: 146),
            .init(title: "ショップ", x: 0.72, width: 0.28, y: 0, height: 146),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "iphone", text: "iPhone", x: 0.03, width: 0.24, y: 104),
                .init(id: "mac", text: "Mac", x: 0.35, width: 0.24, y: 104),
                .init(id: "cloud", text: "iCloudキーチェーン", x: 0.03, width: 0.56, y: 28),
                .init(id: "pc", text: "Windows PC", x: 0.03, width: 0.34, y: 196),
                .init(id: "pcNote", text: "", x: 0.38, width: 0.34, y: 196, style: .label),
                .init(id: "key1", text: "公開鍵1", x: 0.75, width: 0.22, y: 28),
                .init(id: "key2", text: "", x: 0.75, width: 0.22, y: 104),
            ],
            steps: [
                .init(caption: "iPhoneで作ったパスキーは、暗号化されて、同じApple AccountのMacに同期されます。サーバーの公開鍵は、1つのままです。", events: [
                    .mark(["iphone", "key1"], .response),
                    .link(from: "iphone", to: "cloud", .response),
                    .link(from: "cloud", to: "mac", .response),
                    .mark(["mac"], .response),
                ]),
                .init(caption: "WindowsのPCには、同期されません。PCの画面に出したQRコードをiPhoneで読み取れば、iPhoneのパスキーでログインできます。", events: [
                    .text("pcNote", "QRコード"),
                    .mark(["pc", "pcNote"], .note),
                    .link(from: "iphone", to: "pc", .note),
                ], secondsPerEvent: 1),
                .init(caption: "そのPCを使い続けるなら、PCの中にも、別のパスキーを作ります。サーバーは、1人の利用者に複数の公開鍵を保存します。", events: [
                    .mark(["iphone", "mac", "key1"], .response),
                    .text("pcNote", "別のパスキー"),
                    .mark(["pc", "pcNote"], .request),
                    .text("key2", "公開鍵2"),
                    .link(from: "pc", to: "key2", .request),
                    .mark(["key2"], .request),
                ], startsNewPage: true, secondsPerEvent: 0.6),
            ]
        )
    )

    private static let recovery: BlockDiagram = {
        let ways = ["同期先から戻す", "予備のパスキー", "復旧の手順"]
        func path(_ index: Int, _ tone: DiagramTone, isBlocked: Bool = false) -> [BlockDiagram.Event] {
            isBlocked
                ? [.link(from: "who", to: "way\(index)", .failure, isBlocked: true)]
                : [
                    .link(from: "who", to: "way\(index)", tone), .mark(["way\(index)"], tone),
                    .link(from: "way\(index)", to: "account", tone),
                ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "who", text: "利用者", x: 0, width: 0.2, y: 58),
                .init(id: "account", text: "アカウント", x: 0.75, width: 0.25, y: 58),
                .init(id: "check", text: "", x: 0.2, width: 0.6, y: 146, style: .label),
            ] + ways.indices.map { index in
                .init(id: "way\(index)", text: ways[index], x: 0.31, width: 0.34, y: CGFloat(index) * 58)
            },
            steps: [
                .init(caption: "端末をなくしても、同期していたパスキーは、新しい端末で同じアカウントにログインすると戻ります。", events:
                    path(0, .response)),
                .init(caption: "同期しないパスキーは、戻りません。別の端末やセキュリティキーに作っておいた、予備のパスキーを使います。", events:
                    path(0, .failure, isBlocked: true) + path(1, .response), startsNewPage: true),
                .init(caption: "どちらもない人のために、復旧の手順が要ります。メールのリンクだけで済む手順なら、メールを見られる攻撃者も入れます。", events: [
                    .text("who", "攻撃者"),
                    .text("way2", "メールのリンク"),
                    .mark(["who"], .failure),
                ] + path(2, .failure), startsNewPage: true),
                .init(caption: "保存しておいたコードと、メールのコードのように、2つの別々の方法で本人を確かめます。登録済みの連絡先すべてにも、知らせます。", events: [
                    .text("who", "攻撃者"),
                    .text("way2", "2つの方法"),
                    .mark(["way2"], .response),
                    .link(from: "who", to: "way2", .failure, isBlocked: true),
                    .text("check", "保存したコードがない"),
                    .mark(["check"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.6),
            ]
        )
    }()

    private static let limits = SequenceDiagram(
        participants: ["利用者の端末", "サーバー", "攻撃者"],
        steps: [
            .init(caption: "ログインの後は、パスキーではなく、セッションのCookieで利用者を見分けます。端末に入った不正なソフトは、これを盗めます。", events: [
                .message(from: 0, to: 1, "署名", tone: .request),
                .message(from: 1, to: 0, "Cookie", detail: "sid=k3v9", tone: .response),
                .message(from: 0, to: 2, "Cookieを盗まれる", tone: .failure),
            ]),
            .init(caption: "盗んだCookieは、別の端末でも使えます。サーバーは、パスキーをもう求めません。", events: [
                .message(from: 2, to: 1, "GET /account", detail: "sid=k3v9", tone: .failure),
                .message(from: 1, to: 2, "200", tone: .failure),
            ]),
            .init(caption: "重要な操作の前に、もう一度パスキーで確かめます。Cookieだけでは、署名を作れません。", events: [
                .message(from: 2, to: 1, "連絡先の変更", detail: "sid=k3v9", tone: .failure),
                .message(from: 1, to: 2, "署名を求める", tone: .response),
                .note(at: 2, "署名できない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let troubleshooting = BlockDiagram(
        blocks: [
            .init(id: "api", text: "1 APIがあるか", x: 0, width: 0.5, y: 0),
            .init(id: "apiNote", text: "", x: 0.52, width: 0.48, y: 0, style: .label),
            .init(id: "rp", text: "2 RP IDが合うか", x: 0, width: 0.5, y: 54),
            .init(id: "rpNote", text: "", x: 0.52, width: 0.48, y: 54, style: .label),
            .init(id: "key", text: "3 端末が署名したか", x: 0, width: 0.5, y: 108),
            .init(id: "keyNote", text: "", x: 0.52, width: 0.48, y: 108, style: .label),
            .init(id: "server", text: "4 サーバーの検証", x: 0, width: 0.5, y: 162),
            .init(id: "serverNote", text: "", x: 0.52, width: 0.48, y: 162, style: .label),
        ],
        steps: [
            .init(caption: "navigator.credentialsがなければ、HTTPで開いています。HTTPSか、localhostで開きます。", events: [
                .mark(["api"], .failure),
                .link(from: "api", to: "rp", .failure, isBlocked: true),
                .text("apiNote", "undefined"),
                .mark(["apiNote"], .failure),
            ]),
            .init(caption: "SecurityErrorなら、RP IDが、開いているページのドメインと合っていません。", events: [
                .mark(["api"], .response),
                .link(from: "api", to: "rp", .request),
                .mark(["rp"], .failure),
                .link(from: "rp", to: "key", .failure, isBlocked: true),
                .text("rpNote", "SecurityError"),
                .mark(["rpNote"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.45),
            .init(caption: "NotAllowedErrorは、取り消し、時間切れ、使えるパスキーがない場合の、どれでも同じです。画面では、別の方法を案内します。", events: [
                .mark(["api", "rp"], .response),
                .link(from: "api", to: "rp", .request),
                .link(from: "rp", to: "key", .request),
                .mark(["key"], .failure),
                .link(from: "key", to: "server", .failure, isBlocked: true),
                .text("keyNote", "NotAllowedError"),
                .mark(["keyNote"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.4),
            .init(caption: "署名が返ったのにログインできなければ、サーバーの検証で落ちています。どの項目で落ちたかを、ログに残します。", events: [
                .mark(["api", "rp", "key"], .response),
                .link(from: "api", to: "rp", .request),
                .link(from: "rp", to: "key", .request),
                .link(from: "key", to: "server", .request),
                .mark(["server"], .failure),
                .text("serverNote", "オリジン、チャレンジなど"),
                .mark(["serverNote"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.4),
        ]
    )
}
