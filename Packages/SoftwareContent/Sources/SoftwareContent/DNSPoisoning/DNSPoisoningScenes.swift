import KnowledgeUI
import SwiftUI

/// DNS キャッシュポイズニングの記事に差し込むアニメーション。IP アドレス、ポート、ID は、説明のための例
enum DNSPoisoningScenes {
    static let all: [KnowledgeScene] = [
        flow.scene(id: "dns-poisoning-flow"),
        match.scene(id: "dns-poisoning-match"),
        guess.scene(id: "dns-poisoning-guess"),
        retry.scene(id: "dns-poisoning-retry"),
        signature.scene(id: "dns-poisoning-signature"),
        chain.scene(id: "dns-poisoning-chain"),
        https.scene(id: "dns-poisoning-https"),
        diagnosis.scene(id: "dns-poisoning-diagnosis"),
    ]

    private static let flow = SequenceDiagram(
        participants: ["利用者", "リゾルバー", "攻撃者", "権威\nサーバー"],
        steps: [
            .init(caption: "リゾルバーが答えを待っている間に、攻撃者が、権威サーバーのふりをして偽の答えを送ります。", events: [
                .message(from: 0, to: 1, "IPは？", tone: .request),
                .message(from: 1, to: 3, "www.example.comは？", tone: .request),
                .message(from: 2, to: 1, "偽のIP", tone: .failure),
                .note(at: 1, "偽の198.51.100.66を保存", tone: .failure),
            ]),
            .init(caption: "本物の答えは後から届きます。リゾルバーは、すでに答えを得ているため捨てます。", events: [
                .message(from: 3, to: 1, "本物の203.0.113.10", tone: .response),
                .note(at: 1, "遅いので捨てる", tone: .waiting),
            ]),
            .init(caption: "保存の期限が切れるまで、同じリゾルバーを使う全員が、偽のサーバーに接続します。", events: [
                .message(from: 1, to: 0, "偽のIP", tone: .failure),
                .message(from: 0, to: 2, "偽のサーバーに接続", tone: .failure),
                .note(at: 1, "ほかの利用者にも、偽のIPを返す", tone: .failure),
            ]),
        ]
    )

