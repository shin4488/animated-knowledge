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
        harvest.scene(id: "pk-harvest"),
        rawBody.scene(id: "pk-raw-body"),
    ]

    private static let why = SequenceDiagram(
        participants: ["自分", "第三者", "相手"],
        steps: [
            .init(caption: "共通鍵暗号では、相手にも同じ鍵が要ります。鍵を通信で送ると、途中で見た第三者も、データを読めます。", events: [
                .message(from: 0, to: 2, "共通鍵", tone: .request),
                .note(at: 1, "鍵をコピー", tone: .failure),
                .message(from: 2, to: 0, "暗号文", tone: .response),
                .note(at: 1, "読める", tone: .failure),
            ]),
            .init(caption: "公開鍵暗号では、組になる2つの鍵を作ります。送るのは公開鍵だけで、秘密鍵は手元から出しません。", events: [
                .note(at: 0, "2つの鍵を作る"),
                .message(from: 0, to: 2, "公開鍵", tone: .request),
                .note(at: 1, "公開鍵をコピー", tone: .waiting),
            ], startsNewPage: true),
            .init(caption: "相手は、公開鍵で暗号化して返します。元に戻す（復号する）には秘密鍵が要るので、途中で見た第三者には読めません。", events: [
                .note(at: 2, "公開鍵で暗号化"),
                .message(from: 2, to: 0, "暗号文", tone: .response),
                .note(at: 1, "読めない", tone: .waiting),
                .note(at: 0, "秘密鍵で復号", tone: .response),
            ]),
        ]
    )

    private static let twoUses = BlockDiagram(
        blocks: [
            .init(id: "title", text: "暗号化：内容を隠して送る", x: 0, width: 1, y: 0, style: .label),
            .init(id: "publicHead", text: "だれでも", x: 0, width: 0.4, y: 30, style: .label),
            .init(id: "public", text: "公開鍵", x: 0, width: 0.4, y: 56),
            .init(id: "publicWork", text: "", x: 0, width: 0.4, y: 100),
            .init(id: "privateHead", text: "鍵の持ち主", x: 0.6, width: 0.4, y: 30, style: .label),
            .init(id: "private", text: "秘密鍵", x: 0.6, width: 0.4, y: 56),
            .init(id: "privateWork", text: "", x: 0.6, width: 0.4, y: 100),
            .init(id: "result", text: "", x: 0, width: 1, y: 138, style: .label),
        ],
        steps: [
            .init(caption: "暗号化には、受け取る人の公開鍵を使います。だれでも暗号化でき、秘密鍵の持ち主だけが読めます。", events: [
                .mark(["public"], .request),
                .text("publicWork", "暗号化する"),
                .link(from: "publicWork", to: "privateWork", .request),
                .mark(["private"], .note),
                .text("privateWork", "復号する"),
                .text("result", "持ち主だけが読める"),
                .mark(["result"], .response),
            ], secondsPerEvent: 0.6),
            .init(caption: "署名には、作る人の秘密鍵を使います。だれでも公開鍵で検証でき、持ち主が作ったものだと分かります。", events: [
                .text("title", "電子署名：作った人を確かめる"),
                .mark(["private"], .note),
                .text("privateWork", "署名する"),
                .link(from: "privateWork", to: "publicWork", .request),
                .mark(["public"], .request),
                .text("publicWork", "検証する"),
                .text("result", "持ち主が作ったと分かる"),
                .mark(["result"], .response),
            ], startsNewPage: true, secondsPerEvent: 0.6),
            .init(caption: "隠すつもりで秘密鍵を使うと、公開鍵を持つ全員が元に戻せます。署名にも、内容を隠す働きはありません。", events: [
                .text("title", "取り違え：秘密鍵で隠そうとする"),
                .mark(["private"], .failure),
                .text("privateWork", "変換する"),
                .link(from: "privateWork", to: "publicWork", .failure),
                .mark(["public"], .failure),
                .text("publicWork", "元に戻る"),
                .text("result", "だれでも読める"),
                .mark(["result"], .failure),
            ], startsNewPage: true, secondsPerEvent: 0.6),
        ]
    )

    private static let hybrid = BlockDiagram(
        blocks: [
            .init(id: "sourceHead", text: "手元", x: 0, width: 0.36, y: 0, style: .label),
            .init(id: "targetHead", text: "送るもの", x: 0.64, width: 0.36, y: 0, style: .label),
            .init(id: "file", text: "ファイル 5MB", x: 0, width: 0.36, y: 28),
            .init(id: "fileKey", text: "", x: 0.37, width: 0.26, y: 6, style: .label),
            .init(id: "sealedFile", text: "", x: 0.64, width: 0.36, y: 28),
            .init(id: "key", text: "", x: 0, width: 0.36, y: 100),
            .init(id: "keyKey", text: "", x: 0.37, width: 0.26, y: 78, style: .label),
            .init(id: "sealedKey", text: "", x: 0.64, width: 0.36, y: 100),
        ],
        steps: [
            .init(caption: "RSAという公開鍵暗号で一度に暗号化できるのは、鍵の長さより小さいデータだけです。5MBのファイルは、直接には暗号化できません。", events: [
                .text("fileKey", "公開鍵"),
                .link(from: "file", to: "sealedFile", .failure, isBlocked: true),
                .text("sealedFile", "190バイトまで"),
                .mark(["sealedFile"], .failure),
            ]),
            .init(caption: "ファイルは、その場で作った共通鍵で暗号化します。共通鍵は32バイトなので、相手の公開鍵で暗号化できます。", events: [
                .text("key", "共通鍵 32B"),
                .mark(["key"], .note),
                .text("fileKey", "共通鍵"),
                .link(from: "file", to: "sealedFile", .request),
                .text("sealedFile", "暗号文 5MB"),
                .mark(["sealedFile"], .request),
                .text("keyKey", "公開鍵"),
                .link(from: "key", to: "sealedKey", .request),
                .text("sealedKey", "鍵の暗号文 256B"),
                .mark(["sealedKey"], .request),
            ], startsNewPage: true, secondsPerEvent: 0.5),
            .init(caption: "受け取った人は、秘密鍵で共通鍵を取り出し、その共通鍵でファイルを元に戻します。", events: [
                .text("sourceHead", "受け取ったもの"),
                .text("targetHead", "元に戻したもの"),
                .text("file", "暗号文 5MB"),
                .text("key", "鍵の暗号文 256B"),
                .text("keyKey", "秘密鍵"),
                .link(from: "key", to: "sealedKey", .response),
                .text("sealedKey", "共通鍵 32B"),
                .mark(["sealedKey"], .note),
                .text("fileKey", "共通鍵"),
                .link(from: "file", to: "sealedFile", .response),
                .text("sealedFile", "ファイル 5MB"),
                .mark(["sealedFile"], .response),
            ], startsNewPage: true, secondsPerEvent: 0.5),
        ]
    )

    /// p = 23、g = 5 の例。5^6 mod 23 = 8、5^15 mod 23 = 19、19^6 mod 23 = 8^15 mod 23 = 2
    private static let keyExchange = BlockDiagram(
        blocks: [
            .init(id: "public", text: "公開する数：23 と 5", x: 0.2, width: 0.6, y: 0),
            .init(id: "leftHead", text: "自分", x: 0, width: 0.4, y: 34, style: .label),
            .init(id: "rightHead", text: "相手", x: 0.6, width: 0.4, y: 34, style: .label),
            .init(id: "leftSecret", text: "秘密の数 6", x: 0, width: 0.4, y: 60),
            .init(id: "rightSecret", text: "秘密の数 15", x: 0.6, width: 0.4, y: 60),
            .init(id: "leftSent", text: "", x: 0, width: 0.4, y: 100),
            .init(id: "rightReceived", text: "", x: 0.6, width: 0.4, y: 100),
            .init(id: "leftReceived", text: "", x: 0, width: 0.4, y: 134),
            .init(id: "rightSent", text: "", x: 0.6, width: 0.4, y: 134),
            .init(id: "leftShared", text: "", x: 0, width: 0.4, y: 174),
            .init(id: "rightShared", text: "", x: 0.6, width: 0.4, y: 174),
        ],
        steps: [
            .init(caption: "5を、自分の秘密の数だけ掛け合わせ、23で割った余りを送ります。5の6乗の余りは8、5の15乗の余りは19です。", events: [
                .mark(["public"], .waiting),
                .mark(["leftSecret", "rightSecret"], .note),
                .text("leftSent", "送る数 8"),
                .text("rightSent", "送る数 19"),
                .mark(["leftSent", "rightSent"], .request),
                .link(from: "leftSent", to: "rightReceived", .request),
                .text("rightReceived", "届いた数 8"),
                .link(from: "rightSent", to: "leftReceived", .request),
                .text("leftReceived", "届いた数 19"),
            ], secondsPerEvent: 0.55),
            .init(caption: "届いた数を、自分の秘密の数だけ掛け合わせます。19の6乗も、8の15乗も、23で割った余りは2になります。", events: [
                .mark(["leftSecret", "leftReceived"], .note),
                .text("leftShared", "共通の値 2"),
                .mark(["leftShared"], .response),
                .mark(["rightSecret", "rightReceived"], .note),
                .text("rightShared", "共通の値 2"),
                .mark(["rightShared"], .response),
            ], secondsPerEvent: 0.6),
            .init(caption: "通信の途中で見えるのは、23、5、8、19だけです。実際の大きさの数では、今のコンピューターで秘密の数を求められません。", events: [
                .mark(["leftSecret", "rightSecret", "leftShared", "rightShared"], .response),
                .mark(["public", "leftSent", "rightSent", "leftReceived", "rightReceived"], .failure),
            ], secondsPerEvent: 1),
        ]
    )

    /// 攻撃者の秘密の数は 3。5^3 mod 23 = 10、自分とは 10^6 mod 23 = 6、相手とは 10^15 mod 23 = 5 を共有する
    private static let mitm = SequenceDiagram(
        participants: ["自分", "攻撃者", "相手"],
        steps: [
            .init(caption: "攻撃者は、2人が送った数を止め、自分で作った10を、代わりに両方へ送ります。", events: [
                .message(from: 0, to: 1, "8", tone: .request),
                .message(from: 1, to: 2, "10", detail: "8の代わり", tone: .failure),
                .message(from: 2, to: 1, "19", tone: .request),
                .message(from: 1, to: 0, "10", detail: "19の代わり", tone: .failure),
            ]),
            .init(caption: "2人は、それぞれ攻撃者と鍵を共有します。攻撃者は、読んでから暗号化し直して渡すため、2人とも気付けません。", events: [
                .note(at: 0, "共通の値 6"),
                .note(at: 2, "共通の値 5"),
                .note(at: 1, "6と5の両方を持つ", tone: .failure),
            ]),
            .init(caption: "送る数に、相手の署名を付けてもらいます。本物の公開鍵を持っていれば、すり替えられた数は検証に失敗します。", events: [
                .message(from: 2, to: 1, "19", detail: "＋相手の署名", tone: .request),
                .message(from: 1, to: 0, "10", detail: "＋相手の署名", tone: .failure),
                .note(at: 0, "検証に失敗し、中止", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let signature = BlockDiagram(
        blocks: [
            .init(id: "contentHead", text: "内容", x: 0, width: 0.18, y: 0, style: .label),
            .init(id: "content", text: "{\"id\":7,\"amount\":100}", x: 0.2, width: 0.8, y: 0),
            .init(id: "keyHead", text: "鍵", x: 0, width: 0.18, y: 36, style: .label),
            .init(id: "key", text: "持ち主の秘密鍵", x: 0.2, width: 0.8, y: 36),
            .init(id: "signatureHead", text: "署名", x: 0, width: 0.18, y: 90, style: .label),
            .init(id: "signature", text: "", x: 0.2, width: 0.8, y: 90),
            .init(id: "resultHead", text: "", x: 0, width: 0.18, y: 144, style: .label),
            .init(id: "result", text: "", x: 0.2, width: 0.8, y: 144),
        ],
        steps: [
            .init(caption: "内容と秘密鍵から、署名を計算します。Ed25519の署名は、内容の長さに関係なく64バイトです。", events: [
                .mark(["content"], .request),
                .mark(["key"], .note),
                .link(from: "key", to: "signature", .request),
                .text("signature", "8842d4382688…"),
                .mark(["signature"], .request),
            ]),
            .init(caption: "受け取った人は、内容、署名、公開鍵の3つで検証します。組になる秘密鍵で作られ、内容が同じなら成功します。", events: [
                .text("key", "持ち主の公開鍵"),
                .text("signature", "8842d4382688…"),
                .text("resultHead", "検証"),
                .mark(["content", "key", "signature"], .request),
                .link(from: "signature", to: "result", .response),
                .text("result", "成功"),
                .mark(["result"], .response),
            ], startsNewPage: true),
            .init(caption: "金額を1文字変えると、同じ署名では失敗します。書き換えた人は、秘密鍵がないので、署名を作り直せません。", events: [
                .text("key", "持ち主の公開鍵"),
                .text("signature", "8842d4382688…"),
                .text("resultHead", "検証"),
                .text("content", "{\"id\":7,\"amount\":900}"),
                .mark(["content"], .failure),
                .link(from: "signature", to: "result", .failure),
                .text("result", "失敗"),
                .mark(["result"], .failure),
            ], startsNewPage: true),
            .init(caption: "内容が同じでも、別の人の公開鍵では失敗します。公開鍵がだれのものかを間違えると、結果の意味がなくなります。", events: [
                .text("key", "別の人の公開鍵"),
                .text("signature", "8842d4382688…"),
                .text("resultHead", "検証"),
                .mark(["key"], .failure),
                .link(from: "signature", to: "result", .failure),
                .text("result", "失敗"),
                .mark(["result"], .failure),
            ], startsNewPage: true),
        ]
    )

    private static let replay = SequenceDiagram(
        participants: ["決済サービス", "第三者", "自分のAPI"],
        steps: [
            .init(caption: "決済サービスが、入金の通知に署名を付けて送ります。第三者は、ログなどから、この通知のコピーを手に入れました。", events: [
                .message(from: 0, to: 2, "番号7：入金100円", detail: "＋署名", tone: .request),
                .note(at: 2, "検証に成功\n残高 +100円", tone: .response),
                .note(at: 1, "コピーを入手", tone: .failure),
            ]),
            .init(caption: "コピーをそのまま送ると、内容も署名も同じなので、検証は成功します。何度でも、残高が増えます。", events: [
                .message(from: 1, to: 2, "同じ通知", detail: "＋同じ署名", tone: .failure),
                .note(at: 2, "検証に成功\n残高 +100円", tone: .failure),
            ]),
            .init(caption: "署名の対象に入っている番号と時刻も確かめます。処理済みの番号や、古い時刻の通知は、処理しません。", events: [
                .message(from: 1, to: 2, "同じ通知", detail: "＋同じ署名", tone: .failure),
                .note(at: 2, "番号7は処理済み", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let sizes = KeySizeDiagram(
        rows: [
            .init(name: "RSA-2048", publicKeyBytes: 256, signatureBytes: 256, step: 0),
            .init(name: "RSA-3072", publicKeyBytes: 384, signatureBytes: 384, step: 0),
            .init(name: "P-256", publicKeyBytes: 64, signatureBytes: 64, step: 1),
            .init(name: "Ed25519", publicKeyBytes: 32, signatureBytes: 64, step: 1),
            .init(name: "ML-DSA-65", publicKeyBytes: 1952, signatureBytes: 3309, step: 2),
        ],
        captions: [
            "RSAの鍵と署名は、同じ大きさです。強さを上げるために鍵を長くすると、署名も長くなり、計算も遅くなります。",
            "ECDSA（P-256）とEd25519は、楕円曲線という計算を使います。64バイト以下で、RSA-3072と同じ程度の強さです。",
            "量子コンピューターに備えたML-DSAは、大きくなります。鍵や署名を保存する列や、ヘッダーの上限を確かめておきます。",
        ]
    )

    private static let ssh = SequenceDiagram(
        participants: ["手元のPC", "サーバー"],
        steps: [
            .init(caption: "先に、手元のPCがサーバーを確かめます。サーバーの署名を、known_hostsというファイルに記録した公開鍵で検証します。", events: [
                .message(from: 0, to: 1, "接続する", tone: .request),
                .message(from: 1, to: 0, "サーバーの公開鍵", detail: "＋サーバーの署名", tone: .response),
                .note(at: 0, "known_hostsと一致", tone: .response),
            ]),
            .init(caption: "次に、サーバーが利用者を確かめます。手元の秘密鍵で作った署名を、authorized_keysに登録した公開鍵で検証します。", events: [
                .note(at: 0, "この接続だけの値に署名"),
                .message(from: 0, to: 1, "利用者の公開鍵", detail: "＋利用者の署名", tone: .request),
                .note(at: 1, "authorized_keysと一致", tone: .response),
                .message(from: 1, to: 0, "ログインを許可", tone: .response),
            ]),
            .init(caption: "サーバーの公開鍵が、記録と違うと接続を止めます。作り直したのか、別のサーバーなのかを、管理者に確かめます。", events: [
                .message(from: 0, to: 1, "接続する", tone: .request),
                .message(from: 1, to: 0, "記録と違う公開鍵", tone: .failure),
                .note(at: 0, "警告を出し、中止する", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let harvest = TimelineDiagram(
        groups: [
            .init(title: "鍵交換：今日の通信の内容", lanes: [
                .init(name: "攻撃者", segments: [
                    .init(start: 0, end: 1.6, label: "記録", color: .orange),
                    .init(start: 1.6, end: 6, label: "保存しておく", color: .gray, style: .waiting),
                    .init(start: 6, end: 10, label: "解読できる", color: .red),
                ]),
                .init(name: "守る期間", segments: [
                    .init(start: 0, end: 10, label: "秘密にしたい期間（例：10年）", color: .blue),
                ]),
            ], result: "期間の途中で読まれる"),
            .init(title: "署名：今日のログイン", lanes: [
                .init(name: "ログイン", segments: [
                    .init(start: 0, end: 1.6, label: "検証", color: .green),
                ]),
                .init(name: "偽造", segments: [
                    .init(start: 6, end: 10, label: "できるようになる", color: .red),
                ]),
            ], result: "それまでに替える"),
        ],
        steps: [
            .init(caption: "暗号化された通信を、今は読めなくても、記録しておくことはできます。", group: 0, until: 1.6, motion: 1),
            .init(caption: "将来、記録した鍵交換を解読できるようになると、過去の内容も読まれます。長く秘密にする通信ほど、早い移行が必要です。", group: 0, until: 10, motion: 3),
            .init(caption: "ログインの署名は、その場の検証で役目が終わります。偽造できるようになる前に、方式を替えれば間に合います。", group: 1, until: 10, motion: 3),
        ],
        end: 10,
        axisLabel: "年（解読できる時期は、仮の値）"
    )

    private static let rawBody = BlockDiagram(
        blocks: [
            .init(id: "receivedHead", text: "受け取った内容（24バイト）", x: 0, width: 1, y: 0, style: .label),
            .init(id: "received", text: "{\"id\": 7, \"amount\": 100}", x: 0, width: 1, y: 26),
            .init(id: "rebuiltHead", text: "", x: 0.53, width: 0.47, y: 64, style: .label),
            .init(id: "rebuilt", text: "", x: 0, width: 1, y: 100),
            .init(id: "result", text: "", x: 0.25, width: 0.5, y: 154),
        ],
        steps: [
            .init(caption: "通知をJSON.parseで読み込み、JSON.stringifyで戻しました。値は同じでも、空白が消え、21バイトになります。", events: [
                .link(from: "received", to: "rebuilt", .request),
                .text("rebuiltHead", "読み込んで戻す（21バイト）"),
                .text("rebuilt", "{\"id\":7,\"amount\":100}"),
                .mark(["rebuilt"], .note),
            ]),
            .init(caption: "署名は、送った側のバイト列に対して作られています。空白だけの違いでも、検証に失敗します。", events: [
                .link(from: "rebuilt", to: "result", .failure),
                .text("result", "検証に失敗"),
                .mark(["result"], .failure),
            ]),
            .init(caption: "受け取ったバイト列を、そのまま検証します。成功を確かめてから、JSONとして読み込みます。", events: [
                .text("rebuiltHead", "変えずに使う"),
                .text("rebuilt", "{\"id\": 7, \"amount\": 100}"),
                .link(from: "received", to: "rebuilt", .response),
                .mark(["received", "rebuilt"], .response),
                .link(from: "rebuilt", to: "result", .response),
                .text("result", "検証に成功"),
                .mark(["result"], .response),
            ], startsNewPage: true),
        ]
    )
}
