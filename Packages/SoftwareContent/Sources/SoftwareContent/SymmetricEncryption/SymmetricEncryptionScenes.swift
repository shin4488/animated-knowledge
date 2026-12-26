import KnowledgeUI
import SwiftUI

/// 共通鍵暗号の記事に差し込むアニメーション。暗号文、タグ、検索用の値は、実験用の鍵を使って Node.js 24 で計算したもの
enum SymmetricEncryptionScenes {
    static let all: [KnowledgeScene] = [
        why.scene(id: "aes-why"),
        roundTrip.scene(id: "aes-round-trip"),
        pattern.scene(id: "aes-ecb"),
        nonceReuse.scene(id: "aes-nonce-reuse"),
        tampering.scene(id: "aes-tampering"),
        rowSwap.scene(id: "aes-row-swap"),
        format.scene(id: "aes-format"),
        search.scene(id: "aes-search"),
        envelope.scene(id: "aes-envelope"),
        rotation.scene(id: "aes-rotation"),
        troubleshooting.scene(id: "aes-troubleshooting"),
    ]

    private static let why = BlockDiagram(
        blocks: [
            .init(id: "title", text: "そのまま保存する", x: 0, width: 1, y: 0, style: .label),
            .init(id: "storedHead", text: "データベース", x: 0, width: 0.45, y: 28, style: .label),
            .init(id: "stored", text: "090-0000-0000", x: 0, width: 0.45, y: 54),
            .init(id: "leakedHead", text: "漏れたバックアップ", x: 0.55, width: 0.45, y: 28, style: .label),
            .init(id: "leaked", text: "", x: 0.55, width: 0.45, y: 54),
            .init(id: "keyHead", text: "", x: 0, width: 0.45, y: 104, style: .label),
            .init(id: "key", text: "", x: 0, width: 0.45, y: 130),
            .init(id: "appHead", text: "", x: 0.55, width: 0.45, y: 104, style: .label),
            .init(id: "app", text: "", x: 0.55, width: 0.45, y: 130),
        ],
        steps: [
            .init(caption: "電話番号をそのまま保存すると、バックアップのファイルが漏れただけで読まれます。", events: [
                .link(from: "stored", to: "leaked", .failure),
                .text("leaked", "090-0000-0000"),
                .mark(["leaked"], .failure),
            ]),
            .init(caption: "暗号化して保存し、鍵は別の場所に置きます。漏れたのがデータだけなら、内容は読めません。", events: [
                .text("title", "暗号化して、鍵を別の場所に置く"),
                .text("stored", "82af21dc2e67…"),
                .text("keyHead", "鍵の保管場所"),
                .text("key", "鍵"),
                .mark(["key"], .note),
                .link(from: "stored", to: "leaked", .waiting),
                .text("leaked", "82af21dc2e67…"),
                .mark(["leaked"], .response),
            ], startsNewPage: true, secondsPerEvent: 0.6),
            .init(caption: "アプリは、鍵を使って元に戻します。アプリを乗っ取られたり、権限の確認が漏れていたりすると、暗号化していても読まれます。", events: [
                .text("appHead", "アプリ"),
                .link(from: "key", to: "app", .note),
                .link(from: "stored", to: "app", .request),
                .text("app", "090-0000-0000"),
                .mark(["app"], .note),
            ], secondsPerEvent: 0.6),
        ]
    )

