import KnowledgeUI
import SwiftUI

/// JWT の記事に差し込むアニメーション。トークンの値、通る・断るの結果、大きさは、実際に動かして確かめたもの
enum JWTScenes {
    static let all: [KnowledgeScene] = [
        why.scene(id: "jwt-why"),
        structure.scene(id: "jwt-structure"),
        keys.scene(id: "jwt-keys"),
        order.scene(id: "jwt-check-order"),
        results.scene(id: "jwt-check-results"),
        algorithmConfusion.scene(id: "jwt-alg-confusion"),
        jwks.scene(id: "jwt-jwks"),
        rotation.scene(id: "jwt-rotation"),
        revocation.scene(id: "jwt-revocation"),
        size.scene(id: "jwt-size"),
        comparison.scene(id: "jwt-compare"),
    ]

    private static let why = SequenceDiagram(
        participants: ["アプリ\n利用者42が使う", "注文API\n注文を返す", "発行元\nログインを担当"],
        steps: [
            .init(caption: "番号だけを送ると、書き換えられます。", events: [
                .marker("番号をそのまま送る場合"),
                .message(from: 0, to: 1, "利用者77です", detail: "番号を書き換えた", tone: .failure),
                .note(at: 1, "本当に77か\n分からない", tone: .failure),
                .message(from: 1, to: 0, "77の注文", detail: "他人の注文が渡る", tone: .failure),
            ]),
            .init(caption: "発行元に聞けば、確かめられます。", events: [
                .marker("発行元に、毎回問い合わせる場合"),
                .message(from: 0, to: 1, "ランダムな値", detail: "ログイン時に\n受け取った値", tone: .request),
                .message(from: 1, to: 2, "だれの値か", tone: .request),
                .message(from: 2, to: 1, "利用者42", tone: .response),
                .message(from: 1, to: 0, "42の注文", tone: .response),
            ], startsNewPage: true),
            .init(caption: "ただし、発行元に頼りきりになります。", events: [
                .note(at: 1, "呼ばれるたびに\n問い合わせが増える", tone: .waiting),
                .note(at: 2, "停止すると", tone: .failure),
                .note(at: 1, "確かめられず\nAPIも使えない", tone: .failure),
            ]),
            .init(caption: "JWTは、番号に署名を付けて渡します。", events: [
                .marker("JWTの場合"),
                .message(from: 2, to: 1, "確かめる鍵", detail: "先に渡しておく", tone: .response),
                .message(from: 2, to: 0, "JWT", detail: "利用者42＋署名\n署名＝書き換えを見つける値", tone: .response),
            ], startsNewPage: true),
            .init(caption: "注文APIが、自分で確かめられます。", events: [
                .message(from: 0, to: 1, "JWT", detail: "利用者42＋署名", tone: .request),
                .note(at: 1, "手元の鍵で署名を確かめる\n→ 書き換えなし", tone: .response),
                .message(from: 1, to: 0, "42の注文", tone: .response),
                .note(at: 1, "発行元に問い合わせない", tone: .response),
            ]),
        ]
    )

