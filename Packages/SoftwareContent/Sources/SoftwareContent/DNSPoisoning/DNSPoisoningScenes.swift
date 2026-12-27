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
        participants: ["利用者\nサイトを開く", "リゾルバー\n代わりに調べる", "攻撃者\n偽の値を送る", "権威サーバー\n本物の値を持つ"],
        steps: [
            .init(caption: "攻撃者が、本物より先に偽の答えを送ります。", events: [
                .message(from: 0, to: 1, "IPは？", detail: "サイトの\n接続先を聞く", tone: .request),
                .message(from: 1, to: 3, "www.example.comは？", detail: "IPアドレスを聞く", tone: .request),
                .note(at: 1, "答えを待つ", tone: .waiting),
                .message(from: 2, to: 1, "偽のIP", detail: "権威サーバー\nのふりをする", tone: .failure),
                .note(at: 1, "本物と見分けられず、先に届いた\n→ 偽の198.51.100.66を保存する", tone: .failure),
            ]),
            .init(caption: "後から届いた本物は、捨てられます。", events: [
                .message(from: 3, to: 1, "本物のIP", detail: "203.0.113.10", tone: .response),
                .note(at: 1, "もう答えがある\n→ 本物を捨てる", tone: .waiting),
            ]),
            .init(caption: "同じリゾルバーを使う全員に、影響します。", events: [
                .message(from: 1, to: 0, "偽のIP", detail: "答えを返す", tone: .failure),
                .message(from: 0, to: 2, "接続する", detail: "偽のサーバー", tone: .failure),
                .note(at: 0, "表示されるホスト名は本物と同じ\n→ 名前では見分けられない", tone: .failure),
                .marker("ほかの利用者が聞いたとき"),
                .message(from: 0, to: 1, "IPは？", tone: .request),
                .note(at: 1, "保存した答え（キャッシュ）を返す\n期限が切れるまで続く"),
                .message(from: 1, to: 0, "偽のIP", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let match: BlockDiagram = {
        let rows = [
            ("サーバーのIP\n聞いた相手", "192.0.2.53"), ("質問の名前\n聞いた内容", "www.example.com"),
            ("ポート\n送信に使う番号", "53122"), ("ID\n質問ごとの番号", "41873"),
        ]
        func fake(_ index: Int, _ text: String, isSame: Bool) -> BlockDiagram.Event {
            .together([.text("fake\(index)", text, isSame ? .failure : .waiting), .text("judge\(index)", isSame ? "同じ" : "違う", isSame ? .failure : .response)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "queryTitle", text: "リゾルバーの\n問い合わせ", x: 0.27, width: 0.31, y: 0, style: .label, lines: 2),
                .init(id: "fakeTitle", text: "", x: 0.6, width: 0.31, y: 0, style: .label, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 234, style: .note, lines: 2),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 44 + CGFloat(index) * 46
                return [
                    .init(id: "name\(index)", text: rows[index].0, x: 0, width: 0.26, y: y, style: .label, lines: 2),
                    .init(id: "query\(index)", text: rows[index].1, x: 0.27, width: 0.31, y: y + 7),
                    .init(id: "fake\(index)", text: "", x: 0.6, width: 0.31, y: y + 7),
                    .init(id: "judge\(index)", text: "", x: 0.91, width: 0.09, y: y + 7, style: .label),
                ]
            },
            steps: [
                .init(caption: "リゾルバーは、応答の値を比べます。", events: [
                    .text("result", "DNSの多くは、接続を作らないUDPで送る\n→ 相手を確かめる手順がない", .waiting),
                    .mark(["query0"], .request), .mark(["query1"], .request), .mark(["query2"], .request), .mark(["query3"], .request),
                    .text("result", "相手を確かめられないので、4つの値を比べる\nすべて同じなら、本物として受け入れる", .request),
                ]),
                .init(caption: "2つの値は、攻撃者にも分かります。", events: [
                    .text("fakeTitle", "攻撃者の\n偽の応答", .failure),
                    fake(0, rows[0].1, isSame: true), fake(1, rows[1].1, isSame: true),
                    .text("result", "サーバーのIPと名前は、調べれば分かる\n→ 攻撃者も同じ値を書ける", .failure),
                ]),
                .init(caption: "残りの2つは、推測するしかありません。", events: [
                    .together([.text("name2", "ポート\n毎回変える番号", .note), .text("name3", "ID\n毎回変える番号", .note)]),
                    .text("result", "対策済みなら、聞くたびに変わる\n→ 攻撃者は推測するしかない", .note),
                    fake(2, "50877", isSame: false), fake(3, "20116", isSame: false),
                    .text("result", "推測が外れた\n→ 偽の応答を捨てる", .response),
                ]),
                .init(caption: "推測が当たると、偽の答えが保存されます。", events: [
                    .text("result", "攻撃者は、違う番号を書いた\n偽の応答を何通も送る", .failure),
                    fake(2, rows[2].1, isSame: true), fake(3, rows[3].1, isSame: true),
                    .text("result", "4つとも同じで、本物より先に届いた\n→ 偽の答えを保存してしまう", .failure),
                ]),
            ]
        )
    }()

    private static let guess: BlockDiagram = {
        func row(_ name: String, y: CGFloat) -> [BlockDiagram.Block] {
            [
                .init(id: "\(name)Title", text: "", x: 0, width: 1, y: y, style: .label),
                .init(id: "\(name)Target", text: "", x: 0, width: 0.24, y: y + 28, lines: 2),
                .init(id: "\(name)Count", text: "", x: 0.34, width: 0.36, y: y + 28, lines: 2),
                .init(id: "\(name)Time", text: "", x: 0.8, width: 0.2, y: y + 28, lines: 2),
            ]
        }
        func events(_ name: String, title: String, target: String, count: String, time: String, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            [
                .together([.text("\(name)Title", title, tone), .text("\(name)Target", target, tone)]),
                .together([.link(from: "\(name)Target", to: "\(name)Count", tone), .text("\(name)Count", count, tone)]),
                .together([.link(from: "\(name)Count", to: "\(name)Time", tone), .text("\(name)Time", time, tone)]),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "condition", text: "試算：偽の答えを1秒に7,000通送り、\n続けて何度でも試せる場合", x: 0, width: 1, y: 0, style: .note, lines: 2),
                .init(id: "targetHead", text: "攻撃者が\n当てる値", x: 0, width: 0.24, y: 46, style: .label, lines: 2),
                .init(id: "countHead", text: "組み合わせの数", x: 0.34, width: 0.36, y: 60, style: .label),
                .init(id: "timeHead", text: "当たる確率が\n50%になるまで", x: 0.74, width: 0.26, y: 46, style: .label, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 250, style: .note, lines: 2),
            ] + row("fixed", y: 90) + row("random", y: 170),
            steps: [
                .init(caption: "ポートがいつも同じだと、短い時間で当たります。", events: events(
                    "fixed", title: "ポートがいつも同じ場合", target: "ID\n0〜65,535", count: "65,536通り", time: "約7秒", .failure
                )),
                .init(caption: "ポートも毎回変えると、当てにくくなります。", events: events(
                    "random", title: "ポートも毎回変える場合", target: "ID\nとポート", count: "65,536×約64,000\n＝約42億通り", time: "約116\n時間", .response
                ) + [.text("result", "当たる可能性は、0にはならない\n1秒に送る数が増えるほど、早く当たる")]),
            ]
        )
    }()

    private static let retry = SequenceDiagram(
        participants: ["攻撃者\nポートとIDを推測", "リゾルバー\n答えを保存する", "権威サーバー\n本物の値を持つ"],
        steps: [
            .init(caption: "同じ名前では、1回外れるとしばらく試せません。", events: [
                .marker("同じ名前（www.example.com）で試す場合"),
                .message(from: 0, to: 1, "wwwのIPは？", detail: "自分で聞く", tone: .request),
                .message(from: 1, to: 2, "wwwのIPは？", tone: .request),
                .message(from: 0, to: 1, "偽の答え", tone: .failure),
                .note(at: 1, "ポートかIDが外れた\n→ 捨てる", tone: .waiting),
                .message(from: 2, to: 1, "本物の答え", tone: .response),
                .note(at: 1, "本物を3600秒保存する", tone: .response),
                .message(from: 0, to: 1, "wwwのIPは？", tone: .request),
                .note(at: 1, "保存した答えを返す\n→ 期限が切れるまで試せない", tone: .response),
            ]),
            .init(caption: "名前を変えると、待たずに何度でも試せます。", events: [
                .marker("名前を毎回変える場合（a1.example.comなど）"),
                .message(from: 0, to: 1, "a1のIPは？", detail: "保存されて\nいない名前", tone: .request),
                .message(from: 1, to: 2, "a1のIPは？", tone: .request),
                .message(from: 0, to: 1, "偽の答え", tone: .failure),
                .note(at: 1, "ポートかIDが外れた\n→ 捨てる", tone: .waiting),
                .message(from: 0, to: 1, "a2のIPは？", detail: "すぐ次を試す", tone: .request),
                .message(from: 1, to: 2, "a2のIPは？", tone: .request),
                .message(from: 0, to: 1, "偽の答え", tone: .failure),
                .note(at: 1, "両方当たった → 受け入れる", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "1回当たると、ほかの名前の答えも偽物になります。", events: [
                .marker("当たった偽の答えの中身"),
                .note(at: 0, "example.comの権威サーバーは\n攻撃者のサーバー", tone: .failure),
                .message(from: 0, to: 1, "偽の答え", tone: .failure),
                .note(at: 1, "偽の権威サーバーを保存する", tone: .failure),
                .marker("wwwの保存の期限が切れた後"),
                .message(from: 1, to: 0, "wwwのIPは？", detail: "権威サーバーだ\nと思って聞く", tone: .request),
                .message(from: 0, to: 1, "偽のIP", tone: .failure),
                .note(at: 1, "推測しなくても、wwwの答えまで偽物になる", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let signature = SequenceDiagram(
        participants: ["攻撃者\n署名の鍵がない", "リゾルバー\n署名を確かめる", "権威サーバー\n署名付きで答える"],
        steps: [
            .init(caption: "DNSSECは、署名で本物かを確かめる仕組みです。", events: [
                .marker("権威サーバーが答えたとき"),
                .message(from: 1, to: 2, "wwwのIPは？", tone: .request),
                .note(at: 2, "答えに署名を付ける（DNSSEC）\n署名：鍵で作る、本物だと示すデータ"),
                .message(from: 2, to: 1, "本物のIP", detail: "正しい署名付き", tone: .response),
                .note(at: 1, "署名が正しい\n→ 保存する", tone: .response),
            ]),
            .init(caption: "攻撃者は、正しい署名を付けられません。", events: [
                .marker("攻撃者が先に答えたとき"),
                .message(from: 1, to: 2, "wwwのIPは？", tone: .request),
                .note(at: 0, "鍵がないので\n正しい署名を作れない", tone: .failure),
                .message(from: 0, to: 1, "偽のIP", detail: "正しい署名なし", tone: .failure),
                .note(at: 1, "ポートとIDが当たっていても\n署名が正しくない → 捨てる", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let chain: BlockDiagram = {
        func key(_ id: String, _ text: String, y: CGFloat) -> BlockDiagram.Block { .init(id: id, text: text, x: 0, width: 0.42, y: y) }
        func signed(_ id: String, _ text: String, y: CGFloat) -> BlockDiagram.Block { .init(id: id, text: text, x: 0.58, width: 0.42, y: y) }
        /// 本物と分かった鍵で、その鍵の署名が付いた値を確かめる
        func verify(_ keyID: String, _ signedID: String) -> BlockDiagram.Event {
            .together([.link(from: keyID, to: signedID, .response, label: "署名を\n確認"), .mark([signedID], .response)])
        }
        /// 本物と分かった DS を、1つ下の鍵と比べる
        func compare(_ dsID: String, _ keyID: String) -> BlockDiagram.Event {
            .together([.link(from: dsID, to: keyID, .response), .mark([keyID], .response), .text("\(keyID)Note", "DSと一致する", .response)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "署名を確かめる鍵も、偽物かもしれない\n→ リゾルバーが、矢印の順に確かめる", x: 0, width: 1, y: 0, style: .label, lines: 2),
                .init(id: "rootNote", text: "リゾルバーに設定済み", x: 0, width: 0.42, y: 38, style: .label),
                key("root", "ルートの鍵", y: 64), signed("comDS", "ルートにあるDS", y: 64),
                .init(id: "dsNote", text: "", x: 0.66, width: 0.34, y: 98, style: .note, lines: 2),
                .init(id: "comNote", text: "", x: 0, width: 0.32, y: 120, style: .label),
                key("com", "comの鍵", y: 146), signed("exampleDS", "comにあるDS", y: 146),
                .init(id: "missingNote", text: "", x: 0.58, width: 0.42, y: 176, style: .note, lines: 2),
                .init(id: "exampleNote", text: "", x: 0, width: 0.32, y: 202, style: .label),
                key("example", "example.comの鍵", y: 228), signed("record", "wwwのIP", y: 228),
                .init(id: "result", text: "", x: 0, width: 1, y: 264, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "ルートの鍵から、1つ下の鍵を確かめます。", events: [
                    .mark(["root", "rootNote"], .response),
                    verify("root", "comDS"),
                    .text("dsNote", "DS：1つ下の鍵\nから計算した値"),
                    compare("comDS", "com"),
                ]),
                .init(caption: "同じ確認を、IPアドレスまで続けます。", events: [
                    verify("com", "exampleDS"),
                    compare("exampleDS", "example"),
                    verify("example", "record"),
                    .text("result", "example.comの鍵の署名が付いている\n→ wwwのIPは本物と分かる", .response),
                ]),
                .init(caption: "DSの登録を忘れると、そこで途切れます。", events: [
                    .text("title", "comへのDSの登録を忘れた場合"),
                    .text("dsNote", "DS：1つ下の鍵\nから計算した値"),
                    .together([.mark(["root", "rootNote"], .response), verify("root", "comDS")]),
                    compare("comDS", "com"),
                    .together([.link(from: "com", to: "exampleDS", .failure, isBlocked: true), .text("exampleDS", "DSの登録がない", .failure)]),
                    .text("missingNote", "example.comの鍵を\n確かめられない", .failure),
                    .together([.mark(["record"], .failure), .text("result", "署名を付けていても、確かめずに受け入れる\n→ wwwのIPが偽物でも気付けない", .failure)]),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let https = SequenceDiagram(
        participants: ["ブラウザ\n利用者が使う", "偽のサーバー\n攻撃者が用意した"],
        steps: [
            .init(caption: "HTTPSなら、ブラウザが偽物に気付きます。", events: [
                .marker("https:// で開いたとき"),
                .note(at: 0, "利用者のリゾルバーは、自社で決められない\n→ 偽のIPを受け取ることがある", tone: .failure),
                .message(from: 0, to: 1, "https://www.example.com", detail: "偽のサーバーに届く", tone: .request),
                .message(from: 1, to: 0, "証明書（持ち主を示すデータ）", detail: "www.example.comのものではない", tone: .failure),
                .note(at: 0, "ホスト名の持ち主ではない\n→ 警告を出し、接続を止める", tone: .response),
            ]),
            .init(caption: "HTTPでは、相手を確かめられません。", events: [
                .marker("http:// で開いたとき"),
                .message(from: 0, to: 1, "http://www.example.com", tone: .request),
                .message(from: 1, to: 0, "偽のページ", detail: "証明書のやり取りはない", tone: .failure),
                .note(at: 0, "相手を確かめる仕組みがない\n→ 偽のページが出て、入力も盗み見られる", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "HSTSを設定すると、次からHTTPSで開きます。", events: [
                .marker("HSTSを設定したサイトを、前に開いていたとき"),
                .note(at: 0, "HSTS：次からHTTPSで開くよう\nブラウザに覚えさせる応答ヘッダー"),
                .note(at: 0, "http:// で開こうとしても\nhttps:// に変える", tone: .request),
                .message(from: 0, to: 1, "https://www.example.com", tone: .request),
                .message(from: 1, to: 0, "証明書", detail: "www.example.comのものではない", tone: .failure),
                .note(at: 0, "警告を無視して進むこともできない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let diagnosis: BlockDiagram = {
        let rows = [
            ("今の登録値\n203.0.113.10", "前の登録値\n203.0.113.9", "古い\nキャッシュ", "変える前の答えが残っている → 攻撃ではない", DiagramTone.note),
            ("今の登録値\n203.0.113.10", "覚えのない値\n198.51.100.66", "ポイズニング", "偽の答えのおそれ（CDNなら、違う値でも正常）", .failure),
            ("覚えのない値\n198.51.100.66", "覚えのない値\n198.51.100.66", "登録の\n書き換え", "DNS事業者と、ドメインの購入先の\nアカウントを調べる", .failure),
        ]
        func row(_ index: Int) -> [BlockDiagram.Event] {
            let ids = ["authority\(index)", "resolver\(index)", "cause\(index)"], tone = rows[index].4
            return [
                .text(ids[0], rows[index].0, index == 2 ? tone : .response),
                .text(ids[1], rows[index].1, tone),
                .together([.link(from: ids[1], to: ids[2], tone), .text(ids[2], rows[index].2, tone)]),
                .text("next\(index)", rows[index].3, tone),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "違うIPが返る原因を、2つの値を比べて見分ける", x: 0, width: 1, y: 0, style: .label),
                .init(id: "authorityTitle", text: "権威サーバー\nに登録された値", x: 0, width: 0.32, y: 26, style: .label, lines: 2),
                .init(id: "resolverTitle", text: "リゾルバー\nが返す値", x: 0.34, width: 0.32, y: 26, style: .label, lines: 2),
                .init(id: "causeTitle", text: "疑うもの", x: 0.74, width: 0.26, y: 40, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 72 + CGFloat(index) * 84
                return [
                    .init(id: "authority\(index)", text: "", x: 0, width: 0.32, y: y, lines: 2),
                    .init(id: "resolver\(index)", text: "", x: 0.34, width: 0.32, y: y, lines: 2),
                    .init(id: "cause\(index)", text: "", x: 0.74, width: 0.26, y: y, lines: 2),
                    .init(id: "next\(index)", text: "", x: 0, width: 1, y: y + 44, style: .note, lines: index == 2 ? 2 : 1),
                ]
            },
            steps: [
                .init(caption: "前の値なら、古い答えが残っています。", events: row(0)),
                .init(caption: "リゾルバーだけが違うなら、攻撃を疑います。", events: row(1)),
                .init(caption: "権威サーバーの値も違うなら、登録を疑います。", events: row(2)),
            ]
        )
    }()
}