    private static let roundTrip: BlockDiagram = {
        let encrypt: [BlockDiagram.Event] = [
            .text("operation", "AES-256で暗号化"),
            .link(from: "plain", to: "operation", .request),
            .link(from: "key", to: "operation", .note),
            .mark(["operation"], .request),
            .link(from: "operation", to: "cipher", .request),
            .text("cipher", "82af21dc2e67058a8f7b66705a"),
            .mark(["cipher"], .request),
        ]
        return BlockDiagram(
            blocks: [
                .init(id: "plainHead", text: "平文（元のデータ）", x: 0, width: 0.46, y: 0, style: .label),
                .init(id: "plain", text: "090-0000-0000", x: 0, width: 0.46, y: 26),
                .init(id: "keyHead", text: "鍵（32バイトの乱数）", x: 0.54, width: 0.46, y: 0, style: .label),
                .init(id: "key", text: "3f9a…（例）", x: 0.54, width: 0.46, y: 26),
                .init(id: "operation", text: "", x: 0.2, width: 0.6, y: 82),
                .init(id: "cipherHead", text: "暗号文", x: 0, width: 0.18, y: 138, style: .label),
                .init(id: "cipher", text: "", x: 0.2, width: 0.8, y: 138),
            ],
            steps: [
                .init(caption: "平文と鍵を渡すと、暗号文になります。暗号文だけを見ても、元の内容は分かりません。", events: encrypt, secondsPerEvent: 0.5),
                .init(caption: "復号には、同じ鍵を使います。暗号化する側と復号する側の両方が、同じ鍵を持っている必要があります。", events: [
                    .text("plainHead", "暗号文"),
                    .text("plain", "82af21dc2e67…"),
                    .text("keyHead", "同じ鍵"),
                    .text("cipherHead", "平文"),
                    .text("operation", "AES-256で復号"),
                    .link(from: "plain", to: "operation", .request),
                    .link(from: "key", to: "operation", .note),
                    .mark(["operation"], .request),
                    .link(from: "operation", to: "cipher", .response),
                    .text("cipher", "090-0000-0000"),
                    .mark(["cipher"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.5),
                .init(caption: "鍵が1ビットでも違えば、元に戻りません。逆に、鍵をなくすと、作った本人にも戻せません。", events: [
                    .text("plainHead", "暗号文"),
                    .text("plain", "82af21dc2e67…"),
                    .text("keyHead", "違う鍵"),
                    .text("key", "3f9b…（例）"),
                    .text("cipherHead", "平文"),
                    .text("operation", "AES-256で復号"),
                    .link(from: "plain", to: "operation", .request),
                    .link(from: "key", to: "operation", .failure),
                    .mark(["key"], .failure),
                    .link(from: "operation", to: "cipher", .failure, isBlocked: true),
                    .text("cipher", "元に戻せない"),
                    .mark(["cipher"], .failure),
                ], startsNewPage: true, secondsPerEvent: 0.5),
            ]
        )
    }()

    /// 文字の部分は 0x28、背景は 0xe6 を16個並べた253ブロックを、同じ鍵の AES-256 で実際に暗号化した結果
    private static let pattern = BlockPatternDiagram(
        original: .init(title: "元のデータ", rows: [
            "e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6",
            "e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6",
            "e6e6e6e6282828e6e62828282828e6e628282828e6e6e6",
            "e6e6e628e6e6e628e628e6e6e6e6e628e6e6e6e6e6e6e6",
            "e6e6e628e6e6e628e628e6e6e6e6e628e6e6e6e6e6e6e6",
            "e6e6e62828282828e628282828e6e6e6282828e6e6e6e6",
            "e6e6e628e6e6e628e628e6e6e6e6e6e6e6e6e628e6e6e6",
            "e6e6e628e6e6e628e628e6e6e6e6e6e6e6e6e628e6e6e6",
            "e6e6e628e6e6e628e62828282828e628282828e6e6e6e6",
            "e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6",
            "e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6e6",
        ], result: "253ブロック、値は2種類", tone: .waiting),
        encrypted: [
            .init(title: "ECBで暗号化", rows: [
                "4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a",
                "4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a",
                "4a4a4a4acccccc4a4acccccccccc4a4acccccccc4a4a4a",
                "4a4a4acc4a4a4acc4acc4a4a4a4a4acc4a4a4a4a4a4a4a",
                "4a4a4acc4a4a4acc4acc4a4a4a4a4acc4a4a4a4a4a4a4a",
                "4a4a4acccccccccc4acccccccc4a4a4acccccc4a4a4a4a",
                "4a4a4acc4a4a4acc4acc4a4a4a4a4a4a4a4a4acc4a4a4a",
                "4a4a4acc4a4a4acc4acc4a4a4a4a4a4a4a4a4acc4a4a4a",
                "4a4a4acc4a4a4acc4acccccccccc4acccccccc4a4a4a4a",
                "4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a",
                "4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a4a",
            ], result: "暗号文も2種類", tone: .failure),
            .init(title: "GCMで暗号化", rows: [
                "137ffaf60ce16017ffd4321257d5b522e8500d6c9383ee",
                "c5d762815ef2d68e95d906d4a84681c09443cbc9836227",
                "df35f119b1d46953f5f7a6e7f0dbd464c9a54de9c1b64c",
                "d767b5bc7174f5e3547d56913c6513859b6a9c6275af32",
                "3fa12fab09ccbcf25179cad911dd919e946c62ac7e6da7",
                "ace6628f5e3302800f606de8ad19de8463556d2ecaf06f",
                "0373b5c9b672c0b9aeb5d23f8fe5b5d2fab66715b8a348",
                "971e47d411a7ccdfe3adba651af1f676cb3a234b1593e6",
                "f0ffa0220d2ce7483e1d9ec58353b992de27d2d5e43982",
                "6b374c68a06ffb21c0196cbf85f54e12a709d004388cf8",
                "4e692ca14cea06ab6245ba7312dca053d2ad94bac3183a",
            ], result: "253個すべて違う", tone: .response),
        ],
        captions: [
            "「AES」という文字を、明るいブロックと暗いブロックで描いたデータです。同じ色のマスは、中身も同じです。",
            "ECBは、ブロックを1つずつ、同じ鍵で別々に暗号化します。同じ中身は同じ暗号文になるため、鍵がなくても文字が読めます。",
            "GCMは、ブロックごとに違う値を混ぜます。同じ中身でも暗号文がすべて変わり、模様は残りません。",
        ]
    )

    private static let nonceReuse: BlockDiagram = {
        let rows = [("stream", "バイト列"), ("plain1", "平文1"), ("cipher1", "暗号文1"), ("plain2", "平文2"), ("cipher2", "暗号文2")]
        func ids(_ row: String) -> [String] { (0 ..< 4).map { "\(row)\($0)" } }
        func fill(_ row: String, _ values: [String]) -> [BlockDiagram.Event] { zip(ids(row), values).map { .text($0, $1) } }
        let stream = ["b2", "96", "11", "f1"], cipher1 = ["f3", "d7", "50", "b0"], cipher2 = ["85", "a5", "28", "c0"]
        return BlockDiagram(
            blocks: [.init(id: "title", text: "ノンスAで暗号化", x: 0, width: 1, y: 0, style: .label)]
                + rows.enumerated().flatMap { index, row -> [BlockDiagram.Block] in
                    let y = 28 + CGFloat(index) * 34
                    return [.init(id: row.0, text: row.1, x: 0, width: 0.26, y: y, style: .label)]
                        + (0 ..< 4).map { .init(id: "\(row.0)\($0)", text: "", x: 0.28 + Double($0) * 0.182, width: 0.17, y: y) }
                },
            steps: [
                .init(caption: "AES-GCMは、鍵とノンスから使い捨てのバイト列を作り、平文と1バイトずつ混ぜて暗号文にします。平文1は「AAAA」です。", events:
                    fill("stream", stream) + [.mark(ids("stream"), .note)]
                        + fill("plain1", ["A", "A", "A", "A"]) + fill("cipher1", cipher1) + [.mark(ids("cipher1"), .request)],
                    secondsPerEvent: 0.2),
                .init(caption: "別の平文に同じ鍵とノンスを使うと、同じバイト列がもう一度使われます。平文2は、暗証番号の「7391」です。", events:
                    [.text("title", "同じノンスAで、別の平文を暗号化"), .mark(ids("stream"), .failure)]
                        + fill("plain2", ["7", "3", "9", "1"]) + fill("cipher2", cipher2) + [.mark(ids("cipher2"), .request)],
                    secondsPerEvent: 0.3),
                .init(caption: "平文1を知っている人は、暗号文1と合わせてバイト列を計算できます。そのバイト列を使うと、鍵がなくても暗証番号を読めます。", events:
                    [.text("title", "平文1と2つの暗号文だけを知っている人")]
                        + fill("plain1", ["A", "A", "A", "A"]) + fill("cipher1", cipher1) + fill("cipher2", cipher2)
                        + [.mark(ids("plain1") + ids("cipher1") + ids("cipher2"), .note)]
                        + fill("stream", stream) + [.mark(ids("stream"), .failure)]
                        + fill("plain2", ["7", "3", "9", "1"]) + [.mark(ids("plain2"), .failure)],
                    startsNewPage: true, secondsPerEvent: 0.3),
            ]
        )
    }()

    private static let tampering = BlockDiagram(
        blocks: [
            .init(id: "title", text: "暗号化だけの方式（CTR）", x: 0, width: 1, y: 0, style: .label),
            .init(id: "sentHead", text: "暗号文", x: 0, width: 0.2, y: 28, style: .label),
            .init(id: "sentA", text: "52843643d18189", x: 0.22, width: 0.42, y: 28),
            .init(id: "sentB", text: "b2", x: 0.66, width: 0.12, y: 28),
            .init(id: "sentC", text: "c38c", x: 0.8, width: 0.2, y: 28),
            .init(id: "tagHead", text: "", x: 0, width: 0.2, y: 62, style: .label),
            .init(id: "tag", text: "", x: 0.22, width: 0.78, y: 62),
            .init(id: "changedHead", text: "", x: 0, width: 0.2, y: 112, style: .label),
            .init(id: "changedA", text: "", x: 0.22, width: 0.42, y: 112),
            .init(id: "changedB", text: "", x: 0.66, width: 0.12, y: 112),
            .init(id: "changedC", text: "", x: 0.8, width: 0.2, y: 112),
            .init(id: "resultHead", text: "", x: 0, width: 0.2, y: 162, style: .label),
            .init(id: "result", text: "", x: 0.22, width: 0.78, y: 162),
        ],
        steps: [
            .init(caption: "「amount=100」を暗号化しました。暗号文を手に入れた第三者が、鍵を知らないまま、1ビットだけ変えます。", events: [
                .text("changedHead", "変更後"),
                .text("changedA", "52843643d18189"),
                .text("changedB", "ba"),
                .text("changedC", "c38c"),
                .link(from: "sentB", to: "changedB", .failure),
                .mark(["changedB"], .failure),
            ], secondsPerEvent: 0.5),
            .init(caption: "復号は成功し、金額は900になります。暗号化だけでは、書き換えられたことに気付けません。", events: [
                .text("resultHead", "復号"),
                .link(from: "changedB", to: "result", .failure),
                .text("result", "amount=900"),
                .mark(["result"], .failure),
            ], secondsPerEvent: 0.6),
            .init(caption: "AES-GCMは、暗号文と鍵から、確認用の値（タグ）も作ります。復号するときに計算し直し、一致しなければエラーにします。", events: [
                .text("title", "認証付き暗号（AES-GCM）"),
                .text("sentA", "d3fb7e84702308"),
                .text("sentB", "8b"),
                .text("sentC", "927b"),
                .text("tagHead", "タグ"),
                .text("tag", "16バイトの確認用の値"),
                .mark(["tag"], .response),
                .text("changedHead", "変更後"),
                .text("changedA", "d3fb7e84702308"),
                .text("changedB", "83"),
                .text("changedC", "927b"),
                .mark(["changedB"], .failure),
                .text("resultHead", "復号"),
                .link(from: "changedB", to: "result", .response, isBlocked: true),
                .text("result", "エラー（内容は返さない）"),
                .mark(["result"], .response),
            ], startsNewPage: true, secondsPerEvent: 0.35),
        ]
    )

    private static let rowSwap: BlockDiagram = {
        let saved: [BlockDiagram.Event] = [.text("cipher42", "1318408d…"), .text("cipher77", "98b780d1…")]
        return BlockDiagram(
            blocks: [
                .init(id: "userHead", text: "利用者", x: 0, width: 0.18, y: 0, style: .label),
                .init(id: "cipherHead", text: "口座番号の暗号文", x: 0.22, width: 0.38, y: 0, style: .label),
                .init(id: "plainHead", text: "復号した結果", x: 0.66, width: 0.34, y: 0, style: .label),
                .init(id: "user42", text: "42", x: 0, width: 0.18, y: 28),
                .init(id: "cipher42", text: "e45e0f35…", x: 0.22, width: 0.38, y: 28),
                .init(id: "plain42", text: "", x: 0.66, width: 0.34, y: 28),
                .init(id: "user77", text: "77", x: 0, width: 0.18, y: 86),
                .init(id: "cipher77", text: "76c582b3…", x: 0.22, width: 0.38, y: 86),
                .init(id: "plain77", text: "", x: 0.66, width: 0.34, y: 86),
                .init(id: "aad", text: "", x: 0, width: 1, y: 122, style: .label),
            ],
            steps: [
                .init(caption: "データベースに書き込める人が、利用者77の暗号文を、利用者42の行にコピーしました。暗号文の中身は変えていません。", events: [
                    .link(from: "cipher77", to: "cipher42", .failure),
                    .text("cipher42", "76c582b3…"),
                    .mark(["cipher42"], .failure),
                ]),
                .init(caption: "タグは正しいので、復号は成功します。利用者42への振り込みが、利用者77の口座に入ります。", events: [
                    .link(from: "cipher42", to: "plain42", .failure),
                    .text("plain42", "77の口座"),
                    .mark(["plain42"], .failure),
                ]),
                .init(caption: "暗号化するときに「どの行の、どの列か」も渡しておきます。コピーした暗号文は、行の番号が合わず、復号に失敗します。", events: saved + [
                    .text("aad", "追加データ：users:42:account、users:77:account"),
                    .mark(["aad"], .response),
                    .link(from: "cipher77", to: "cipher42", .failure),
                    .text("cipher42", "98b780d1…"),
                    .mark(["cipher42"], .failure),
                    .link(from: "cipher42", to: "plain42", .response, isBlocked: true),
                    .text("plain42", "エラー"),
                    .mark(["plain42"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.6),
            ]
        )
    }()

    private static let format: BlockDiagram = {
        let parts = [
            ("version", "鍵の番号", "01", "1バイト", 0.0, 0.17),
            ("nonce", "ノンス", "1b4d99…", "12バイト", 0.19, 0.24),
            ("cipher", "暗号文", "82af21…", "平文と同じ", 0.45, 0.26),
            ("tag", "タグ", "9538c1…", "16バイト", 0.73, 0.27),
        ]
        func show(_ index: Int, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            let part = parts[index]
            return [.text("\(part.0)Name", part.1), .text(part.0, part.2), .mark([part.0], tone), .text("\(part.0)Size", part.3)]
        }
        return BlockDiagram(
            blocks: parts.flatMap { part -> [BlockDiagram.Block] in
                [
                    .init(id: "\(part.0)Name", text: "", x: part.4, width: part.5, y: 0, style: .label),
                    .init(id: part.0, text: "", x: part.4, width: part.5, y: 26),
                    .init(id: "\(part.0)Size", text: "", x: part.4, width: part.5, y: 54, style: .label),
                ]
            } + [.init(id: "total", text: "", x: 0, width: 1, y: 90, style: .label)],
            steps: [
                .init(caption: "暗号文と、確認用のタグを保存します。GCMの暗号文は、平文と同じ長さです。", events: show(2, .request) + show(3, .response), secondsPerEvent: 0.35),
                .init(caption: "復号には、暗号化したときのノンスも必要です。秘密の値ではないので、暗号文と並べて保存します。", events: show(1, .note), secondsPerEvent: 0.5),
                .init(caption: "先頭に、どの鍵で暗号化したかを示す番号を付けます。鍵を替えた後も、古いデータに使う鍵が分かります。", events: show(0, .note) + [
                    .text("total", "13バイトの電話番号なら、合計42バイト"),
                ], secondsPerEvent: 0.5),
            ]
        )
    }()

    private static let search: BlockDiagram = {
        func row(_ index: Int, _ cipher: String, y: CGFloat) -> [BlockDiagram.Block] {
            [
                .init(id: "id\(index)", text: "\(index)", x: 0, width: 0.12, y: y),
                .init(id: "cipher\(index)", text: cipher, x: 0.15, width: 0.4, y: y),
                .init(id: "index\(index)", text: "", x: 0.58, width: 0.42, y: y),
            ]
        }
        let indexed: [BlockDiagram.Event] = [
            .text("indexHead", "検索用の値（HMAC）"), .text("index1", "7c13c169…"), .text("index2", "e05e37c9…"),
        ]
        return BlockDiagram(
            blocks: [
                .init(id: "query", text: "090-0000-0000 を探す", x: 0, width: 1, y: 0),
                .init(id: "sent", text: "", x: 0, width: 1, y: 28, style: .label),
                .init(id: "idHead", text: "id", x: 0, width: 0.12, y: 62, style: .label),
                .init(id: "cipherHead", text: "電話番号の暗号文", x: 0.15, width: 0.4, y: 62, style: .label),
                .init(id: "indexHead", text: "", x: 0.58, width: 0.42, y: 62, style: .label),
            ] + row(1, "82af21dc…", y: 88) + row(2, "b42ed2b2…", y: 122) + [
                .init(id: "result", text: "", x: 0, width: 1, y: 156, style: .label),
            ],
            steps: [
                .init(caption: "探す番号を暗号化して比べても、見つかりません。ノンスが毎回違うため、同じ番号でも別の暗号文になります。", events: [
                    .text("sent", "暗号化すると 70819c03…"),
                    .mark(["query"], .request),
                    .mark(["cipher1", "cipher2"], .waiting),
                    .text("result", "0件"),
                    .mark(["result"], .failure),
                ]),
                .init(caption: "そこで、別の鍵を使って計算したハッシュ（HMAC）を、検索用の列に入れます。同じ番号からは、いつも同じ値ができます。", events: indexed.map { $0 } + [
                    .mark(["index1", "index2"], .note),
                    .text("sent", "HMACを計算すると 7c13c169…"),
                    .mark(["query"], .request),
                    .mark(["index1", "id1"], .response),
                    .text("result", "id=1 が見つかる"),
                    .mark(["result"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.6),
                .init(caption: "HMACの順番は、電話番号の順番とは関係がありません。「090で始まる」のような前方一致や、並べ替えはできません。", events: indexed + [
                    .text("query", "090 で始まる番号を探す"),
                    .mark(["query"], .request),
                    .mark(["index1", "index2"], .waiting),
                    .text("result", "探せない"),
                    .mark(["result"], .failure),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let envelope = SequenceDiagram(
        participants: ["KMS", "アプリ", "データベース"],
        steps: [
            .init(caption: "アプリは、データを暗号化する鍵（データキー）をKMSに要求します。KMSは、鍵と、それをKMSの鍵で暗号化したものを返します。", events: [
                .message(from: 1, to: 0, "データキーを要求", tone: .request),
                .message(from: 0, to: 1, "データキー", detail: "＋暗号化した鍵", tone: .response),
            ]),
            .init(caption: "データキーでデータを暗号化し、暗号文と、暗号化した鍵を並べて保存します。元のデータキーは、使い終わったら捨てます。", events: [
                .note(at: 1, "データを暗号化"),
                .message(from: 1, to: 2, "暗号文", detail: "＋暗号化した鍵", tone: .request),
                .note(at: 1, "データキーを捨てる"),
            ]),
            .init(caption: "読むときは、暗号化した鍵をKMSに送ります。KMSは、権限を確かめてからデータキーを返します。だれがいつ使ったかも残ります。", events: [
                .message(from: 2, to: 1, "暗号文", detail: "＋暗号化した鍵", tone: .response),
                .message(from: 1, to: 0, "暗号化した鍵", tone: .request),
                .note(at: 0, "権限を確認し、記録する"),
                .message(from: 0, to: 1, "データキー", tone: .response),
                .note(at: 1, "データを復号", tone: .response),
            ], startsNewPage: true, secondsPerEvent: 0.7),
        ]
    )

    private static let rotation: BlockDiagram = {
        let rows = (1 ... 4).map { "row\($0)" }
        return BlockDiagram(
            blocks: [
                .init(id: "keyHead", text: "アプリが使える鍵", x: 0, width: 0.42, y: 0, style: .label),
                .init(id: "key1", text: "v1", x: 0, width: 0.2, y: 28),
                .init(id: "key2", text: "", x: 0.22, width: 0.2, y: 28),
                .init(id: "state", text: "", x: 0, width: 0.42, y: 62, style: .label),
                .init(id: "rowHead", text: "保存したデータ", x: 0.54, width: 0.46, y: 0, style: .label),
            ] + rows.enumerated().map { index, id in
                .init(id: id, text: index < 3 ? "v1の暗号文" : "", x: 0.54, width: 0.46, y: 28 + CGFloat(index) * 32)
            },
            steps: [
                .init(caption: "新しい鍵（v2）を、古い鍵（v1）に足します。まず、すべてのサーバーが両方で復号できる状態にします。", events: [
                    .mark(["key1"], .request),
                    .text("key2", "v2"),
                    .mark(["key2"], .note),
                    .text("state", "復号：v1とv2"),
                ]),
                .init(caption: "次に、新しく書くデータだけをv2で暗号化します。読むときは、データの先頭の番号で鍵を選びます。", events: [
                    .text("state", "暗号化：v2"),
                    .text("row4", "v2の暗号文"),
                    .link(from: "key2", to: "row4", .response),
                    .mark(["row4", "key2"], .response),
                ]),
                .init(caption: "古いデータを少しずつ読み、v2で書き直します。v1のデータがなくなったことを確かめてから、v1の鍵を消します。", events: [
                    .text("row1", "v2の暗号文"), .mark(["row1"], .response),
                    .text("row2", "v2の暗号文"), .mark(["row2"], .response),
                    .text("row3", "v2の暗号文"), .mark(["row3"], .response),
                    .text("key1", ""),
                    .text("state", "v1は0件"),
                ], secondsPerEvent: 0.5),
            ]
        )
    }()

    private static let troubleshooting: BlockDiagram = {
        let checks = [("length", "1 長さ"), ("key", "2 鍵のバージョン"), ("aad", "3 追加データ")]
        func found(_ index: Int, _ result: String, _ cause: String) -> [BlockDiagram.Event] {
            (0 ..< index).flatMap { previous -> [BlockDiagram.Event] in
                [.text("\(checks[previous].0)Result", "合っている"), .mark([checks[previous].0, "\(checks[previous].0)Result"], .response)]
            } + [
                .text("\(checks[index].0)Result", result),
                .mark([checks[index].0, "\(checks[index].0)Result"], .failure),
                .text("cause", cause),
                .mark(["cause"], .failure),
            ]
        }
        return BlockDiagram(
            blocks: [.init(id: "error", text: "復号でエラー：理由は書かれていない", x: 0, width: 1, y: 0)]
                + checks.enumerated().flatMap { index, check -> [BlockDiagram.Block] in
                    let y = 42 + CGFloat(index) * 36
                    return [
                        .init(id: check.0, text: check.1, x: 0, width: 0.4, y: y),
                        .init(id: "\(check.0)Result", text: "", x: 0.44, width: 0.56, y: y, style: .label),
                    ]
                } + [.init(id: "cause", text: "", x: 0, width: 1, y: 156)],
            steps: [
                .init(caption: "最初に長さを見ます。42バイトのはずが40バイトなら切れています。74バイトなら、途中で文字列に変換されて壊れています。", events: [
                    .mark(["error"], .failure),
                ] + found(0, "42のはずが74バイト", "バイト列を、文字列として扱った")),
                .init(caption: "長さが合っていれば、鍵を疑います。環境ごとに鍵が違うのに、本番のデータを検証環境で読んだ場合などです。", events: [
                    .mark(["error"], .failure),
                ] + found(1, "この環境にないバージョン", "暗号化したときと違う鍵"), startsNewPage: true),
                .init(caption: "鍵も合っていれば、追加データを比べます。行の番号や列の名前の書き方が、暗号化したときと変わっていないかを見ます。", events: [
                    .mark(["error"], .failure),
                ] + found(2, "user:42 と users:42", "渡した文字が、1文字違う"), startsNewPage: true),
            ]
        )
    }()
}