    private static let structure = TokenStringDiagram(
        parts: [
            ("eyJhbGciOiJFUzI1NiIsInR5cCI6ImF0K2p3dCIsImtpZCI6ImsxIn0", DiagramTone.note.color),
            ("eyJpc3MiOiJodHRwczovL2lkLmV4YW1wbGUiLCJhdWQiOiJvcmRlcnMtYXBpIiwic3ViIjoiNDIiLCJleHAiOjE3OTgwMzU2NDR9", DiagramTone.request.color),
            ("gLRFF0l4aKsQsGHfwwXgqehMhwJPXCXnQrmQkBBKzgvAXWjyKF3Wk94EfctMfSSgvY7qw0dybd0SWJfjDllUhA", DiagramTone.response.color),
        ],
        steps: [
            .init(caption: "JWTは、3つの部分をつないだ文字列です。", title: "JWTは、3つの部分を「.」で区切る", lines: [
                .init(code: "ヘッダー", meaning: "署名の方式や、鍵の名前", part: 0),
                .init(code: "ペイロード", meaning: "利用者や、期限", part: 1),
                .init(code: "署名", meaning: "書き換えを見つける値", part: 2),
            ]),
            .init(caption: "ヘッダーは、確かめ方の情報です。", title: "ヘッダーを元に戻すと", part: 0, lines: [
                .init(code: #"{ "alg": "ES256","#, meaning: "署名の方式"),
                .init(code: #"  "typ": "at+jwt","#, meaning: "トークンの種類"),
                .init(code: #"  "kid": "k1" }"#, meaning: "鍵の名前"),
            ], note: "URLで使える文字に変えただけ（Base64url）\n→ 元に戻すと読める"),
            .init(caption: "ペイロードは、だれでも読めます。", title: "ペイロードを元に戻すと", part: 1, lines: [
                .init(code: #"{ "iss": "https://id.example","#, meaning: "発行元"),
                .init(code: #"  "aud": "orders-api","#, meaning: "宛先"),
                .init(code: #"  "sub": "42","#, meaning: "利用者"),
                .init(code: #"  "exp": 1798035644 }"#, meaning: "期限"),
            ], note: "暗号化されていない\n→ 鍵がなくても、だれでも読める", tone: .failure),
            .init(caption: "署名は、前の2つから計算した値です。", title: "署名を元に戻すと", part: 2, lines: [
                .init(code: "80 b4 45 17 49 78 68 ab …", meaning: "64バイトの値"),
            ], note: "前の2つと、発行元の鍵から計算した値\n→ 1文字でも変わると合わない", tone: .response),
            .init(caption: "書き換えると、署名が合わなくなります。", title: "利用者を42から77に変えると", part: 1, lines: [
                .init(code: #"  "sub": "77""#, meaning: "上の2文字が変わる"),
                .init(code: "付いている署名", meaning: "42のときの値のまま"),
            ], note: "中身と署名が合わない\n→ 書き換えに気付ける", tone: .failure,
            tampered: "eyJpc3MiOiJodHRwczovL2lkLmV4YW1wbGUiLCJhdWQiOiJvcmRlcnMtYXBpIiwic3ViIjoiNzciLCJleHAiOjE3OTgwMzU2NDR9"),
        ]
    )

    private static let keys: BlockDiagram = {
        let names = ["発行元\n署名を作る", "注文API\n署名を確かめる", "在庫API\n署名を確かめる"]
        func texts(_ row: String, _ values: [String], _ tones: [DiagramTone?]) -> [BlockDiagram.Event] {
            values.indices.map { .text("\(row)\($0)", values[$0], tones[$0]) }
        }
        return BlockDiagram(
            blocks: [.init(id: "title", text: "共通鍵の方式（HS256）", x: 0, width: 1, y: 0, style: .label)]
                + names.indices.flatMap { index -> [BlockDiagram.Block] in
                    let x = Double(index) * 0.345
                    return [
                        .init(id: "name\(index)", text: names[index], x: x, width: 0.31, y: 26, style: .label, lines: 2),
                        .init(id: "key\(index)", text: " ", x: x, width: 0.31, y: 68),
                        .init(id: "can\(index)", text: "", x: x, width: 0.31, y: 98, style: .note, lines: 2),
                    ]
                }
                + [
                    .init(id: "attacker", text: "", x: 0.69, width: 0.31, y: 190),
                    .init(id: "fake", text: "", x: 0.16, width: 0.32, y: 190),
                    .init(id: "result", text: "", x: 0, width: 1, y: 230, style: .note, lines: 2),
                ],
            steps: [
                .init(caption: "作る鍵と確かめる鍵が、同じです。", events: [
                    .together(texts("key", ["共通鍵", "共通鍵", "共通鍵"], [.note, .note, .note])),
                    .text("can0", "この鍵で\n作る", .response),
                    .together(texts("can", ["この鍵で\n作る", "確かめる鍵で\n作れてしまう", "確かめる鍵で\n作れてしまう"], [.response, .failure, .failure])),
                ]),
                .init(caption: "1つ漏れるだけで、全体に影響します。", events: [
                    .together([.link(from: "can2", to: "attacker", .failure, label: "鍵が漏れる"), .text("attacker", "攻撃者", .failure)]),
                    .together([.link(from: "attacker", to: "fake", .failure, label: "作る"), .text("fake", "偽のトークン", .failure)]),
                    .link(from: "fake", to: "can1", .failure, label: "通る"),
                    .text("result", "どのAPIにも通る\n偽のトークンを作られる", .failure),
                ]),
                .init(caption: "作る鍵と確かめる鍵を、分ける方式です。", events: [
                    .text("title", "公開鍵の方式（ES256、RS256など）"),
                    .text("key0", "秘密鍵", .response),
                    .together(texts("key", ["秘密鍵", "公開鍵", "公開鍵"], [.response, .request, .request])),
                    .text("can0", "この鍵で\n作る", .response),
                    .together(texts("can", ["この鍵で\n作る", "確かめる\nことだけできる", "確かめる\nことだけできる"], [.response, .request, .request])),
                ], startsNewPage: true),
                .init(caption: "公開鍵が漏れても、偽物は作れません。", events: [
                    .together([.link(from: "can2", to: "attacker", .waiting, label: "鍵が漏れる"), .text("attacker", "攻撃者", .failure)]),
                    .together([.link(from: "attacker", to: "fake", .failure, isBlocked: true), .text("fake", "作れない", .response)]),
                    .text("result", "トークンを作れるのは\n秘密鍵を持つ、発行元だけ", .response),
                ]),
            ]
        )
    }()

    private static let order: BlockDiagram = {
        let checks = ["1 方式 alg", "2 鍵 kid", "3 署名", "4 発行元 iss・宛先 aud", "5 期限 exp"]
        let questions = ["許可した方式か", "知っている鍵か", "書き換えがないか", "発行元も宛先も正しいか", "期限の前か", "すべて通った後に使う"]
        let ids = ["token"] + checks.indices.map { "check\($0)" } + ["use"]
        let texts = ["注文APIに届いたトークン"] + checks + ["中身を使う"]
        /// `row` 番目の確認へ進む
        func pass(_ row: Int) -> BlockDiagram.Event {
            .together([.link(from: ids[row - 1], to: ids[row], .request), .mark([ids[row]], .response), .text("note\(row)", questions[row - 1], .response)])
        }
        func fail(_ row: Int, _ note: String) -> [BlockDiagram.Event] {
            [
                .together([.link(from: ids[row - 1], to: ids[row], .request), .mark([ids[row]], .failure), .text("note\(row)", note, .failure)]),
                .link(from: ids[row], to: ids[row + 1], .failure, isBlocked: true),
            ]
        }
        return BlockDiagram(
            blocks: ids.indices.flatMap { index -> [BlockDiagram.Block] in [
                .init(id: ids[index], text: texts[index], x: 0, width: 0.52, y: CGFloat(index) * 46),
                .init(id: "note\(index)", text: "", x: 0.54, width: 0.46, y: CGFloat(index) * 46, style: .label),
            ] } + [
                .init(id: "reason1", text: "", x: 0.55, width: 0.45, y: 84, style: .note, lines: 4),
                .init(id: "reason4", text: "", x: 0.55, width: 0.45, y: 222, style: .note, lines: 3),
            ],
            steps: [
                .init(caption: "まず、発行元が作ったものかを確かめます。", events: (1 ... 3).map(pass)),
                .init(caption: "次に、自分宛てで、使えるかを確かめます。", events: (4 ... 6).map(pass)),
                .init(caption: "署名のないトークンは、最初に断ります。", events: [
                    .text("token", "署名なし（alg=none）"),
                ] + fail(1, "許可した方式ではない") + [
                    .text("reason1", "algとkidは、署名を\n確かめる前に読む値\n→ 信用せず、許可した\n一覧と比べるだけ"),
                ], startsNewPage: true),
                .init(caption: "署名が正しくても、宛先が違えば断ります。", events: [
                    .text("token", "在庫API向けのトークン"),
                ] + (1 ... 3).map(pass) + fail(4, "注文API宛てではない") + [
                    .text("reason4", "発行元が作ったものでも\n使ってよい相手が違う\n→ 断る"),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let results: BlockDiagram = {
        let columns = ["中身を\n読むだけ", "署名だけ\n確かめる", "すべて\n確かめる"]
        let rows = ["正しいトークン", "利用者を書き換え", "署名なし（none）", "別の発行元（同じ鍵）", "別のAPI向け", "期限切れ", "期限の記載なし"]
        func x(_ column: Int) -> Double { 0.39 + Double(column) * 0.205 }
        /// 正しい扱いを緑、危険な扱いを赤にする
        func show(_ column: Int, _ rows: ClosedRange<Int>, passes: Bool) -> BlockDiagram.Event {
            .together(rows.map { .text("cell\($0)-\(column)", passes ? "通る" : "断る", passes && $0 > 0 ? .failure : .response) })
        }
        return BlockDiagram(
            blocks: [.init(id: "head", text: "届いたトークン", x: 0, width: 0.38, y: 14, style: .label)]
                + columns.indices.map { .init(id: "head\($0)", text: columns[$0], x: x($0), width: 0.19, y: 0, style: .label, lines: 2) }
                + rows.indices.flatMap { row -> [BlockDiagram.Block] in
                    [.init(id: "row\(row)", text: rows[row], x: 0, width: 0.38, y: 44 + CGFloat(row) * 31, style: .label)]
                        + columns.indices.map { .init(id: "cell\(row)-\($0)", text: " ", x: x($0), width: 0.19, y: 44 + CGFloat(row) * 31) }
                }
                + [.init(id: "note", text: "", x: 0, width: 1, y: 266, style: .note, lines: 2)],
            steps: [
                .init(caption: "読むだけでは、どれも通ってしまいます。", events: [
                    show(0, 0 ... 0, passes: true),
                    show(0, 1 ... 6, passes: true),
                    .text("note", "赤＝断るべきなのに、通ってしまう\n不正なトークンが、6つとも通る", .failure),
                ]),
                .init(caption: "署名で断れるのは、2つだけです。", events: [
                    .together([.text("note", ""), show(1, 0 ... 0, passes: true)]),
                    show(1, 1 ... 2, passes: false),
                    show(1, 3 ... 6, passes: true),
                    .text("note", "署名が正しければ、同じ鍵を使う開発環境の\nトークンも、期限切れのトークンも通る", .failure),
                ]),
                .init(caption: "確かめる項目を、すべてそろえます。", events: [
                    .together([.text("note", ""), show(2, 0 ... 0, passes: true)]),
                    show(2, 1 ... 6, passes: false),
                    .text("note", "発行元、宛先、期限を確かめ、期限を必須にする\n→ 正しいトークンだけが通る", .response),
                ]),
            ]
        )
    }()

    private static let algorithmConfusion = BlockDiagram(
        blocks: [
            .init(id: "title", text: "正しい使い方：秘密鍵で作り、公開鍵で確かめる", x: 0, width: 1, y: 0, style: .label),
            .init(id: "maker", text: "発行元", x: 0, width: 0.57, y: 28, lines: 2),
            .init(id: "token", text: "", x: 0, width: 0.57, y: 104, lines: 2),
            .init(id: "api", text: "注文API", x: 0, width: 0.57, y: 180, lines: 2),
            .init(id: "public", text: "公開鍵\nだれでも見られる", x: 0.68, width: 0.32, y: 104, lines: 2),
            .init(id: "note", text: "", x: 0, width: 1, y: 230, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "公開鍵は、確かめるために使います。", events: [
                .text("maker", "発行元\n秘密鍵で、署名を作る", .response),
                .together([.link(from: "maker", to: "token", .response, label: "署名を付ける"), .text("token", "トークン（利用者42）\nalg：RS256＝公開鍵の方式", .response)]),
                .link(from: "token", to: "api", .request, label: "送る"),
                .together([.link(from: "public", to: "api", .request, label: "使う"), .text("api", "注文API\n公開鍵で、署名を確かめる", .request)]),
                .text("note", "署名が合う → 利用者42として扱う", .response),
            ]),
            .init(caption: "攻撃者は、公開鍵で署名を作ります。", events: [
                .text("title", "攻撃：公開鍵を、共通鍵として使う"), .text("maker", "攻撃者"),
                .together([.link(from: "public", to: "maker", .failure, label: "使う"), .text("maker", "攻撃者\n公開鍵の文字列で、署名を作る", .failure)]),
                .together([.link(from: "maker", to: "token", .failure, label: "署名を付ける"), .text("token", "トークン（利用者77）\nalg：HS256＝共通鍵の方式", .failure)]),
                .text("note", "algは、送る人が自由に書ける\nHS256＝作る鍵と、確かめる鍵が同じ方式"),
            ], startsNewPage: true),
            .init(caption: "APIがalgに従うと、だまされます。", events: [
                .together([.link(from: "token", to: "api", .failure, label: "送る"), .text("api", "注文API\nalgに従い、HS256で計算する", .failure)]),
                .link(from: "public", to: "api", .failure, label: "使う"),
                .text("note", "攻撃者と、鍵も計算も同じなので、署名が合う\n→ 利用者77になりすませる", .failure),
            ]),
            .init(caption: "使う方式を、APIの設定で決めておきます。", events: [
                .text("title", "防ぐ方法：APIが、方式を決めておく"), .text("maker", "攻撃者\n公開鍵の文字列で、署名を作る"),
                .text("token", "トークン（利用者77）\nalg：HS256＝共通鍵の方式"),
                .text("api", "注文API\nRS256だけを許可する", .response),
                .link(from: "token", to: "api", .failure, isBlocked: true),
                .text("note", "許可した方式ではない\n→ 署名を計算する前に断る", .response),
            ], startsNewPage: true),
        ]
    )

    private static let jwks = SequenceDiagram(
        participants: ["アプリ\nJWTを送る", "注文API\nJWTを確かめる", "発行元\n公開鍵を配る"],
        steps: [
            .init(caption: "必要になったときに、鍵を取りに行きます。", events: [
                .message(from: 0, to: 1, "JWT", detail: "鍵の名前 kid=k1", tone: .request),
                .note(at: 1, "k1の鍵を持っていない", tone: .waiting),
                .message(from: 1, to: 2, "公開鍵の一覧は？", detail: "決まったURL", tone: .request),
                .message(from: 2, to: 1, "一覧（JWKS）", detail: "k1", tone: .response),
                .note(at: 1, "一覧を保存し\nk1で確かめる", tone: .response),
            ]),
            .init(caption: "次からは、保存した鍵を使います。", events: [
                .marker("2回目から"),
                .message(from: 0, to: 1, "JWT", detail: "kid=k1", tone: .request),
                .note(at: 1, "保存したk1で確かめる\n（発行元とは通信しない）", tone: .response),
            ]),
            .init(caption: "知らない鍵なら、一覧を取り直します。", events: [
                .marker("発行元が、鍵を増やした後"),
                .note(at: 2, "k2を追加し\nk2で署名する"),
                .message(from: 0, to: 1, "JWT", detail: "kid=k2", tone: .request),
                .note(at: 1, "k2は、保存した一覧にない", tone: .waiting),
                .message(from: 1, to: 2, "公開鍵の一覧は？", tone: .request),
                .message(from: 2, to: 1, "一覧（JWKS）", detail: "k1, k2", tone: .response),
                .note(at: 1, "k2で確かめる\n（APIの設定は変えない）", tone: .response),
            ], startsNewPage: true),
            .init(caption: "取り直しを抑え、発行元への通信を増やしません。", events: [
                .marker("でたらめなkidを送り続けられたとき"),
                .message(from: 0, to: 1, "JWT", detail: "kid=zzz1", tone: .failure),
                .message(from: 1, to: 2, "公開鍵の一覧は？", tone: .request),
                .message(from: 2, to: 1, "一覧（JWKS）", detail: "k1, k2", tone: .response),
                .note(at: 1, "zzz1はない → 断る", tone: .response),
                .message(from: 0, to: 1, "JWT", detail: "kid=zzz2", tone: .failure),
                .note(at: 1, "取り直しの間隔に、下限がある\n→ 続けては取り直さず、断る", tone: .response),
                .note(at: 2, "問い合わせが\n増えない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    /// 失敗する鍵の順と時間は、知らない kid で取り直さないAPIを、時計を進めながら動かして確かめた
    private static let rotation: BlockDiagram = {
        let condition = "APIが一覧を保存する時間は5分、トークンの期限は10分"
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "一度に入れ替える場合\n\(condition)", x: 0, width: 1, y: 0, style: .label, lines: 2),
                .init(id: "issuerName", text: "発行元", x: 0, width: 0.42, y: 44, style: .label),
                .init(id: "apiName", text: "注文API", x: 0.58, width: 0.42, y: 44, style: .label),
                .init(id: "published", text: "公開している鍵\nk1", x: 0, width: 0.42, y: 68, lines: 2),
                .init(id: "saved", text: "保存した一覧\nk1", x: 0.58, width: 0.42, y: 68, lines: 2),
                .init(id: "signing", text: "署名に使う鍵\nk1", x: 0, width: 0.42, y: 114, lines: 2),
                .init(id: "token1", text: "k1で署名したトークン", x: 0, width: 0.42, y: 168),
                .init(id: "token2", text: "", x: 0, width: 0.42, y: 202),
                .init(id: "result1", text: "", x: 0.58, width: 0.42, y: 168),
                .init(id: "result2", text: "", x: 0.58, width: 0.42, y: 202),
                .init(id: "note", text: "", x: 0, width: 1, y: 240, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "公開する鍵と署名の鍵を、同時に替えます。", events: [
                    .together([.text("published", "公開している鍵\nk2だけ", .request), .text("signing", "署名に使う鍵\nk2", .request)]),
                    .text("token2", "k2で署名したトークン", .request),
                    .together([.link(from: "token2", to: "result2", .failure, label: "確かめる"), .text("result2", "失敗", .failure)]),
                    .together([.mark(["saved"], .failure), .text("note", "知らない鍵でも、5分たつまで取り直さないAPI\n→ k2の鍵がないので、確かめられない", .failure)]),
                ]),
                .init(caption: "一覧が新しくなると、次はk1が通りません。", events: [
                    .text("note", "5分たったので、一覧を取り直す", .note),
                    .together([.link(from: "published", to: "saved", .request, label: "取り直す"), .text("saved", "保存した一覧\nk2だけ", .request)]),
                    .together([.link(from: "token2", to: "result2", .response, label: "確かめる"), .text("result2", "成功", .response)]),
                    .together([.link(from: "token1", to: "result1", .failure, label: "確かめる"), .text("result1", "失敗", .failure)]),
                    .text("note", "期限の前なのに、k1の鍵がもうない\n→ 失敗は、入れ替えから最長で10分間続く", .failure),
                ]),
                .init(caption: "まず、新しい鍵の公開だけをします。", events: [
                    .text("title", "重ねて入れ替える場合\n\(condition)"),
                    .text("published", "公開している鍵\nk1とk2", .response),
                    .text("note", "署名は、まだk1のまま\n5分より長く待ち、APIに行き渡らせる"),
                    .together([.link(from: "published", to: "saved", .response, label: "取り直す"), .text("saved", "保存した一覧\nk1とk2", .response)]),
                ], startsNewPage: true),
                .init(caption: "次に、署名を新しい鍵に替えます。", events: [
                    .together([.text("signing", "署名に使う鍵\nk2", .request), .text("note", "")]),
                    .text("token2", "k2で署名したトークン", .request),
                    .together([.link(from: "token2", to: "result2", .response, label: "確かめる"), .text("result2", "成功", .response)]),
                    .together([.link(from: "token1", to: "result1", .response, label: "確かめる"), .text("result1", "成功", .response)]),
                    .text("note", "APIは両方の鍵を持っている\n→ どちらのトークンも通る", .response),
                ]),
                .init(caption: "最後に、古い鍵を外します。", events: [
                    .text("note", "10分より長く待つ", .note),
                    .together([.text("token1", "k1は期限切れ", .waiting), .text("result1", "使われない", .waiting)]),
                    .text("published", "公開している鍵\nk2だけ", .request),
                    .text("note", "k1のトークンが残っていないので\n外しても、失敗が出ない", .response),
                ]),
            ]
        )
    }()

    private static let revocation = SequenceDiagram(
        participants: ["アプリ\n利用者42が使う", "注文API\n役割を見て許す", "データベース\n今の役割を持つ"],
        steps: [
            .init(caption: "役割は、データベースではすぐ変わります。", events: [
                .note(at: 2, "42の役割を変更\n管理者(admin)→member"),
            ]),
            .init(caption: "発行したトークンの中身は、変わりません。", events: [
                .message(from: 0, to: 1, "削除したい", detail: "変更前のJWT\nrole=admin", tone: .request),
                .note(at: 1, "署名も期限も正しい\n→ 管理者として扱う", tone: .failure),
                .message(from: 1, to: 0, "200", detail: "削除できてしまう", tone: .failure),
                .marker("トークンの期限まで続く"),
            ]),
            .init(caption: "止めたいトークンの番号を、登録します。", events: [
                .marker("すぐに止めたいとき"),
                .note(at: 2, "拒否する一覧に、JWTの番号\nt-1001を入れる"),
                .message(from: 0, to: 1, "削除したい", detail: "JWTの番号\njti=t-1001", tone: .request),
                .note(at: 1, "署名を確かめた後に\n拒否する一覧も調べる"),
                .message(from: 1, to: 2, "拒否する番号か", detail: "t-1001", tone: .request),
                .message(from: 2, to: 1, "一覧にある", tone: .failure),
                .message(from: 1, to: 0, "401", detail: "断る", tone: .response),
            ], startsNewPage: true),
            .init(caption: "登録は、期限まで残せば足ります。", events: [
                .marker("トークンの期限が過ぎた後"),
                .message(from: 0, to: 1, "削除したい", detail: "JWTの番号\njti=t-1001", tone: .request),
                .note(at: 1, "期限の確認だけで断れる\n（一覧を調べなくてよい）", tone: .response),
                .note(at: 2, "t-1001を一覧から消す", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let size = TokenSizeChart(
        limit: ("Cookieの上限（名前と値の合計）", 4096),
        end: 5000,
        steps: [
            .init(caption: "JWTは、中身を持つ分だけ長くなります。", bars: [
                .init(name: "セッションID：ログイン記録の番号", bytes: 43),
                .init(name: "JWT：基本の5項目", bytes: 262),
            ], note: "JWTは、中身をすべて持つ\n（発行元、宛先、利用者、発行時刻、期限）"),
            .init(caption: "項目を増やすほど、長くなります。", bars: [
                .init(name: "JWT：権限を20個追加", bytes: 729),
                .init(name: "JWT：権限を100個追加", bytes: 2574),
            ], note: "「orders:read」のような権限の名前が並ぶ\nこの長さを、リクエストのたびに送る"),
            .init(caption: "入れすぎると、Cookieに入りません。", bars: [
                .init(name: "JWT：権限を200個追加", bytes: 4865),
            ], note: "Chromeは、上限を超えたCookieを\nエラーを出さずに捨てる → ログインできない", tone: .failure),
        ]
    )

    private static let comparison: BlockDiagram = {
        let names = ["kid\n鍵の名前", "iss\n発行元", "aud\n宛先", "exp\n期限"]
        let token = ["k1", "https://id.example", "orders-api", "10:05"]
        let settings = ["k1, k2", "https://id.example", "orders-api", "今は 10:00"]
        func y(_ row: Int) -> CGFloat { 26 + CGFloat(row) * 42 }
        /// 1行だけ、トークンの値を変えて比べる
        func page(_ caption: String, row: Int, value: String, error: String, note: String) -> BlockDiagram.Step {
            .init(caption: caption, events: [.text("token\(row)", value)] + (0 ..< row).map {
                .together([.mark(["token\($0)", "setting\($0)"], .response), .text("result\($0)", "○", .response)])
            } + [
                .together([.mark(["token\(row)", "setting\(row)"], .failure), .text("result\(row)", "✕", .failure)]),
                .text("error", "エラー（PyJWTの例）：" + error, .failure),
                .text("note", note),
            ], startsNewPage: true)
        }
        return BlockDiagram(
            blocks: [
                .init(id: "tokenHead", text: "トークンの値", x: 0.17, width: 0.38, y: 0, style: .label),
                .init(id: "settingHead", text: "APIの設定", x: 0.62, width: 0.38, y: 0, style: .label),
            ] + names.indices.flatMap { row -> [BlockDiagram.Block] in [
                .init(id: "name\(row)", text: names[row], x: 0, width: 0.17, y: y(row), style: .label, lines: 2),
                .init(id: "token\(row)", text: token[row], x: 0.17, width: 0.38, y: y(row) + 7),
                .init(id: "result\(row)", text: "", x: 0.55, width: 0.07, y: y(row) + 7, style: .label),
                .init(id: "setting\(row)", text: settings[row], x: 0.62, width: 0.38, y: y(row) + 7),
            ] } + [
                .init(id: "error", text: "", x: 0, width: 1, y: 202),
                .init(id: "note", text: "", x: 0, width: 1, y: 234, style: .note, lines: 2),
            ],
            steps: [
                page("鍵の名前が、APIの一覧にない場合です。", row: 0, value: "dev-1", error: "PyJWKClientError",
                     note: "開発環境など、別の発行元のトークンを疑う\n鍵を入れ替えた直後なら、APIの一覧が古い"),
                page("発行元の文字列が、違う場合です。", row: 1, value: "https://id.example/", error: "InvalidIssuerError",
                     note: "末尾の「/」が付くだけでも、断られる\n→ 設定に、トークンと同じ文字列を書く"),
                page("宛先が、このAPIではない場合です。", row: 2, value: "web-client", error: "InvalidAudienceError",
                     note: "宛先が画面のアプリ＝IDトークンを送っている\n→ APIを呼ぶための、アクセストークンに替える"),
                page("期限が、過ぎている場合です。", row: 3, value: "09:57", error: "ExpiredSignatureError",
                     note: "新しいトークンに取り直す処理を見る\n発行した直後なら、サーバーの時計のずれを見る"),
            ]
        )
    }()
}
