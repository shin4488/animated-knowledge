import KnowledgeUI
import SwiftUI

/// 公開鍵暗号の記事に差し込むアニメーション。署名の値と、鍵や署名の大きさは、実験用の鍵を使って Node.js 24 で計算したもの
enum PublicKeyScenes {
    static let all: [KnowledgeScene] = [
        why.scene(id: "pk-why"),
        twoUses.scene(id: "pk-two-uses"),
        hybrid.scene(id: "pk-hybrid"),
        keyExchange.scene(id: "pk-key-exchange"),
        mitm.scene(id: "pk-mitm"),
        signature.scene(id: "pk-sign"),
        replay.scene(id: "pk-replay"),
        sizes.scene(id: "pk-sizes"),
        ssh.scene(id: "pk-ssh"),
        commit.scene(id: "pk-commit"),
        harvest.scene(id: "pk-harvest"),
        rawBody.scene(id: "pk-raw-body"),
    ]

    private static let why = SequenceDiagram(
        participants: ["自分\n受け取る側", "第三者\n通信をのぞく人", "相手\n送る側"],
        steps: [
            .init(caption: "共通鍵暗号では、相手にも同じ鍵が要ります。", events: [
                .marker("鍵が1つの場合（共通鍵暗号）"),
                .note(at: 0, "初めて通信する相手にも、\n先に鍵を渡す"),
                .message(from: 0, to: 2, "共通鍵", detail: "データを隠すときも戻すときも使う", tone: .request),
                .note(at: 1, "同じ鍵をコピーできる", tone: .failure),
                .message(from: 2, to: 0, "暗号文", detail: "共通鍵で隠したデータ", tone: .response),
                .note(at: 1, "コピーした鍵で戻す\n→ 読める", tone: .failure),
            ]),
            .init(caption: "公開鍵暗号では、片方の鍵だけを送ります。", events: [
                .marker("鍵が2つの場合（公開鍵暗号）"),
                .note(at: 0, "組になる2つの鍵を作る\n公開鍵：隠すための鍵\n秘密鍵：元に戻すための鍵"),
                .message(from: 0, to: 2, "公開鍵", detail: "秘密鍵は送らず、手元に残す", tone: .request),
                .note(at: 1, "公開鍵はコピーできる", tone: .waiting),
            ], startsNewPage: true),
            .init(caption: "元に戻せるのは、秘密鍵を持つ人だけです。", events: [
                .note(at: 2, "公開鍵で隠す（暗号化）"),
                .message(from: 2, to: 0, "暗号文", tone: .response),
                .note(at: 1, "公開鍵では戻せない\n→ 読めない", tone: .waiting),
                .note(at: 0, "秘密鍵で戻す（復号）\n→ 読める", tone: .response),
            ]),
        ]
    )

