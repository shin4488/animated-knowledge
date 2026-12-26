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
        participants: ["アプリ", "注文API", "発行元"],
        steps: [
            .init(caption: "利用者の番号をそのまま送ると、だれでも別の番号に書き換えられます。注文APIには、正しいかどうかが分かりません。", events: [
                .message(from: 0, to: 1, "利用者77です", tone: .failure),
                .message(from: 1, to: 0, "77の注文", tone: .failure),
            ]),
            .init(caption: "発行元に毎回問い合わせれば確かめられます。ただし、APIを呼ぶ回数だけ問い合わせが増え、発行元が止まるとAPIも使えません。", events: [
                .message(from: 0, to: 1, "ランダムな値", tone: .request),
                .message(from: 1, to: 2, "だれの値か", tone: .request),
                .message(from: 2, to: 1, "利用者42", tone: .response),
                .message(from: 1, to: 0, "42の注文", tone: .response),
            ], startsNewPage: true, secondsPerEvent: 0.7),
            .init(caption: "JWTでは、発行元が番号に署名を付けます。注文APIは、先に受け取った鍵で署名を確かめ、書き換えがないと分かれば中の番号を使います。", events: [
                .message(from: 2, to: 1, "確かめる鍵", detail: "先に受け取る", tone: .response),
                .message(from: 2, to: 0, "JWT", detail: "利用者42と署名", tone: .response),
                .message(from: 0, to: 1, "JWT", tone: .request),
                .note(at: 1, "署名を確かめる", tone: .response),
                .message(from: 1, to: 0, "42の注文", tone: .response),
            ], startsNewPage: true, secondsPerEvent: 0.7),
        ]
    )

    private static let structure = TokenStringDiagram(
        parts: [
            ("eyJhbGciOiJFUzI1NiIsInR5cCI6ImF0K2p3dCIsImtpZCI6ImsxIn0", DiagramTone.note.color),
            ("eyJpc3MiOiJodHRwczovL2lkLmV4YW1wbGUiLCJhdWQiOiJvcmRlcnMtYXBpIiwic3ViIjoiNDIiLCJleHAiOjE3OTgwMzU2NDR9", DiagramTone.request.color),
            ("gLRFF0l4aKsQsGHfwwXgqehMhwJPXCXnQrmQkBBKzgvAXWjyKF3Wk94EfctMfSSgvY7qw0dybd0SWJfjDllUhA", DiagramTone.response.color),
        ],
        steps: [
            .init(caption: "JWTは、「.」で区切った3つの部分からなる文字列です。順に、ヘッダー、ペイロード（中身）、署名です。"),
            .init(caption: "ヘッダーをBase64urlから戻すと、署名の方式（alg）、トークンの種類（typ）、使った鍵の名前（kid）が読めます。", part: 0, title: "ヘッダー", lines: [
                #"{ "alg": "ES256","#,
                #"  "typ": "at+jwt","#,
                #"  "kid": "k1" }"#,
            ]),
            .init(caption: "ペイロードには、発行元（iss）、宛先（aud）、利用者（sub）、期限（exp）が入ります。鍵がなくても、だれでも読めます。", part: 1, title: "ペイロード", lines: [
                #"{ "iss": "https://id.example","#,
                #"  "aud": "orders-api","#,
                #"  "sub": "42","#,
                #"  "exp": 1798035644 }"#,
            ]),
            .init(caption: "署名は、前の2つの部分から計算した値です。前の部分を1文字でも変えると、合わなくなります。", part: 2, title: "署名", lines: [
                "80 b4 45 17 49 78 68 ab 10 b0 61 df",
                "c3 05 e0 a9 e8 4c 87 02 4f 5c 25 e7",
                "42 b9 90 90 10 4a ce 0b c0 5d 68 f2",
                "…（全部で64バイト）",
            ]),
        ]
    )

    private static let keys: BlockDiagram = {
        let names = ["発行元", "注文API", "在庫API"]
        func ids(_ row: String) -> [String] { names.indices.map { "\(row)\($0)" } }
        func texts(_ row: String, _ values: [String]) -> [BlockDiagram.Event] { zip(ids(row), values).map { .text($0, $1) } }
        return BlockDiagram(
            blocks: [.init(id: "title", text: "共通鍵の方式（HS256）", x: 0, width: 1, y: 0, style: .label)]
                + names.indices.flatMap { index -> [BlockDiagram.Block] in
                    let x = Double(index) * 0.345
                    return [
                        .init(id: "name\(index)", text: names[index], x: x, width: 0.31, y: 28, style: .label),
                        .init(id: "key\(index)", text: "", x: x, width: 0.31, y: 54),
                        .init(id: "can\(index)", text: "", x: x, width: 0.31, y: 88),
                    ]
                }
                + [
                    .init(id: "leak", text: "", x: 0, width: 1, y: 132, style: .label),
                    .init(id: "result", text: "", x: 0, width: 1, y: 158),
                ],
            steps: [
                .init(caption: "共通鍵の方式では、署名を作る鍵と確かめる鍵が同じです。確かめるだけのAPIも、トークンを作れる鍵を持つことになります。", events:
                    texts("key", ["共通鍵", "共通鍵", "共通鍵"]) + [.mark(ids("key"), .note)]
                        + texts("can", ["作る", "作れる", "作れる"]) + [.mark(["can0"], .response), .mark(["can1", "can2"], .failure)],
                    secondsPerEvent: 0.4),
                .init(caption: "そのため、1つのAPIから鍵が漏れるだけで、すべてのAPIに通る偽のトークンを作られます。", events: [
                    .text("leak", "在庫APIから鍵が漏れると"),
                    .mark(["key2"], .failure),
                    .text("result", "どのAPIにも通る、偽のトークンを作れる"),
                    .mark(["result"], .failure),
                ]),
                .init(caption: "公開鍵の方式では、署名を作れるのは、秘密鍵を持つ発行元だけです。APIに配るのは公開鍵なので、漏れても偽のトークンは作れません。", events: [
                    .text("title", "公開鍵の方式（ES256、RS256など）"),
                ] + texts("key", ["秘密鍵", "公開鍵", "公開鍵"]) + texts("can", ["作る", "確かめる", "確かめる"]) + [
                    .mark(["key0", "can0"], .response),
                    .mark(["key1", "key2", "can1", "can2"], .request),
                    .text("leak", "在庫APIから鍵が漏れても"),
                    .text("result", "偽のトークンは作れない"),
                    .mark(["result"], .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let order: BlockDiagram = {
        let checks = ["1 方式 alg", "2 鍵 kid", "3 署名", "4 発行元 iss・宛先 aud", "5 期限 exp"]
        let ids = ["token"] + checks.indices.map { "check\($0)" } + ["use"]
        let texts = ["届いたトークン"] + checks + ["中身を使う"]
        /// 指定した確認まで進み、`stop` があればそこで止める
        func flow(upTo last: Int, note: String?) -> [BlockDiagram.Event] {
            var events: [BlockDiagram.Event] = []
            for index in 1 ... last {
                let isStop = index == last && note != nil
                events.append(.link(from: ids[index - 1], to: ids[index], .request))
                events.append(.mark([ids[index]], isStop ? .failure : .response))
            }
            if let note {
                events.append(.text("note\(last)", note))
                events.append(.mark(["note\(last)"], .failure))
                events.append(.link(from: ids[last], to: ids[last + 1], .failure, isBlocked: true))
            }
            return events
        }
        return BlockDiagram(
            blocks: ids.indices.flatMap { index -> [BlockDiagram.Block] in [
                .init(id: ids[index], text: texts[index], x: 0, width: 0.58, y: CGFloat(index) * 46),
                .init(id: "note\(index)", text: "", x: 0.6, width: 0.4, y: CGFloat(index) * 46, style: .label),
            ] },
            steps: [
                .init(caption: "1から3で、発行元が作ったものかを確かめます。4と5で、自分宛てで、今も使えるかを確かめます。すべて通ったら、中身を使います。", events: flow(upTo: 6, note: nil), secondsPerEvent: 0.3),
                .init(caption: "algとkidは、署名を確かめる前に読む値なので、信用できません。許可した一覧と比べるだけにします。署名なし（none）は、ここで断ります。", events: flow(upTo: 1, note: "許可した方式ではない"), startsNewPage: true),
                .init(caption: "署名が正しくても、別のAPI向けに作られたトークンのことがあります。発行元と宛先が、設定した値と違えば断ります。", events: flow(upTo: 4, note: "在庫API向け"), startsNewPage: true, secondsPerEvent: 0.35),
            ]
        )
    }()

    private static let results: BlockDiagram = {
        let columns = ["読むだけ", "署名だけ", "すべて"]
        /// トークンの名前と、それぞれの列で通ったかどうか
        let rows: [(name: String, passed: [Bool])] = [
            ("正しいトークン", [true, true, true]),
            ("利用者を書き換え", [true, false, false]),
            ("署名なし（none）", [true, false, false]),
            ("別の発行元", [true, true, false]),
            ("別のAPI向け", [true, true, false]),
            ("期限切れ", [true, true, false]),
            ("期限の記載なし", [true, true, false]),
        ]
        func cell(_ row: Int, _ column: Int) -> String { "cell\(row)-\(column)" }
        func x(_ column: Int) -> Double { 0.39 + Double(column) * 0.205 }
        func show(_ column: Int) -> [BlockDiagram.Event] {
            rows.indices.flatMap { row -> [BlockDiagram.Event] in
                let passed = rows[row].passed[column]
                return [
                    .text(cell(row, column), passed ? "通る" : "断る"),
                    .mark([cell(row, column)], !passed ? .waiting : row == 0 ? .response : .failure),
                ]
            }
        }
        return BlockDiagram(
            blocks: columns.indices.map { .init(id: "head\($0)", text: columns[$0], x: x($0), width: 0.2, y: 0, style: .label) }
                + rows.indices.flatMap { row -> [BlockDiagram.Block] in
                    [.init(id: "row\(row)", text: rows[row].name, x: 0, width: 0.38, y: 28 + CGFloat(row) * 31, style: .label)]
                        + columns.indices.map { .init(id: cell(row, $0), text: "", x: x($0), width: 0.19, y: 28 + CGFloat(row) * 31) }
                },
            steps: [
                .init(caption: "Base64urlから戻して中身を読むだけだと、7つのトークンがすべて通りました。赤は、通ってはいけないものです。", events: show(0), secondsPerEvent: 0.2),
                .init(caption: "署名を確かめると、書き換えと署名なしを断れます。発行元が正しく作ったものは、宛先が違っても、期限が切れていても通ります。", events: show(1), secondsPerEvent: 0.2),
                .init(caption: "発行元、宛先、期限も確かめ、期限の記載を必須にすると、正しいトークンだけが通ります。", events: show(2), secondsPerEvent: 0.2),
            ]
        )
    }()

    private static let algorithmConfusion: BlockDiagram = {
        let names = ["ヘッダーのalg", "署名に使った鍵", "APIの計算", "結果"]
        func texts(_ values: [String]) -> [BlockDiagram.Event] { values.indices.map { .text("value\($0)", values[$0]) } }
        return BlockDiagram(
            blocks: names.indices.flatMap { index -> [BlockDiagram.Block] in [
                .init(id: "name\(index)", text: names[index], x: 0, width: 0.33, y: CGFloat(index) * 52, style: .label),
                .init(id: "value\(index)", text: "", x: 0.35, width: 0.65, y: CGFloat(index) * 52),
            ] },
            steps: [
                .init(caption: "発行元が、秘密鍵を使ってRS256で署名します。APIは、だれでも見られる公開鍵で確かめます。これが正しい使い方です。", events: [
                    .text("value0", "RS256"),
                    .text("value1", "発行元の秘密鍵"),
                    .link(from: "value1", to: "value2", .request),
                    .text("value2", "公開鍵で、RS256を確かめる"),
                    .link(from: "value2", to: "value3", .response),
                    .text("value3", "一致：利用者42"),
                    .mark(["value3"], .response),
                ]),
                .init(caption: "攻撃者は、公開鍵の文字列を共通鍵として使い、HS256で署名します。APIがヘッダーのalgに従うと、手元の公開鍵で同じ計算をして、一致します。", events: [
                    .text("value0", "HS256"),
                    .mark(["value0"], .failure),
                    .text("value1", "公開鍵の文字列"),
                    .mark(["value1"], .failure),
                    .link(from: "value1", to: "value2", .request),
                    .text("value2", "公開鍵で、HS256を計算する"),
                    .link(from: "value2", to: "value3", .failure),
                    .text("value3", "一致：利用者77になりすませる"),
                    .mark(["value3"], .failure),
                ], startsNewPage: true, secondsPerEvent: 0.5),
                .init(caption: "使う方式を、API側でRS256だけに決めておきます。HS256のトークンは、計算する前に断れます。", events: [
                    .text("value0", "HS256"),
                    .text("value1", "公開鍵の文字列"),
                    .link(from: "value1", to: "value2", .failure, isBlocked: true),
                    .text("value2", "計算しない（RS256だけ許可）"),
                    .text("value3", "断る"),
                    .mark(["value3"], .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let jwks = SequenceDiagram(
        participants: ["アプリ", "注文API", "発行元"],
        steps: [
            .init(caption: "発行元は、公開鍵の一覧（JWKS）を決まったURLで公開します。注文APIは、最初のトークンが届いたときに取得し、保存します。", events: [
                .message(from: 0, to: 1, "JWT", detail: "kid=k1", tone: .request),
                .message(from: 1, to: 2, "公開鍵の一覧", tone: .request),
                .message(from: 2, to: 1, "k1", tone: .response),
                .note(at: 1, "k1で確かめる", tone: .response),
            ]),
            .init(caption: "次からは、保存した鍵で確かめます。発行元への通信はありません。", events: [
                .message(from: 0, to: 1, "JWT", detail: "kid=k1", tone: .request),
                .note(at: 1, "k1で確かめる", tone: .response),
            ]),
            .init(caption: "発行元が鍵を増やし、知らないkidのトークンが届いたら、一覧を取り直します。APIの設定は変えずに、新しい鍵を使えます。", events: [
                .message(from: 0, to: 1, "JWT", detail: "kid=k2", tone: .request),
                .message(from: 1, to: 2, "公開鍵の一覧", tone: .request),
                .message(from: 2, to: 1, "k1, k2", tone: .response),
                .note(at: 1, "k2で確かめる", tone: .response),
            ], secondsPerEvent: 0.7),
        ]
    )

    private static let rotation: TimelineDiagram = {
        let old = DiagramTone.waiting.color, new = DiagramTone.request.color
        let ok = DiagramTone.response.color, failed = DiagramTone.failure.color
        return TimelineDiagram(
            groups: [
                .init(title: "一度に入れ替える", lanes: [
                    .init(name: "公開", segments: [.init(start: 0, end: 5, label: "k1", color: old), .init(start: 5, end: 25, label: "k2", color: new)]),
                    .init(name: "署名", segments: [.init(start: 0, end: 5, label: "k1", color: old), .init(start: 5, end: 25, label: "k2", color: new)]),
                    .init(name: "検証", segments: [
                        .init(start: 0, end: 5, label: "成功", color: ok),
                        .init(start: 5, end: 14.5, label: "一部が失敗", color: failed),
                        .init(start: 14.5, end: 25, label: "成功", color: ok),
                    ]),
                ], result: "約9分間、失敗が出る"),
                .init(title: "重ねて入れ替える", lanes: [
                    .init(name: "公開 k1", segments: [.init(start: 0, end: 23, label: "k1", color: old)]),
                    .init(name: "公開 k2", segments: [.init(start: 5, end: 25, label: "k2", color: new)]),
                    .init(name: "署名", segments: [.init(start: 0, end: 10, label: "k1", color: old), .init(start: 10, end: 25, label: "k2", color: new)]),
                    .init(name: "検証", segments: [.init(start: 0, end: 25, label: "成功", color: ok)]),
                ], result: "失敗なし"),
            ],
            steps: [
                .init(caption: "公開する鍵と署名する鍵を、同時にk1からk2へ替えた場合です。APIがまだk2を知らない間と、k1のトークンが残っている間、検証に失敗します。", group: 0, until: 25, motion: 3),
                .init(caption: "先にk2を公開し、APIの保存した一覧が新しくなってから、署名をk2に替えます。", group: 1, until: 15, motion: 2.5),
                .init(caption: "k1で署名したトークンの期限が、すべて切れてから、k1を一覧から外します。途中で失敗するトークンはありません。", group: 1, until: 25, motion: 2.5),
            ],
            end: 25,
            axisLabel: "時間（右端が25分）"
        )
    }()

    private static let revocation = SequenceDiagram(
        participants: ["アプリ", "注文API", "データ\nベース"],
        steps: [
            .init(caption: "利用者42から、管理者の役割を外しました。データベースの値は、すぐに変わります。", events: [
                .note(at: 2, "42をadminから\nmemberに変更"),
            ]),
            .init(caption: "変更の前に発行したトークンには、role=adminが残っています。注文APIはトークンの値を見るため、期限まで管理者として扱います。", events: [
                .message(from: 0, to: 1, "削除", detail: "role=admin", tone: .failure),
                .note(at: 1, "署名も期限も正しい", tone: .response),
                .message(from: 1, to: 0, "200", tone: .failure),
            ]),
            .init(caption: "すぐに止めたいときは、トークンごとの番号（jti）を、拒否する一覧に入れます。APIは、署名の後に一覧も調べます。", events: [
                .note(at: 2, "拒否：t-1001"),
                .message(from: 0, to: 1, "削除", detail: "jti=t-1001", tone: .request),
                .message(from: 1, to: 2, "t-1001は？", tone: .request),
                .message(from: 2, to: 1, "拒否", tone: .failure),
                .message(from: 1, to: 0, "401", tone: .failure),
            ], startsNewPage: true, secondsPerEvent: 0.7),
            .init(caption: "期限が過ぎたトークンは、期限の確認で断れます。一覧に残すのは、期限までで足ります。", events: [
                .note(at: 2, "期限が過ぎたら、t-1001を消す"),
            ]),
        ]
    )

    private static let size = TokenSizeChart(
        bars: [
            .init(name: "セッションID", bytes: 43, step: 0),
            .init(name: "JWT：基本の5項目", bytes: 262, step: 0),
            .init(name: "JWT：権限を20個追加", bytes: 729, step: 1),
            .init(name: "JWT：権限を100個追加", bytes: 2574, step: 1),
            .init(name: "JWT：権限を200個追加", bytes: 4865, step: 2),
        ],
        limit: ("Cookieの上限", 4096),
        end: 5000,
        captions: [
            "セッションIDは、32バイトのランダムな値を文字にした43バイトです。発行元、宛先、利用者、発行時刻、期限を入れたJWTは、262バイトになりました。",
            "「orders:read」のような権限の名前を入れると、数に応じて長くなります。この長さを、リクエストのたびに送ります。",
            "200個では、Cookieの上限を超えました。Chromeは、超えたCookieをエラーを出さずに捨てるため、ログインできない不具合として現れます。",
        ]
    )

    private static let comparison: BlockDiagram = {
        let names = ["kid", "iss", "aud", "exp"]
        let token = ["k1", "https://id.example", "orders-api", "10:05"]
        let settings = ["k1, k2", "https://id.example", "orders-api", "今は 10:00"]
        /// 1行だけ、トークンの値を変えて比べる
        func page(_ caption: String, row: Int, value: String, error: String) -> BlockDiagram.Step {
            .init(caption: caption, events: names.indices.map { .text("token\($0)", $0 == row ? value : token[$0]) } + [
                .mark(names.indices.filter { $0 < row }.flatMap { ["token\($0)", "setting\($0)"] }, .response),
                .mark(["token\(row)", "setting\(row)"], .failure),
                .text("error", error),
                .mark(["error"], .failure),
            ], startsNewPage: true)
        }
        return BlockDiagram(
            blocks: [
                .init(id: "tokenHead", text: "トークンの値", x: 0.14, width: 0.42, y: 0, style: .label),
                .init(id: "settingHead", text: "APIの設定", x: 0.58, width: 0.42, y: 0, style: .label),
            ] + names.indices.flatMap { row -> [BlockDiagram.Block] in [
                .init(id: "name\(row)", text: names[row], x: 0, width: 0.12, y: 28 + CGFloat(row) * 34, style: .label),
                .init(id: "token\(row)", text: token[row], x: 0.14, width: 0.42, y: 28 + CGFloat(row) * 34),
                .init(id: "setting\(row)", text: settings[row], x: 0.58, width: 0.42, y: 28 + CGFloat(row) * 34),
            ] } + [.init(id: "error", text: "", x: 0, width: 1, y: 176)],
            steps: [
                page("kidが一覧にないときは、開発環境など、別の発行元のトークンを疑います。鍵を入れ替えた直後なら、APIが古い一覧を持っています。", row: 0, value: "dev-1", error: "PyJWKClientError"),
                page("issは、文字列がすべて同じでなければ断られます。末尾の「/」の有無でも失敗します。設定には、トークンと同じ文字列を書きます。", row: 1, value: "https://id.example/", error: "InvalidIssuerError"),
                page("audが画面のアプリのIDなら、APIにIDトークンを送っています。アクセストークンに替えます。", row: 2, value: "web-client", error: "InvalidAudienceError"),
                page("期限が過ぎています。取り直しの処理が動いているかを見ます。発行した直後に起きるなら、サーバーの時計のずれを確かめます。", row: 3, value: "09:57", error: "ExpiredSignatureError"),
            ]
        )
    }()
}