    private static let match: BlockDiagram = {
        let rows = [("サーバーのIP", "192.0.2.53"), ("質問の名前", "www.example.com"), ("ポート", "53122"), ("ID", "41873")]
        let queries = rows.indices.map { "query\($0)" }
        return BlockDiagram(
            blocks: [
                .init(id: "queryTitle", text: "問い合わせ", x: 0.24, width: 0.37, y: 0, style: .label),
                .init(id: "fakeTitle", text: "偽の応答", x: 0.63, width: 0.37, y: 0, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 168, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(index) * 34
                return [
                    .init(id: "name\(index)", text: rows[index].0, x: 0, width: 0.23, y: y, style: .label),
                    .init(id: queries[index], text: rows[index].1, x: 0.24, width: 0.37, y: y),
                    .init(id: "fake\(index)", text: "", x: 0.63, width: 0.37, y: y),
                ]
            },
            steps: [
                .init(caption: "リゾルバーは、問い合わせと同じ値が書かれた応答だけを受け入れます。", events: [
                    .mark(queries, .request),
                    .text("result", "リゾルバーは、4つとも同じ応答を待つ"), .mark(["result"], .request),
                ]),
                .init(caption: "サーバーのIPアドレスと質問の名前は、調べれば分かります。攻撃者も同じ値を書けます。", events: [
                    .text("fake0", rows[0].1), .mark(["fake0"], .failure), .text("fake1", rows[1].1), .mark(["fake1"], .failure),
                    .text("result", "2つは、攻撃者にも分かる"), .mark(["result"], .failure),
                ]),
                .init(caption: "対策済みのリゾルバーは、ポートとIDを毎回変えます。攻撃者の推測が外れれば、捨てます。", events: [
                    .text("fake2", "50877"), .mark(["fake2"], .waiting), .text("fake3", "20116"), .mark(["fake3"], .waiting),
                    .text("result", "ポートとIDが違う → 捨てる"), .mark(["result"], .response),
                ]),
                .init(caption: "4つとも当たり、本物より先に届くと、偽の答えが受け入れられます。", events: [
                    .text("fake2", rows[2].1), .mark(["fake2"], .failure), .text("fake3", rows[3].1), .mark(["fake3"], .failure),
                    .text("result", "4つとも同じ → 偽の答えを保存"), .mark(["result"], .failure),
                ]),
            ]
        )
    }()

    private static let guess = BlockDiagram(
        blocks: [
            .init(id: "portTitle", text: "ポート", x: 0, width: 0.27, y: 0, style: .label),
            .init(id: "countTitle", text: "IDとの組み合わせ", x: 0.34, width: 0.3, y: 0, style: .label),
            .init(id: "timeTitle", text: "確率50%まで", x: 0.71, width: 0.29, y: 0, style: .label),
            .init(id: "fixed", text: "いつも同じ", x: 0, width: 0.27, y: 28),
            .init(id: "fixedCount", text: "65,536通り", x: 0.34, width: 0.3, y: 28),
            .init(id: "fixedTime", text: "約7秒", x: 0.71, width: 0.29, y: 28),
            .init(id: "random", text: "", x: 0, width: 0.27, y: 72),
            .init(id: "randomCount", text: "", x: 0.34, width: 0.3, y: 72),
            .init(id: "randomTime", text: "", x: 0.71, width: 0.29, y: 72),
        ],
        steps: [
            .init(caption: "ポートがいつも同じだと、当てるのはIDだけです。1秒に7,000通を送る試算では、約7秒で、当たる確率が50%になります。", events: [
                .mark(["fixed"], .failure),
                .link(from: "fixed", to: "fixedCount", .failure), .mark(["fixedCount"], .failure),
                .link(from: "fixedCount", to: "fixedTime", .failure), .mark(["fixedTime"], .failure),
            ]),
            .init(caption: "約64,000個のポートも毎回変えると、約42億通りになります。同じ試算で、約116時間に延びます。", events: [
                .text("random", "毎回変える"), .mark(["random"], .response),
                .text("randomCount", "約42億通り"), .link(from: "random", to: "randomCount", .response), .mark(["randomCount"], .response),
                .text("randomTime", "約116時間"), .link(from: "randomCount", to: "randomTime", .response), .mark(["randomTime"], .response),
            ]),
        ]
    )

    private static let retry = SequenceDiagram(
        participants: ["攻撃者", "リゾルバー", "権威サーバー"],
        steps: [
            .init(caption: "同じ名前では、1回外れると本物が保存されます。期限が切れるまで、次を試せません。", events: [
                .message(from: 0, to: 1, "wwwのIPは？", tone: .request),
                .message(from: 1, to: 2, "wwwのIPは？", tone: .request),
                .message(from: 0, to: 1, "偽の答え", tone: .failure),
                .note(at: 1, "外れ：捨てる", tone: .waiting),
                .message(from: 2, to: 1, "本物の答え", tone: .response),
                .note(at: 1, "本物を3600秒保存", tone: .response),
            ], secondsPerEvent: 0.7),
            .init(caption: "a1、a2のように、保存されていない名前を次々に聞くと、待たずに何度でも試せます。", events: [
                .message(from: 0, to: 1, "a1のIPは？", tone: .request),
                .message(from: 1, to: 2, "a1のIPは？", tone: .request),
                .message(from: 0, to: 1, "偽の答え", tone: .failure),
                .note(at: 1, "外れ：捨てる", tone: .waiting),
                .message(from: 0, to: 1, "a2のIPは？", tone: .request),
                .message(from: 1, to: 2, "a2のIPは？", tone: .request),
                .message(from: 0, to: 1, "偽の答え", tone: .failure),
                .note(at: 1, "当たり：受け入れる", tone: .failure),
            ], startsNewPage: true, secondsPerEvent: 0.7),
            .init(caption: "偽の答えには、偽の権威サーバーの名前も書けます。受け入れられると、期限が切れた後のwwwの問い合わせも、攻撃者に届きます。", events: [
                .note(at: 0, "当たった答えの中身：\nexample.comの権威サーバーは、攻撃者のサーバー", tone: .failure),
                .message(from: 0, to: 1, "偽の答え", tone: .failure),
                .note(at: 1, "偽の権威サーバーを保存", tone: .failure),
                .message(from: 1, to: 0, "wwwのIPは？", tone: .request),
                .message(from: 0, to: 1, "偽のIP", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let signature = SequenceDiagram(
        participants: ["攻撃者", "リゾルバー\n署名を確かめる", "権威サーバー\n署名を付ける"],
        steps: [
            .init(caption: "権威サーバーは、答えに署名（本物だと示すデータ）を付けます。リゾルバーは、署名が正しい答えだけを保存します。", events: [
                .message(from: 1, to: 2, "wwwのIPは？", tone: .request),
                .message(from: 2, to: 1, "本物のIP", detail: "正しい署名", tone: .response),
                .note(at: 1, "署名が正しい：保存する", tone: .response),
            ]),
            .init(caption: "攻撃者は、署名を作る鍵を持ちません。ポートとIDが当たっても、偽の答えは保存されません。", events: [
                .marker("攻撃者が先に答えたとき"),
                .message(from: 1, to: 2, "wwwのIPは？", tone: .request),
                .message(from: 0, to: 1, "偽のIP", detail: "正しい署名がない", tone: .failure),
                .note(at: 1, "署名が正しくない：捨てる", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let chain = BlockDiagram(
        blocks: [
            .init(id: "root", text: "ルートの鍵", x: 0, width: 0.46, y: 0),
            .init(id: "rootNote", text: "リゾルバーに設定済み", x: 0.49, width: 0.51, y: 0, style: .label),
            .init(id: "comDS", text: "", x: 0.27, width: 0.73, y: 32, style: .label),
            .init(id: "com", text: "comの鍵", x: 0, width: 0.46, y: 64),
            .init(id: "exampleDS", text: "", x: 0.27, width: 0.73, y: 96, style: .label),
            .init(id: "example", text: "example.comの鍵", x: 0, width: 0.46, y: 128),
            .init(id: "sign", text: "", x: 0.27, width: 0.73, y: 160, style: .label),
            .init(id: "record", text: "wwwのIP", x: 0, width: 0.46, y: 192),
            .init(id: "recordNote", text: "", x: 0.49, width: 0.51, y: 192, style: .label),
        ],
        steps: [
            .init(caption: "ルートの鍵で、ルートにあるDSの署名を確かめます。そのDSとcomの鍵が合えば、comの鍵は本物です。", events: [
                .mark(["root", "rootNote"], .response),
                .link(from: "root", to: "com", .response),
                .text("comDS", "ルートにあるDSと一致"), .mark(["com", "comDS"], .response),
            ]),
            .init(caption: "example.comの鍵も、comにあるDSで確かめます。最後に、その鍵でIPアドレスの署名を確かめます。", events: [
                .link(from: "com", to: "example", .response),
                .text("exampleDS", "comにあるDSと一致"), .mark(["example", "exampleDS"], .response),
                .link(from: "example", to: "record", .response),
                .text("sign", "署名が正しい"), .mark(["sign", "record"], .response),
                .text("recordNote", "本物と分かる"), .mark(["recordNote"], .response),
            ]),
            .init(caption: "DSを登録し忘れると、そこで途切れます。署名を付けていても、リゾルバーは確かめずに受け入れます。", events: [
                .mark(["root", "rootNote"], .response),
                .link(from: "root", to: "com", .response), .mark(["com"], .response),
                .link(from: "com", to: "example", .failure, isBlocked: true),
                .text("exampleDS", "comにDSがない"), .mark(["exampleDS"], .failure),
                .text("recordNote", "偽物でも気付けない"), .mark(["recordNote", "record"], .failure),
            ], startsNewPage: true),
        ]
    )

    private static let https = SequenceDiagram(
        participants: ["ブラウザ", "偽のサーバー"],
        steps: [
            .init(caption: "偽のサーバーは、ふつう、www.example.comの正しい証明書を持っていません。HTTPSなら、ブラウザが警告を出します。", events: [
                .message(from: 0, to: 1, "https://www…", tone: .request),
                .message(from: 1, to: 0, "証明書", detail: "www.example.comのものではない", tone: .failure),
                .note(at: 0, "警告を出す", tone: .response),
            ]),
            .init(caption: "HTTPには、相手を確かめる仕組みがありません。偽のページがそのまま表示されます。", events: [
                .marker("httpで開いたとき"),
                .message(from: 0, to: 1, "http://www…", tone: .request),
                .message(from: 1, to: 0, "偽のページ", tone: .failure),
                .note(at: 0, "偽のページを表示", tone: .failure),
            ]),
            .init(caption: "HSTS（次からHTTPSで開くよう、ブラウザに覚えさせる応答ヘッダー）を設定すると、警告を無視して進むこともできません。", events: [
                .note(at: 0, "HSTSを覚えている：httpをhttpsに変える"),
                .message(from: 0, to: 1, "https://www…", tone: .request),
                .message(from: 1, to: 0, "証明書", detail: "www.example.comのものではない", tone: .failure),
                .note(at: 0, "接続を止める（無視できない）", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let diagnosis: BlockDiagram = {
        let rows = [
            ("今の登録値", "前の登録値", "古いキャッシュ", DiagramTone.note),
            ("今の登録値", "覚えのない値", "ポイズニング", .failure),
            ("覚えのない値", "覚えのない値", "登録の書き換え", .failure),
        ]
        func row(_ index: Int) -> [BlockDiagram.Event] {
            let ids = ["authority\(index)", "resolver\(index)", "cause\(index)"], tone = rows[index].3
            return [
                .text(ids[0], rows[index].0), .mark([ids[0]], index == 2 ? tone : .response),
                .text(ids[1], rows[index].1), .mark([ids[1]], tone),
                .link(from: ids[1], to: ids[2], tone), .text(ids[2], rows[index].2), .mark([ids[2]], tone),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "authorityTitle", text: "権威サーバー", x: 0, width: 0.31, y: 0, style: .label),
                .init(id: "resolverTitle", text: "リゾルバー", x: 0.33, width: 0.31, y: 0, style: .label),
                .init(id: "causeTitle", text: "疑うもの", x: 0.71, width: 0.29, y: 0, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(index) * 40
                return [
                    .init(id: "authority\(index)", text: "", x: 0, width: 0.31, y: y),
                    .init(id: "resolver\(index)", text: "", x: 0.33, width: 0.31, y: y),
                    .init(id: "cause\(index)", text: "", x: 0.71, width: 0.29, y: y),
                ]
            },
            steps: [
                .init(caption: "リゾルバーが前の値を返すなら、レコードを変える前の答えが残っています。攻撃ではありません。", events: row(0)),
                .init(caption: "権威サーバーは正しいのに、リゾルバーだけが覚えのない値を返すなら、ポイズニングを疑います。", events: row(1)),
                .init(caption: "権威サーバーの値も違うなら、登録が書き換えられています。DNS事業者と、ドメインを買った事業者のアカウントを調べます。", events: row(2)),
            ]
        )
    }()
}