    private static let twoUses = BlockDiagram(
        blocks: [
            .init(id: "title", text: "1. 暗号化：内容を隠して送る", x: 0, width: 1, y: 0, style: .label),
            .init(id: "publicHead", text: "だれでも\n公開鍵を持てる", x: 0, width: 0.4, y: 28, style: .label, lines: 2),
            .init(id: "privateHead", text: "鍵の持ち主\n秘密鍵も持つ", x: 0.6, width: 0.4, y: 28, style: .label, lines: 2),
            .init(id: "publicTop", text: "内容", x: 0, width: 0.4, y: 74),
            .init(id: "privateTop", text: "", x: 0.6, width: 0.4, y: 74),
            .init(id: "publicBottom", text: "", x: 0, width: 0.4, y: 158),
            .init(id: "privateBottom", text: "", x: 0.6, width: 0.4, y: 158),
            .init(id: "result", text: "", x: 0, width: 1, y: 196, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "暗号化では、先に公開鍵を使います。", events: [
                .together([.link(from: "publicTop", to: "publicBottom", .request, label: "公開鍵で隠す"), .text("publicBottom", "暗号文", .request)]),
                .together([.link(from: "publicBottom", to: "privateBottom", .request, label: "送る"), .text("privateBottom", "暗号文", .request)]),
                .together([.link(from: "privateBottom", to: "privateTop", .response, label: "秘密鍵で\n元に戻す（復号）"), .text("privateTop", "内容", .response)]),
                .text("result", "だれでも隠せるが、\n読めるのは秘密鍵の持ち主だけ", .response),
            ]),
            .init(caption: "署名では、先に秘密鍵を使います。", events: [
                .text("title", "2. 電子署名：作った人を確かめる"),
                .text("publicTop", ""),
                .text("privateTop", "内容"),
                .together([.link(from: "privateTop", to: "privateBottom", .request, label: "秘密鍵で\n署名を作る"), .text("privateBottom", "内容 ＋ 署名", .request)]),
                .together([.link(from: "privateBottom", to: "publicBottom", .request, label: "送る"), .text("publicBottom", "内容 ＋ 署名", .request)]),
                .together([.link(from: "publicBottom", to: "publicTop", .response, label: "公開鍵で\n確かめる（検証）"), .text("publicTop", "本物", .response)]),
                .text("result", "だれでも、持ち主が作ったと確かめられる\n（内容は隠れない）", .response),
            ], startsNewPage: true),
            .init(caption: "隠すつもりで秘密鍵を使うのは、間違いです。", events: [
                .text("title", "間違い：秘密鍵で隠そうとする"),
                .text("publicTop", ""),
                .text("privateTop", "内容"),
                .together([.link(from: "privateTop", to: "privateBottom", .failure, label: "秘密鍵で変換"), .text("privateBottom", "変換した値", .failure)]),
                .together([.link(from: "privateBottom", to: "publicBottom", .failure, label: "送る"), .text("publicBottom", "変換した値", .failure)]),
                .together([.link(from: "publicBottom", to: "publicTop", .failure, label: "公開鍵で\n元に戻せる"), .text("publicTop", "内容", .failure)]),
                .text("result", "公開鍵はだれでも持てるので、\n全員に読まれる", .failure),
            ], startsNewPage: true),
        ]
    )

    private static let hybrid = BlockDiagram(
        blocks: [
            .init(id: "title", text: "公開鍵暗号（RSA）だけで暗号化する", x: 0, width: 1, y: 0, style: .label),
            .init(id: "sourceHead", text: "手元", x: 0, width: 0.36, y: 28, style: .label),
            .init(id: "targetHead", text: "送るもの", x: 0.64, width: 0.36, y: 28, style: .label),
            .init(id: "file", text: "ファイル\n5MB", x: 0, width: 0.36, y: 54, lines: 2),
            .init(id: "sealedFile", text: "", x: 0.64, width: 0.36, y: 54, lines: 2),
            .init(id: "key", text: "", x: 0, width: 0.36, y: 124, lines: 2),
            .init(id: "sealedKey", text: "", x: 0.64, width: 0.36, y: 124, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 178, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "RSAは、鍵より長いデータを暗号化できません。", events: [
                .link(from: "file", to: "sealedFile", .failure, label: "公開鍵で", isBlocked: true),
                .text("sealedFile", "暗号化\nできない", .failure),
                .text("result", "一度に暗号化できるのは190バイトまで\n（鍵が2048ビットのRSA-2048の場合）", .failure),
            ]),
            .init(caption: "ファイルは共通鍵で、共通鍵は公開鍵で隠します。", events: [
                .text("title", "共通鍵と組み合わせる：送る側"),
                .text("key", "共通鍵\n32バイト", .note),
                .together([.link(from: "file", to: "sealedFile", .request, label: "共通鍵で"), .text("sealedFile", "暗号文\n5MB", .request)]),
                .together([.link(from: "key", to: "sealedKey", .request, label: "公開鍵で"), .text("sealedKey", "鍵の暗号文\n256バイト", .request)]),
                .text("result", "その場で作った共通鍵は短いので、\n相手の公開鍵で暗号化できる", .response),
            ], startsNewPage: true),
            .init(caption: "受け取った人は、先に共通鍵を取り出します。", events: [
                .text("title", "共通鍵と組み合わせる：受け取る側"),
                .text("sourceHead", "届いたもの"),
                .text("targetHead", "元に戻したもの"),
                .text("file", "暗号文\n5MB"),
                .text("key", "鍵の暗号文\n256バイト"),
                .together([.link(from: "key", to: "sealedKey", .response, label: "1. 秘密鍵で"), .text("sealedKey", "共通鍵\n32バイト", .note)]),
                .together([.link(from: "file", to: "sealedFile", .response, label: "2. 共通鍵で"), .text("sealedFile", "ファイル\n5MB", .response)]),
                .text("result", "共通鍵を取り出せるのは、\n秘密鍵を持つ人だけ", .response),
            ], startsNewPage: true),
        ]
    )

