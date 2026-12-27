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
            .init(id: "title", text: "そのまま保存した場合", x: 0, width: 1, y: 0, style: .label),
            .init(id: "storedHead", text: "データベース\n本番の環境", x: 0, width: 0.4, y: 26, style: .label, lines: 2),
            .init(id: "stored", text: "090-0000-0000", x: 0, width: 0.4, y: 68),
            .init(id: "leakedHead", text: "漏れたバックアップ\n本番より守りが弱い", x: 0.6, width: 0.4, y: 26, style: .label, lines: 2),
            .init(id: "leaked", text: "", x: 0.6, width: 0.4, y: 68),
            .init(id: "leakedNote", text: "", x: 0.6, width: 0.4, y: 98, style: .note),
            .init(id: "keyHead", text: "", x: 0, width: 0.4, y: 146, style: .label),
            .init(id: "key", text: "", x: 0, width: 0.4, y: 170),
            .init(id: "appHead", text: "", x: 0.6, width: 0.4, y: 146, style: .label),
            .init(id: "app", text: "", x: 0.6, width: 0.4, y: 170),
            .init(id: "appNote", text: "", x: 0.6, width: 0.4, y: 200, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "バックアップやログが漏れると、読まれます。", events: [
                .together([.link(from: "stored", to: "leaked", .failure, label: "複製"), .text("leaked", "090-0000-0000", .failure)]),
                .text("leakedNote", "だれでも読める", .failure),
            ]),
            .init(caption: "漏れたのがデータだけなら、読まれません。", events: [
                .text("title", "暗号化して、鍵を別の場所に置いた場合"),
                .text("stored", "82af21dc2e67…"),
                .together([.text("keyHead", "鍵の保管場所"), .text("key", "鍵", .note)]),
                .together([.link(from: "stored", to: "leaked", .waiting, label: "複製"), .text("leaked", "82af21dc2e67…", .response)]),
                .text("leakedNote", "鍵がなく、読めない", .response),
            ], startsNewPage: true),
            .init(caption: "アプリは、鍵を使って元に戻します。", events: [
                .together([.text("appHead", "アプリ"), .text("app", " ")]),
                .link(from: "stored", to: "app", .request, label: "暗号文"),
                .together([.link(from: "key", to: "app", .note, label: "鍵"), .text("app", "090-0000-0000", .response)]),
                .text("appNote", "鍵があるので読める", .response),
            ]),
            .init(caption: "アプリの乗っ取りや、権限の確認漏れは防げません。", events: [
                .text("appHead", "乗っ取られたアプリ", .failure),
                .mark(["app"], .failure),
                .text("appNote", "暗号化していても、\n読まれる", .failure),
            ]),
        ]
    )

    private static let roundTrip = BlockDiagram(
        blocks: [
            .init(id: "title", text: "読めない形に変える（暗号化）", x: 0, width: 1, y: 0, style: .label),
            .init(id: "sourceHead", text: "平文（元のデータ）", x: 0, width: 0.46, y: 28, style: .label),
            .init(id: "source", text: "090-0000-0000", x: 0, width: 0.46, y: 52),
            .init(id: "keyHead", text: "鍵（32バイトの乱数）", x: 0.54, width: 0.46, y: 28, style: .label),
            .init(id: "key", text: "3f9a…（例）", x: 0.54, width: 0.46, y: 52),
            .init(id: "operation", text: "AES-256で暗号化\n32バイトの鍵を使うAES", x: 0.2, width: 0.6, y: 112, lines: 2),
            .init(id: "output", text: "", x: 0.1, width: 0.8, y: 186),
            .init(id: "note", text: "", x: 0, width: 1, y: 220, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "平文と鍵を合わせて、暗号文を作ります。", events: [
                .link(from: "source", to: "operation", .request),
                .together([.link(from: "key", to: "operation", .note), .mark(["key"], .note)]),
                .together([.link(from: "operation", to: "output", .request), .text("output", "82af21dc2e67058a8f7b66705a", .request)]),
                .text("note", "暗号文\n→ これだけを見ても、内容は分からない"),
            ]),
            .init(caption: "暗号化に使った鍵と同じ鍵で、元に戻します。", events: [
                .text("title", "元に戻す（復号）"),
                .text("sourceHead", "暗号文"),
                .text("source", "82af21dc2e67…"),
                .text("keyHead", "暗号化したときと同じ鍵"),
                .text("operation", "AES-256で復号"),
                .link(from: "source", to: "operation", .request),
                .together([.link(from: "key", to: "operation", .note), .mark(["key"], .note)]),
                .together([.link(from: "operation", to: "output", .response), .text("output", "090-0000-0000", .response)]),
                .text("note", "暗号化する側と復号する側の\n両方が、同じ鍵を持つ", .response),
            ], startsNewPage: true),
            .init(caption: "鍵をなくすと、作った本人にも戻せません。", events: [
                .text("title", "違う鍵で復号した場合"),
                .text("sourceHead", "暗号文"),
                .text("source", "82af21dc2e67…"),
                .text("keyHead", "1ビットだけ違う鍵"),
                .text("operation", "AES-256で復号"),
                .text("key", "3f9b…（例）", .failure),
                .together([.link(from: "source", to: "operation", .request), .link(from: "key", to: "operation", .failure)]),
                .together([.link(from: "operation", to: "output", .failure, isBlocked: true), .text("output", "元に戻せない", .failure)]),
                .text("note", "わずかに違う鍵でも戻せない\n→ 鍵をなくすと、だれも読めなくなる", .failure),
            ], startsNewPage: true),
        ]
    )

    /// 文字の部分は 0x28、背景は 0xe6 を16個並べた253ブロックを、同じ鍵の AES-256 で実際に暗号化した結果
    private static let pattern = BlockPatternDiagram(
        pictures: [
            .init(title: "元のデータ", rows: [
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
            ], note: "1マス ＝ 16バイト（1ブロック）\nAESは、1マスずつ暗号化する\n同じ色のマスは、中身も同じ", result: "中身は2種類だけ", tone: .waiting,
                caption: "明るいマスと暗いマスで描いた、文字のデータです。"),
            .init(title: "ECBで暗号化：どのマスも、同じ鍵で別々に変える", rows: [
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
            ], note: "同じ中身は、いつも同じ暗号文", result: "鍵がなくても、文字が読める", tone: .failure,
                caption: "ECBでは、元のデータの模様が残ります。"),
            .init(title: "GCMで暗号化：マスごとに、違う値を混ぜる", rows: [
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
            ], note: "同じ中身でも、すべて違う暗号文", result: "模様が残らず、読めない", tone: .response,
                caption: "GCMでは、模様が残りません。"),
        ],
        samples: [[(0, 0), (0, 1), (0, 2)], [(2, 4), (2, 5), (2, 6)]]
    )

    private static let nonceReuse = BlockDiagram(
        blocks: [
            .init(id: "title", text: "暗号文の作り方（AES-GCM）", x: 0, width: 1, y: 0, style: .label),
            .init(id: "firstHead", text: "1件目", x: 0, width: 0.47, y: 26, style: .label),
            .init(id: "nonce1", text: "", x: 0, width: 0.47, y: 50),
            .init(id: "stream1", text: "", x: 0, width: 0.47, y: 104, lines: 2),
            .init(id: "plain1", text: "", x: 0, width: 0.47, y: 150, lines: 2),
            .init(id: "cipher1", text: "", x: 0, width: 0.47, y: 220, lines: 2),
            .init(id: "nonceNote", text: "", x: 0.53, width: 0.47, y: 50, style: .note, lines: 2),
            .init(id: "streamNote", text: "", x: 0.53, width: 0.47, y: 104, style: .note, lines: 2),
            .init(id: "cipherNote", text: "", x: 0.53, width: 0.47, y: 220, style: .note, lines: 2),
            .init(id: "secondHead", text: "", x: 0.53, width: 0.47, y: 26, style: .label),
            .init(id: "nonce2", text: "", x: 0.53, width: 0.47, y: 50),
            .init(id: "stream2", text: "", x: 0.53, width: 0.47, y: 104, lines: 2),
            .init(id: "plain2", text: "", x: 0.53, width: 0.47, y: 150, lines: 2),
            .init(id: "cipher2", text: "", x: 0.53, width: 0.47, y: 220, lines: 2),
            .init(id: "knownPlain1", text: "", x: 0, width: 0.47, y: 50, lines: 2),
            .init(id: "knownCipher1", text: "", x: 0, width: 0.47, y: 96, lines: 2),
            .init(id: "knownCipher2", text: "", x: 0.53, width: 0.47, y: 96, lines: 2),
            .init(id: "foundStream", text: "", x: 0, width: 0.47, y: 172, lines: 2),
            .init(id: "foundPlain2", text: "", x: 0.53, width: 0.47, y: 220, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 268, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "鍵とノンスから作った値を、平文に混ぜます。", events: [
                .together([.text("nonce1", "鍵 ＋ ノンスA", .note), .text("nonceNote", "ノンス：1回だけ使う値\nIV、初期化ベクトルとも呼ぶ")]),
                .together([.link(from: "nonce1", to: "stream1", .note), .text("stream1", "混ぜるための値\nb2 96 11 f1", .note)]),
                .text("streamNote", "ノンスが違えば、\nこの値も変わる"),
                .text("plain1", "平文（元のデータ）\nA  A  A  A", .waiting),
                .together([.link(from: "plain1", to: "cipher1", .request, label: "2つを混ぜる"), .text("cipher1", "暗号文\nf3 d7 50 b0", .request)]),
                .text("cipherNote", "XORという計算で、\n1バイトずつ混ぜる"),
            ]),
            .init(caption: "ノンスを使い回すと、混ぜる値も同じになります。", events: [
                .text("title", "間違い：2件目にも、同じノンスを使う"),
                .text("nonce1", "鍵 ＋ ノンスA"),
                .text("stream1", "混ぜるための値\nb2 96 11 f1"),
                .text("plain1", "平文\nA  A  A  A"),
                .text("cipher1", "暗号文\nf3 d7 50 b0"),
                .text("secondHead", "2件目（暗証番号）"),
                .text("nonce2", "鍵 ＋ ノンスA", .failure),
                .together([.link(from: "nonce2", to: "stream2", .failure), .text("stream2", "混ぜるための値\nb2 96 11 f1", .failure), .mark(["stream1"], .failure)]),
                .text("result", "混ぜるための値が、1件目とまったく同じになる", .failure),
                .text("plain2", "平文\n7  3  9  1", .waiting),
                .together([.link(from: "plain2", to: "cipher2", .request, label: "2つを混ぜる"), .text("cipher2", "暗号文\n85 a5 28 c0", .request)]),
            ], startsNewPage: true),
            .init(caption: "鍵を知らなくても、もう片方の平文が分かります。", events: [
                .text("title", "鍵を知らない攻撃者が、暗証番号を計算する"),
                .text("firstHead", "1件目：平文も知っている"),
                .text("secondHead", "2件目：暗号文だけ手に入れた"),
                .text("knownPlain1", "平文\nA  A  A  A"),
                .text("knownCipher1", "暗号文\nf3 d7 50 b0"),
                .text("knownCipher2", "暗号文\n85 a5 28 c0"),
                .mark(["knownPlain1", "knownCipher1", "knownCipher2"], .note),
                .text("result", "平文、暗号文、混ぜるための値は、\n2つを混ぜると、残りの1つになる", .note),
                .together([.link(from: "knownCipher1", to: "foundStream", .failure, label: "2つを混ぜる"), .text("foundStream", "混ぜるための値\nb2 96 11 f1", .failure)]),
                .together([
                    .link(from: "knownCipher2", to: "foundPlain2", .failure, label: "左の値と混ぜる"), .link(from: "foundStream", to: "foundPlain2", .failure),
                    .text("foundPlain2", "2件目の平文\n7  3  9  1", .failure),
                ]),
            ], startsNewPage: true),
        ]
    )

    private static let tampering: BlockDiagram = {
        func row(_ name: String, _ texts: [String], y: CGFloat) -> [BlockDiagram.Block] {
            zip(["A", "B", "C"], zip(texts, [(0.22, 0.42), (0.66, 0.14), (0.82, 0.18)])).map { suffix, part in
                .init(id: "\(name)\(suffix)", text: part.0, x: part.1.0, width: part.1.1, y: y)
            }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "暗号化だけの方式（CTR）", x: 0, width: 1, y: 0, style: .label),
                .init(id: "plainHead", text: "元の内容", x: 0, width: 0.2, y: 28, style: .label),
                .init(id: "tagHead", text: "", x: 0, width: 0.2, y: 28, style: .label, lines: 2),
                .init(id: "tag", text: "", x: 0.22, width: 0.78, y: 28, lines: 2),
                .init(id: "cipherHead", text: "暗号文", x: 0, width: 0.2, y: 96, style: .label),
                .init(id: "changedHead", text: "", x: 0, width: 0.2, y: 156, style: .label, lines: 2),
                .init(id: "resultHead", text: "", x: 0, width: 0.2, y: 223, style: .label),
                .init(id: "newTagHead", text: "", x: 0, width: 0.2, y: 220, style: .label, lines: 2),
                .init(id: "newTag", text: "", x: 0.22, width: 0.78, y: 220, lines: 2),
                .init(id: "note", text: "", x: 0, width: 1, y: 266, style: .note, lines: 2),
            ] + row("plain", ["amount=", "1", "00"], y: 28) + row("cipher", ["", "", ""], y: 96)
                + row("changed", ["", "", ""], y: 163) + row("result", ["", "", ""], y: 223),
            steps: [
                .init(caption: "第三者が、暗号文の一部を書き換えます。", events: [
                    .together([
                        .link(from: "plainB", to: "cipherB", .request, label: "暗号化"),
                        .text("cipherA", "52843643d18189", .request), .text("cipherB", "b2", .request), .text("cipherC", "c38c", .request),
                    ]),
                    .together([
                        .link(from: "cipherB", to: "changedB", .failure, label: "1ビット変える"), .text("changedHead", "書き換えた\n暗号文"),
                        .text("changedA", "52843643d18189"), .text("changedB", "ba", .failure), .text("changedC", "c38c"),
                    ]),
                    .text("note", "第三者は、鍵を知らなくても\n書き換えられる", .failure),
                ]),
                .init(caption: "書き換えられたまま、復号に成功します。", events: [
                    .together([
                        .link(from: "changedB", to: "resultB", .failure, label: "復号"), .text("resultHead", "戻した内容"),
                        .text("resultA", "amount="), .text("resultB", "9", .failure), .text("resultC", "00"),
                    ]),
                    .text("note", "100が900に変わったのに、\nエラーにならず、気付けない", .failure),
                ]),
                .init(caption: "AES-GCMは、確認用の値（タグ）も作ります。", events: [
                    .text("title", "書き換えも見つける、認証付き暗号（AES-GCM）"),
                    .text("plainHead", ""), .text("plainA", ""), .text("plainB", ""), .text("plainC", ""),
                    .text("cipherA", "d3fb7e84702308"), .text("cipherB", "8b"), .text("cipherC", "927b"),
                    .together([
                        .link(from: "cipherB", to: "tag", .response), .text("tagHead", "保存した\nタグ"),
                        .text("tag", "暗号文と鍵から計算した\n16バイトの確認用の値", .response),
                    ]),
                    .together([
                        .link(from: "cipherB", to: "changedB", .failure, label: "1ビット変える"), .text("changedHead", "書き換えた\n暗号文"),
                        .text("changedA", "d3fb7e84702308"), .text("changedB", "83", .failure), .text("changedC", "927b"),
                    ]),
                ], startsNewPage: true),
                .init(caption: "復号するときに、タグを計算して比べます。", events: [
                    .together([
                        .link(from: "changedB", to: "newTag", .failure), .text("newTagHead", "復号時の\nタグ"),
                        .text("newTag", "計算し直すと、\n保存したタグと一致しない", .failure),
                    ]),
                    .text("note", "書き換えに気付き、エラーにする\n（内容は返さない）", .response),
                ]),
            ]
        )
    }()

    private static let rowSwap = BlockDiagram(
        blocks: [
            .init(id: "title", text: "口座番号だけを暗号化した場合", x: 0, width: 1, y: 0, style: .label),
            .init(id: "userHead", text: "利用者", x: 0, width: 0.14, y: 28, style: .label),
            .init(id: "cipherHead", text: "口座番号の暗号文", x: 0.16, width: 0.4, y: 28, style: .label),
            .init(id: "plainHead", text: "復号した結果", x: 0.71, width: 0.29, y: 28, style: .label),
            .init(id: "user42", text: "42", x: 0, width: 0.14, y: 54, lines: 2),
            .init(id: "cipher42", text: "e45e0f35…", x: 0.16, width: 0.4, y: 54, lines: 2),
            .init(id: "plain42", text: "", x: 0.71, width: 0.29, y: 54, lines: 2),
            .init(id: "user77", text: "77", x: 0, width: 0.14, y: 138, lines: 2),
            .init(id: "cipher77", text: "76c582b3…", x: 0.16, width: 0.4, y: 138, lines: 2),
            .init(id: "note", text: "", x: 0, width: 1, y: 190, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "暗号文を、別の利用者の行にコピーされました。", events: [
                .mark(["cipher77"], .request),
                .together([.link(from: "cipher77", to: "cipher42", .failure, label: "上書きコピー"), .text("cipher42", "76c582b3…", .failure)]),
                .text("note", "データベースに書き込める人なら、\n鍵がなくてもできる", .failure),
            ]),
            .init(caption: "中身は変わっていないので、復号に成功します。", events: [
                .together([.link(from: "cipher42", to: "plain42", .failure, label: "復号"), .text("plain42", "77の\n口座番号", .failure)]),
                .text("note", "42への振り込みが、\n77の口座に入ってしまう", .failure),
            ]),
            .init(caption: "行と列の名前を、一緒に渡して暗号化します。", events: [
                .text("title", "行と列の名前（追加データ、AAD）も渡した場合"),
                .text("cipherHead", "暗号文と、渡した名前"),
                .text("cipher42", "1318408d…\nusers:42:account"),
                .text("cipher77", "98b780d1…\nusers:77:account"),
                .text("note", "名前は渡すだけで、暗号化も保存もしない\n→ 暗号文は、渡した名前と結び付く"),
                .together([.link(from: "cipher77", to: "cipher42", .failure, label: "上書きコピー"), .text("cipher42", "98b780d1…\nusers:77:account", .failure)]),
                .text("note", "42の行は、users:42:account を渡して復号する\n→ 暗号化のときの名前と違うので、失敗する", .response),
                .together([.link(from: "cipher42", to: "plain42", .response, label: "復号", isBlocked: true), .text("plain42", "エラー", .response)]),
            ], startsNewPage: true),
        ]
    )

    private static let format: BlockDiagram = {
        let parts = [("version", 0.0, 0.2), ("nonce", 0.22, 0.24), ("cipher", 0.48, 0.26), ("tag", 0.76, 0.24)]
        func show(_ id: String, _ value: String, _ name: String, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            [.text(id, value, tone), .text("\(id)Name", name)]
        }
        return BlockDiagram(
            blocks: [.init(id: "plain", text: "電話番号 090-0000-0000（13バイト）", x: 0, width: 1, y: 0)]
                + parts.flatMap { part -> [BlockDiagram.Block] in
                    [
                        .init(id: part.0, text: "", x: part.1, width: part.2, y: 72),
                        .init(id: "\(part.0)Name", text: "", x: part.1, width: part.2, y: 100, style: .label, lines: 2),
                    ]
                } + [
                    .init(id: "note", text: "", x: 0, width: 1, y: 148, style: .note, lines: 2),
                    .init(id: "total", text: "", x: 0, width: 1, y: 198),
                ],
            steps: [
                .init(caption: "GCMでは、暗号文とタグができます。", events: [
                    .together([.link(from: "plain", to: "cipher", .request, label: "AES-GCMで暗号化")] + show("cipher", "82af21…", "暗号文\n13バイト", .request)),
                    .together(show("tag", "9538c1…", "タグ\n16バイト", .response)),
                    .text("note", "暗号文は、元のデータと同じ長さ\nタグは、書き換えを見つけるための値"),
                ]),
                .init(caption: "暗号化に使ったノンスも、一緒に保存します。", events: [
                    .together(show("nonce", "1b4d99…", "ノンス\n12バイト", .note) + [.text("note", "")]),
                    .text("note", "ノンス：暗号化のたびに変えた値で、復号にも要る\n秘密ではないので、並べて保存してよい"),
                ]),
                .init(caption: "先頭に、鍵の番号を付けます。", events: [
                    .together(show("version", "01", "鍵の番号\n1バイト", .note) + [.text("note", "")]),
                    .text("note", "鍵の番号：どの鍵で暗号化したかを示す\n→ 鍵を替えた後も、古いデータを読める"),
                    .text("total", "合計42バイトを、1つのバイト列として保存する", .response),
                ]),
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
            .text("indexHead", "検索用の値"), .text("index1", "7c13c169…"), .text("index2", "e05e37c9…"), .text("index3", "7c13c169…"),
        ]
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "暗号文どうしを比べる場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "query", text: "090-0000-0000 を探す", x: 0, width: 1, y: 28),
                .init(id: "queryCipher", text: "", x: 0.15, width: 0.4, y: 96),
                .init(id: "queryNote", text: "", x: 0, width: 0.52, y: 89, style: .note, lines: 2),
                .init(id: "queryIndex", text: "", x: 0.58, width: 0.42, y: 96),
                .init(id: "idHead", text: "id", x: 0, width: 0.12, y: 136, style: .label),
                .init(id: "cipherHead", text: "電話番号の暗号文", x: 0.15, width: 0.4, y: 136, style: .label),
                .init(id: "indexHead", text: "", x: 0.58, width: 0.42, y: 136, style: .label),
            ] + row(1, "82af21dc…", y: 160) + row(2, "b42ed2b2…", y: 192) + row(3, "93c950d1…", y: 224) + [
                .init(id: "sameNote1", text: "", x: 0.58, width: 0.42, y: 160, style: .note),
                .init(id: "sameNote3", text: "", x: 0.58, width: 0.42, y: 224, style: .note),
                .init(id: "result", text: "", x: 0, width: 1, y: 258, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "暗号文どうしを比べても、見つかりません。", events: [
                    .together([.link(from: "query", to: "queryCipher", .request, label: "暗号化"), .text("queryCipher", "70819c03…", .request)]),
                    .together([.text("sameNote1", "元は同じ電話番号"), .text("sameNote3", "元は同じ電話番号"), .mark(["cipher1", "cipher3"], .waiting)]),
                    .text("result", "ノンスが毎回違うので、暗号文も変わる\n→ 一致する行は0件", .failure),
                ]),
                .init(caption: "同じ番号から同じ値になる列を、足しておきます。", events: [
                    .text("title", "検索用の列を足した場合"),
                ] + indexed + [
                    .text("queryNote", "HMAC：暗号化とは別の鍵で\n計算した、決まった長さの値"),
                    .together([.link(from: "query", to: "queryIndex", .request, label: "HMACを計算"), .text("queryIndex", "7c13c169…", .request)]),
                    .mark(["index1", "id1", "index3", "id3"], .response),
                    .text("result", "同じ番号からは、いつも同じ値ができる\n→ 1と3が見つかる", .response),
                    .text("result", "1と3の番号が同じことは、\n鍵がなくても、データを見た人に分かる", .note),
                ], startsNewPage: true),
                .init(caption: "番号の一部だけでは、探せません。", events: [
                    .text("title", "番号の先頭だけで探す場合"),
                ] + indexed + [
                    .text("query", "090 で始まる番号を探す"),
                    .together([.link(from: "query", to: "queryIndex", .failure, label: "HMACを計算"), .text("queryIndex", "どの行とも違う値", .failure)]),
                    .text("result", "番号が少しでも違うと、関係のない値になる\n→ 先頭だけの検索も、並べ替えもできない", .failure),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let envelope = SequenceDiagram(
        participants: ["KMS\nクラウドの鍵管理", "アプリ\n暗号化する", "データベース\n保存する"],
        steps: [
            .init(caption: "データ用の鍵を、KMSに作ってもらいます。", events: [
                .marker("エンベロープ暗号化：1. 鍵を作る"),
                .note(at: 0, "KMSの鍵は、外に出さない"),
                .note(at: 1, "KMSが直接暗号化できるのは\n4,096バイトまで（AWSの場合）\n→ データ用の鍵を別に作る"),
                .message(from: 1, to: 0, "鍵が欲しい", detail: "データ用", tone: .request),
                .note(at: 0, "データキー（データ用の鍵）\nを作り、KMSの鍵で\n暗号化したコピーも付ける"),
                .message(from: 0, to: 1, "データキー", detail: "＋暗号化した鍵", tone: .response),
            ]),
            .init(caption: "暗号文と、暗号化した鍵だけを保存します。", events: [
                .marker("2. 保存する"),
                .note(at: 1, "データキーで\nデータを暗号化"),
                .message(from: 1, to: 2, "暗号文", detail: "＋暗号化した鍵", tone: .request),
                .note(at: 1, "元のデータキーは捨てる\n→ 読むときはKMSが要る"),
            ], startsNewPage: true),
            .init(caption: "読むときは、KMSに鍵を戻してもらいます。", events: [
                .marker("3. 読む"),
                .message(from: 2, to: 1, "暗号文", detail: "＋暗号化した鍵", tone: .response),
                .message(from: 1, to: 0, "暗号化した鍵", detail: "元に戻して", tone: .request),
                .note(at: 0, "使う権限があるかを確かめ、\nだれがいつ使ったかを記録"),
                .message(from: 0, to: 1, "データキー", detail: "元に戻した鍵", tone: .response),
                .note(at: 1, "データキーで\nデータを元に戻す", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let rotation: BlockDiagram = {
        let rows = (1 ... 4).map { "row\($0)" }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "1. 全サーバーに、新しい鍵v2を配る", x: 0, width: 1, y: 0, style: .label),
                .init(id: "keyHead", text: "サーバーが持つ鍵", x: 0, width: 0.44, y: 28, style: .label),
                .init(id: "key1", text: "v1", x: 0, width: 0.21, y: 52),
                .init(id: "key2", text: "", x: 0.23, width: 0.21, y: 52),
                .init(id: "read", text: "読む：v1", x: 0, width: 0.44, y: 88, style: .label),
                .init(id: "write", text: "書く：v1", x: 0, width: 0.44, y: 112, style: .label),
                .init(id: "rowHead", text: "保存したデータ", x: 0.62, width: 0.38, y: 28, style: .label),
                .init(id: "note", text: "", x: 0, width: 1, y: 184, style: .note, lines: 2),
            ] + rows.enumerated().map { index, id in
                .init(id: id, text: index < 3 ? "v1の暗号文" : "", x: 0.62, width: 0.38, y: 52 + CGFloat(index) * 32)
            },
            steps: [
                .init(caption: "まず、どちらの鍵でも読めるようにします。", events: [
                    .text("key2", "v2", .note),
                    .text("read", "読む：v1とv2", .note),
                    .text("note", "先に配らないと、v2で書いたデータを\n読めないサーバーが出る"),
                ]),
                .init(caption: "次に、書き込みだけを切り替えます。", events: [
                    .together([.text("title", "2. 新しく書くデータを、v2で暗号化する"), .text("note", "")]),
                    .text("write", "書く：v2", .response),
                    .together([.link(from: "key2", to: "row4", .response, label: "暗号化"), .text("row4", "v2の暗号文", .response), .mark(["key2"], .response)]),
                    .text("note", "読むときは、データの先頭の番号で\nv1とv2のどちらを使うかを選ぶ", .note),
                ]),
                .init(caption: "最後に、古い鍵を使うデータをなくします。", events: [
                    .together([.text("title", "3. 古いデータを読み、v2で書き直す"), .text("note", "")]),
                    .text("row1", "v2の暗号文", .response),
                    .text("row2", "v2の暗号文", .response),
                    .text("row3", "v2の暗号文", .response),
                    .text("note", "v1のデータが0件になったかを確かめる", .note),
                    .together([.text("key1", "v1を消す", .waiting), .text("read", "読む：v2", .response)]),
                    .text("note", "v1で読むデータがなくなってから、v1を消す\n（v1で暗号化したバックアップも含む）", .response),
                ]),
            ]
        )
    }()

    private static let troubleshooting: BlockDiagram = {
        let checks = ["length", "key", "aad"]
        func compare(_ index: Int, _ situation: String, _ expected: String, _ actual: String, _ cause: String) -> [BlockDiagram.Event] {
            let passed = checks[..<index]
            return passed.map { .text("\($0)Result", "合っている") } + [
                .together([.mark(["error"], .failure), .mark(passed.flatMap { [$0, "\($0)Result"] }, .response)]),
                .together([.link(from: index == 0 ? "error" : checks[index - 1], to: checks[index], .request), .mark([checks[index]], .request), .text("situation", situation)]),
                .text("expected", expected, .response),
                .together([.text("actual", actual, .failure), .text("difference", "≠", .failure), .text("\(checks[index])Result", "違う", .failure), .mark([checks[index]], .failure)]),
                .text("cause", cause, .failure),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "error", text: "復号でエラー：何が違うかは書かれていない", x: 0, width: 1, y: 0),
                .init(id: "length", text: "1 長さ", x: 0, width: 0.27, y: 58),
                .init(id: "key", text: "2 鍵の番号", x: 0.365, width: 0.27, y: 58),
                .init(id: "aad", text: "3 追加データ", x: 0.73, width: 0.27, y: 58),
                .init(id: "lengthResult", text: "", x: 0, width: 0.27, y: 84, style: .label),
                .init(id: "keyResult", text: "", x: 0.365, width: 0.27, y: 84, style: .label),
                .init(id: "aadResult", text: "", x: 0.73, width: 0.27, y: 84, style: .label),
                .init(id: "situation", text: "", x: 0, width: 1, y: 114, style: .label),
                .init(id: "expected", text: "", x: 0, width: 0.46, y: 142, lines: 2),
                .init(id: "difference", text: "", x: 0.46, width: 0.08, y: 149, style: .label),
                .init(id: "actual", text: "", x: 0.54, width: 0.46, y: 142, lines: 2),
                .init(id: "cause", text: "", x: 0, width: 1, y: 190, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "最初に、保存されたデータの長さを見ます。", events: compare(
                    0, "長さが違う場合", "正しい長さ\n42バイト", "保存された長さ\n74バイト", "途中で文字列に変換されて、壊れた\n（40バイトなら、途中で切れた）"
                )),
                .init(caption: "長さが合っていれば、鍵を疑います。", events: compare(
                    1, "長さは合っていて、鍵が違う場合", "データに付いた番号\nv2", "この環境にある鍵\nv1だけ", "新しい鍵が、まだ届いていない\n番号が同じでも、環境が違えば鍵も違う"
                ), startsNewPage: true),
                .init(caption: "鍵も合っていれば、追加データを比べます。", events: compare(
                    2, "長さも鍵も合っていて、追加データが違う場合", "暗号化したとき\nusers:42:phone", "復号するとき\nuser:42:phone", "行や列の名前の書き方が、\n1文字でも違うと失敗する"
                ), startsNewPage: true),
            ]
        )
    }()
}