    /// p = 23、g = 5 の例。5^6 mod 23 = 8、5^15 mod 23 = 19、19^6 mod 23 = 8^15 mod 23 = 2
    private static let keyExchange = BlockDiagram(
        blocks: [
            .init(id: "title", text: "鍵交換：共通の鍵を、送らずに作る（小さい数の例）", x: 0, width: 1, y: 0, style: .label),
            .init(id: "public", text: "だれに見られてもよい数：5 と 23", x: 0, width: 1, y: 28),
            .init(id: "leftHead", text: "自分", x: 0, width: 0.4, y: 60, style: .label),
            .init(id: "rightHead", text: "相手", x: 0.6, width: 0.4, y: 60, style: .label),
            .init(id: "leftSecret", text: "", x: 0, width: 0.4, y: 86),
            .init(id: "rightSecret", text: "", x: 0.6, width: 0.4, y: 86),
            .init(id: "leftWork", text: "", x: 0, width: 0.4, y: 116, style: .note, lines: 2),
            .init(id: "rightWork", text: "", x: 0.6, width: 0.4, y: 116, style: .note, lines: 2),
            .init(id: "leftSent", text: "", x: 0, width: 0.4, y: 162),
            .init(id: "rightReceived", text: "", x: 0.6, width: 0.4, y: 162),
            .init(id: "leftReceived", text: "", x: 0, width: 0.4, y: 200),
            .init(id: "rightSent", text: "", x: 0.6, width: 0.4, y: 200),
            .init(id: "leftWork2", text: "", x: 0, width: 0.4, y: 234, style: .note, lines: 2),
            .init(id: "rightWork2", text: "", x: 0.6, width: 0.4, y: 234, style: .note, lines: 2),
            .init(id: "leftShared", text: "", x: 0, width: 0.4, y: 280),
            .init(id: "rightShared", text: "", x: 0.6, width: 0.4, y: 280),
            .init(id: "result", text: "", x: 0, width: 1, y: 314, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "秘密の数は送らず、計算した結果だけを送ります。", events: [
                .together([.text("leftSecret", "秘密の数 6", .note), .text("rightSecret", "秘密の数 15", .note)]),
                .together([.text("leftWork", "5を6回掛け合わせ\n23で割った余り"), .text("rightWork", "5を15回掛け合わせ\n23で割った余り")]),
                .together([.text("leftSent", "8", .request), .text("rightSent", "19", .request)]),
                .together([.link(from: "leftSent", to: "rightReceived", .request, label: "送る"), .text("rightReceived", "8", .request)]),
                .together([.link(from: "rightSent", to: "leftReceived", .request, label: "送る"), .text("leftReceived", "19", .request)]),
            ]),
            .init(caption: "届いた数で、同じ計算をもう一度します。", events: [
                .together([.text("leftWork2", "19を6回掛け合わせ\n23で割った余り"), .text("rightWork2", "8を15回掛け合わせ\n23で割った余り")]),
                .together([.text("leftShared", "2", .response), .text("rightShared", "2", .response)]),
                .text("result", "2を送っていないのに、同じ値になった\n→ 鍵を作る関数（HKDFなど）で、共通の鍵にする", .response),
            ]),
            .init(caption: "今のコンピューターでは、秘密の数を求められません。", events: [
                .together([
                    .mark(["public", "leftSent", "rightSent", "leftReceived", "rightReceived"], .failure),
                    .text("result", "第三者に見えるのは、5、23、8、19だけ", .failure),
                ]),
                .text("result", "第三者に見えるのは、5、23、8、19だけ\n→ 実際の大きな数では、秘密の数を計算できない", .response),
            ]),
        ]
    )

    /// 攻撃者の秘密の数は 13。5^13 mod 23 = 21、自分とは 21^6 mod 23 = 18、相手とは 21^15 mod 23 = 7 を共有する。pk-key-exchange に出る数と重ならない値を選んでいる
    private static let mitm = SequenceDiagram(
        participants: ["自分\n鍵を共有したい", "攻撃者\n通信の途中にいる", "相手\n鍵を共有したい"],
        steps: [
            .init(caption: "攻撃者が、2人の間に入り込みます。", events: [
                .marker("鍵交換で送る数を、すり替える"),
                .message(from: 0, to: 1, "8", detail: "自分が送った数", tone: .request),
                .message(from: 1, to: 2, "21", detail: "8を止め、\n攻撃者の数を渡す", tone: .failure),
                .message(from: 2, to: 1, "19", detail: "相手が送った数", tone: .request),
                .message(from: 1, to: 0, "21", detail: "19を止め、\n攻撃者の数を渡す", tone: .failure),
            ]),
            .init(caption: "2人は、攻撃者と鍵を共有してしまいます。", events: [
                .marker("届いた数から、鍵を作る"),
                .note(at: 0, "共通の値は18\n→ 鍵Aを作る"),
                .note(at: 2, "共通の値は7\n→ 鍵Bを作る"),
                .note(at: 1, "21を計算した秘密の数を持つ\n→ 鍵Aも鍵Bも作れる", tone: .failure),
                .message(from: 0, to: 1, "データ", detail: "鍵Aで暗号化", tone: .request),
                .note(at: 1, "開いて読み、\n鍵Bで暗号化し直す", tone: .failure),
                .message(from: 1, to: 2, "データ", detail: "鍵Bで暗号化", tone: .failure),
                .note(at: 2, "正しく開ける\n→ 気付けない", tone: .waiting),
            ], startsNewPage: true),
            .init(caption: "相手の署名があれば、すり替えに気付けます。", events: [
                .marker("送る数に、相手の署名を付ける場合"),
                .note(at: 0, "相手の公開鍵は、前もって手に入れる\n（届いたものは、すり替えられるため）"),
                .message(from: 2, to: 1, "19", detail: "＋19への署名", tone: .request),
                .note(at: 1, "相手の秘密鍵がなく、\n21への署名は作れない", tone: .failure),
                .message(from: 1, to: 0, "21", detail: "＋19への署名", tone: .failure),
                .note(at: 0, "数と署名が合わない\n→ 接続をやめる", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let signature: BlockDiagram = {
        func verify(_ result: String, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            [
                .together([.link(from: "content", to: "work", .request), .link(from: "signature", to: "work", .request), .link(from: "key", to: "work", .request)]),
                .together([.link(from: "work", to: "result", tone), .text("result", result, tone)]),
            ]
        }
        let received: [BlockDiagram.Event] = [
            .text("keyHead", "公開鍵"), .text("key", "持ち主の公開鍵"), .text("signatureHead", "署名"), .text("signature", "8842d4382688…"),
            .text("work", "検証"),
        ]
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "作る側：秘密鍵で署名を作る", x: 0, width: 1, y: 0, style: .label),
                .init(id: "contentHead", text: "内容", x: 0, width: 0.53, y: 26, style: .label),
                .init(id: "content", text: "{\"id\":7,\"amount\":100}", x: 0, width: 0.53, y: 50),
                .init(id: "signatureHead", text: "", x: 0, width: 0.53, y: 82, style: .label),
                .init(id: "signature", text: "", x: 0, width: 0.53, y: 106),
                .init(id: "keyHead", text: "秘密鍵", x: 0, width: 0.53, y: 138, style: .label),
                .init(id: "key", text: "持ち主の秘密鍵", x: 0, width: 0.53, y: 162),
                .init(id: "work", text: "署名を計算", x: 0.68, width: 0.32, y: 106),
                .init(id: "result", text: "", x: 0.68, width: 0.32, y: 162),
                .init(id: "note", text: "", x: 0, width: 1, y: 200, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "署名は、内容と秘密鍵から計算した値です。", events: [
                    .together([.link(from: "content", to: "work", .request), .mark(["content"], .request)]),
                    .together([.link(from: "key", to: "work", .note), .mark(["key"], .note)]),
                    .together([.link(from: "work", to: "signature", .response), .text("signatureHead", "署名"), .text("signature", "8842d4382688…", .response)]),
                    .text("note", "内容が長くても、署名は64バイト\n（Ed25519という方式の場合）"),
                ]),
                .init(caption: "受け取った側は、公開鍵で確かめます。", events: [
                    .text("title", "受け取る側：公開鍵で確かめる（検証）"),
                ] + received + verify("成功", .response) + [
                    .text("note", "持ち主の秘密鍵で作られ、\n内容も変わっていないと分かる", .response),
                ], startsNewPage: true),
                .init(caption: "内容が1文字でも変わると、検証に失敗します。", events: [
                    .text("title", "途中で、金額を900に書き換えられた場合"),
                ] + received + [
                    .text("content", "{\"id\":7,\"amount\":900}", .failure),
                ] + verify("失敗", .failure) + [
                    .text("note", "書き換えた人は秘密鍵がなく、\n900に合う署名を作れない", .failure),
                ], startsNewPage: true),
                .init(caption: "使う公開鍵を間違えても、検証に失敗します。", events: [
                    .text("title", "別の人の公開鍵で確かめた場合"),
                ] + received + [
                    .text("key", "別の人の公開鍵", .failure),
                ] + verify("失敗", .failure) + [
                    .text("note", "作った秘密鍵と、組になっていない\n→ だれの公開鍵かを、先に確かめておく", .failure),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let replay = SequenceDiagram(
        participants: ["決済サービス\n通知を送る", "第三者\n通知を悪用する", "自分のAPI\n通知を受け取る"],
        steps: [
            .init(caption: "本物の通知が、第三者にも渡りました。", events: [
                .marker("署名だけを確かめる場合"),
                .message(from: 0, to: 2, "番号7、送信時刻、入金100円", detail: "＋決済サービスの署名", tone: .request),
                .note(at: 2, "署名の検証に成功\n残高に100円を足す", tone: .response),
                .note(at: 1, "ログなどから、\n通知のコピーを入手", tone: .failure),
            ]),
            .init(caption: "コピーを送るだけで、検証に成功します。", events: [
                .message(from: 1, to: 2, "同じ通知", detail: "＋同じ署名", tone: .failure),
                .note(at: 2, "検証に成功、2回目と気付かず\nまた100円を足す\n→ 送られるたびに増える", tone: .failure),
            ]),
            .init(caption: "署名のほかに、番号と時刻も確かめます。", events: [
                .marker("番号と送信時刻も確かめる場合"),
                .message(from: 1, to: 2, "同じ通知", detail: "＋同じ署名", tone: .failure),
                .note(at: 2, "番号7は処理済み\n→ 残高を変えない", tone: .response),
                .note(at: 2, "送信時刻が古い通知も\n処理しない", tone: .response),
                .note(at: 1, "番号や時刻を変えると、\n署名が合わなくなる", tone: .waiting),
            ], startsNewPage: true),
        ]
    )

    private static let sizes = KeySizeDiagram(groups: [
        .init(
            title: "RSA", rows: [
                .init(name: "RSA-2048", strength: 112, publicKeyBytes: 256, signatureBytes: 256),
                .init(name: "RSA-3072", strength: 128, publicKeyBytes: 384, signatureBytes: 384),
            ],
            note: "強くするほど鍵も署名も長く、\n計算も遅くなる", tone: .note,
            caption: "RSAは、鍵を長くして強くします。"
        ),
        .init(
            title: "楕円曲線という計算を使う方式", rows: [
                .init(name: "P-256", strength: 128, publicKeyBytes: 64, signatureBytes: 64),
                .init(name: "P-384", strength: 192, publicKeyBytes: 96, signatureBytes: 96),
            ],
            note: "P-384は、RSA-3072より\n短いのに、強い", tone: .response,
            caption: "楕円曲線の方式は、短い鍵で強くできます。"
        ),
        .init(
            title: "量子コンピューターに備えた方式", rows: [
                .init(name: "ML-DSA-65", publicKeyBytes: 1952, signatureBytes: 3309),
            ],
            note: "大きいので、データベースの列やHTTPヘッダーの\n上限に収まるかを確かめておく", tone: .note, isNoteBelow: true,
            caption: "新しい方式に替えると、大きくなります。"
        ),
    ])

    private static let ssh = SequenceDiagram(
        participants: ["手元のPC\n利用者", "サーバー\n操作する相手"],
        steps: [
            .init(caption: "先に、つなぐ相手が本物かを確かめます。", events: [
                .marker("1. PCが、サーバーを確かめる"),
                .note(at: 0, "known_hostsというファイル：\n前に記録したサーバーの公開鍵"),
                .message(from: 0, to: 1, "SSHで接続したい", tone: .request),
                .message(from: 1, to: 0, "サーバーの公開鍵", detail: "＋サーバーの署名", tone: .response),
                .note(at: 0, "記録した公開鍵と同じで、\n署名も合う → 本物", tone: .response),
            ]),
            .init(caption: "次に、サーバーが利用者を確かめます。", events: [
                .marker("2. サーバーが、利用者を確かめる（公開鍵認証）"),
                .note(at: 1, "authorized_keysというファイル：\n前に登録した利用者の公開鍵"),
                .note(at: 0, "この接続だけの値に、\n手元の秘密鍵で署名する\n→ 別の接続では使えない"),
                .message(from: 0, to: 1, "利用者の公開鍵", detail: "＋利用者の署名", tone: .request),
                .note(at: 1, "登録した公開鍵と同じで、\n署名も合う → 本人", tone: .response),
                .message(from: 1, to: 0, "ログインを許可", tone: .response),
            ], startsNewPage: true),
            .init(caption: "記録と違うときは、つなぎません。", events: [
                .marker("サーバーの公開鍵が、記録と違う場合"),
                .message(from: 0, to: 1, "SSHで接続したい", tone: .request),
                .message(from: 1, to: 0, "記録と違う公開鍵", tone: .failure),
                .note(at: 0, "警告を出し、\n接続を止める", tone: .failure),
                .note(at: 0, "作り直したサーバーか、\n別のサーバーかもしれない\n→ 管理者に確かめる"),
            ], startsNewPage: true),
        ]
    )

    private static let commit = SequenceDiagram(
        participants: ["別の人\n花子ではない", "Git\n変更を記録する", "レビューする人\n作者を確かめる"],
        steps: [
            .init(caption: "作者の名前とメールアドレスは、自由に設定できます。", events: [
                .marker("作者の名前だけを見る場合"),
                .note(at: 0, "作者の名前を、花子に設定", tone: .failure),
                .message(from: 0, to: 1, "コミット", detail: "変更の記録\n作者：花子", tone: .failure),
                .message(from: 1, to: 2, "コミット", detail: "作者：花子", tone: .failure),
                .note(at: 2, "花子が作ったように見える", tone: .failure),
            ]),
            .init(caption: "署名があれば、作った人を確かめられます。", events: [
                .marker("署名も確かめる場合"),
                .note(at: 2, "花子の公開鍵を、\n前もって登録しておく"),
                .message(from: 1, to: 2, "コミット", detail: "作者：花子\n＋花子の署名", tone: .response),
                .note(at: 2, "登録した公開鍵で検証に成功\n→ 花子が作った", tone: .response),
            ], startsNewPage: true),
            .init(caption: "名前だけを変えても、署名は付けられません。", events: [
                .note(at: 0, "花子の秘密鍵がなく、\n花子の署名を作れない", tone: .failure),
                .message(from: 1, to: 2, "コミット", detail: "作者：花子\n署名なし", tone: .failure),
                .note(at: 2, "名前が花子でも、\n花子が作ったとは認めない", tone: .response),
            ]),
        ]
    )

    private static let harvest = TimelineDiagram(
        groups: [
            .init(title: "今日の通信（鍵交換）", lanes: [
                .init(name: "時期", segments: [
                    .init(start: 0, end: 6, label: "大きな量子コンピューターなし", color: .gray, style: .waiting),
                    .init(start: 6, end: 10, label: "できた後", color: .orange),
                ]),
                .init(name: "秘密鍵", segments: [
                    .init(start: 0, end: 6, label: "公開鍵から計算できない", color: .gray, style: .waiting),
                    .init(start: 6, end: 10, label: "計算できる", color: .red),
                ]),
                .init(name: "攻撃者", segments: [
                    .init(start: 0, end: 2.4, label: "通信を記録", color: .orange),
                    .init(start: 2.4, end: 6, label: "まだ読めない", color: .gray, style: .waiting),
                    .init(start: 6, end: 10, label: "過去の分も読める", color: .red),
                ]),
                .init(name: "守る期間", segments: [
                    .init(start: 0, end: 10, label: "秘密にしたい期間（例：10年）", color: .blue),
                ]),
            ], result: "期間の途中で読まれる"),
            .init(title: "今日のログイン（署名）", lanes: [
                .init(name: "ログイン", segments: [
                    .init(start: 0, end: 2.4, label: "署名を検証", color: .green),
                    .init(start: 2.4, end: 6, label: "ここで役目は終わり", color: .green, style: .text),
                ]),
                .init(name: "偽造", segments: [
                    .init(start: 0, end: 6, label: "署名を偽造できない", color: .gray, style: .waiting),
                    .init(start: 6, end: 10, label: "偽造できる", color: .red),
                ]),
            ]),
            .init(title: "対策：量子コンピューターに備えた方式へ替える", lanes: [
                .init(name: "鍵交換", segments: [
                    .init(start: 0, end: 10, label: "長く秘密にする通信ほど早く替える", color: .green, style: .text),
                ]),
                .init(name: "署名", segments: [
                    .init(start: 0, end: 10, label: "署名を偽造できるようになる前に替える", color: .green, style: .text),
                ]),
            ]),
        ],
        steps: [
            .init(caption: "今は読めない通信も、記録しておけます。", group: 0, until: 6),
            .init(caption: "量子コンピューターができると、読まれます。", group: 0, until: 10),
            .init(caption: "ログインの署名は、その場で役目が終わります。", group: 1, until: 10),
            .init(caption: "急ぐ順番は、鍵交換と署名で違います。", group: 2, until: 10),
        ],
        end: 10,
        axisLabel: "年（できる時期は、仮の値）"
    )

    private static let rawBody = BlockDiagram(
        blocks: [
            .init(id: "title", text: "間違い：読み込んでから検証する", x: 0, width: 1, y: 0, style: .label),
            .init(id: "receivedHead", text: "届いた通知（JSON）", x: 0, width: 0.62, y: 26, style: .label),
            .init(id: "received", text: "{\"id\": 7, \"amount\": 100}\n24バイト", x: 0, width: 0.62, y: 50, lines: 2),
            .init(id: "signatureHead", text: "届いた署名", x: 0.67, width: 0.33, y: 26, style: .label),
            .init(id: "signature", text: "この24バイト\nから作った値", x: 0.67, width: 0.33, y: 50, lines: 2),
            .init(id: "rebuilt", text: "", x: 0, width: 0.62, y: 146, lines: 2),
            .init(id: "result", text: "", x: 0.36, width: 0.6, y: 222),
            .init(id: "note", text: "", x: 0, width: 1, y: 254, style: .note),
        ],
        steps: [
            .init(caption: "読み込んで文字列に戻すと、空白が消えます。", events: [
                .together([
                    .link(from: "received", to: "rebuilt", .request, label: "JSON.parseで読み込み\nJSON.stringifyで戻す"),
                    .text("rebuilt", "{\"id\":7,\"amount\":100}\n空白が消えて21バイト", .note),
                ]),
            ]),
            .init(caption: "署名を作ったときと違う内容では、失敗します。", events: [
                .together([.link(from: "rebuilt", to: "result", .failure), .link(from: "signature", to: "result", .failure)]),
                .text("result", "検証に失敗（理由は返らない）", .failure),
                .text("note", "意味は同じでも、バイト列が違う", .failure),
            ]),
            .init(caption: "変換する前の内容で、先に検証します。", events: [
                .text("title", "正しい：届いたまま検証する"),
                .together([.link(from: "received", to: "result", .response, label: "そのまま渡す"), .link(from: "signature", to: "result", .response)]),
                .text("result", "検証に成功", .response),
                .text("note", "成功した後で、JSONとして読み込む", .response),
            ], startsNewPage: true),
        ]
    )
}
