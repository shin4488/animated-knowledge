import KnowledgeUI
import SwiftUI

/// CDN の記事に差し込むアニメーション。保存・キー・期限切れ・障害の動きと件数は、nginx 1.31 を2段に置いて確かめたもの
enum CDNScenes {
    static let all: [KnowledgeScene] = [
        distance.scene(id: "cdn-distance"),
        load.scene(id: "cdn-load"),
        request.scene(id: "cdn-request"),
        tier.scene(id: "cdn-tier"),
        directives.scene(id: "cdn-directives"),
        key.scene(id: "cdn-key"),
        leak.scene(id: "cdn-leak"),
        update.scene(id: "cdn-update"),
        purgeLoad.scene(id: "cdn-purge-load"),
        revalidate.scene(id: "cdn-revalidate"),
        originError.scene(id: "cdn-origin-error"),
        headers.scene(id: "cdn-headers"),
    ]

    /// 日本から HTTPS で新しく接続し、curl で5回計った中央値
    private static let distance = TimelineDiagram(
        groups: [
            .init(title: "米国東部のサーバーから直接", lanes: [
                .init(name: "HTTPS", segments: [
                    .init(start: 0, end: 180, label: "TCP接続", color: DiagramTone.request.color),
                    .init(start: 180, end: 390, label: "TLS", color: DiagramTone.note.color),
                    .init(start: 390, end: 580, label: "応答", color: DiagramTone.response.color),
                ]),
            ], result: "580ミリ秒"),
            .init(title: "近くの拠点から", lanes: [
                .init(name: "HTTPS", segments: [.init(start: 0, end: 28, color: DiagramTone.response.color)]),
            ], result: "28ミリ秒"),
        ],
        steps: [
            .init(caption: "日本から、米国東部のサーバーに接続しました。1往復に約180ミリ秒かかり、接続、暗号化の準備、応答で3往復します。", group: 0, until: 580, motion: 3),
            .init(caption: "近くの拠点に保存した応答なら、1往復は約5ミリ秒です。同じ3往復でも、28ミリ秒で終わります。", group: 1, until: 28, motion: 1.2),
        ],
        end: 600,
        axisLabel: "接続を始めてからの時間"
    )

    private static let load: BlockDiagram = {
        let places = [("東京", "600件"), ("ロンドン", "300件"), ("米国", "100件")]
        return BlockDiagram(
            blocks: places.indices.map { .init(id: "u\($0)", text: "\(places[$0].0) \(places[$0].1)", x: Double($0) * 0.35, width: 0.3, y: 0) }
                + places.indices.map { .init(id: "e\($0)", text: "", x: Double($0) * 0.35, width: 0.3, y: 66) }
                + [
                    .init(id: "origin", text: "オリジン", x: 0.3, width: 0.4, y: 132),
                    .init(id: "result", text: "", x: 0, width: 1, y: 164, style: .label),
                ],
            steps: [
                .init(caption: "60秒の間に、各地から同じページへ合計1,000件のリクエストが来る例です。CDNがなければ、すべてがオリジンに届きます。", events:
                    places.indices.map { .link(from: "u\($0)", to: "origin", .request) } + [
                        .mark(["origin"], .failure), .text("result", "オリジンに届くのは1,000件"), .mark(["result"], .failure),
                    ], secondsPerEvent: 0.5),
                .init(caption: "CDNは、拠点ごとに最初の1件だけを取り寄せて保存し、残りは保存した応答を返します。オリジンに届くのは、3件です。", events:
                    places.indices.map { .text("e\($0)", "拠点") }
                    + places.indices.map { .link(from: "u\($0)", to: "e\($0)", .request) }
                    + places.indices.map { .link(from: "e\($0)", to: "origin", .request) }
                    + [
                        .mark(places.indices.map { "e\($0)" }, .response),
                        .text("result", "オリジンに届くのは3件"), .mark(["result"], .response),
                    ], startsNewPage: true, secondsPerEvent: 0.45),
            ]
        )
    }()

    private static let request = SequenceDiagram(
        participants: ["ブラウザ", "DNS", "拠点", "オリジン"],
        steps: [
            .init(caption: "ホスト名を問い合わせると、CDNのIPアドレスが返ります。ブラウザは、オリジンではなく、近くの拠点に接続します。", events: [
                .message(from: 0, to: 1, "名前解決", tone: .request),
                .message(from: 1, to: 0, "CDNのIP", tone: .response),
                .message(from: 0, to: 2, "GET /top", tone: .request),
            ]),
            .init(caption: "拠点に応答がなければ、オリジンから取り寄せ、保存してから返します。これをミスと呼びます。", events: [
                .note(at: 2, "ない（ミス）", tone: .waiting),
                .message(from: 2, to: 3, "GET /top", tone: .request),
                .message(from: 3, to: 2, "200 OK", tone: .response),
                .note(at: 2, "保存する"),
                .message(from: 2, to: 0, "200 OK", tone: .response),
            ]),
            .init(caption: "次に同じページへのリクエストが来たら、保存した応答を返します。これをヒットと呼びます。オリジンには届きません。", events: [
                .message(from: 0, to: 2, "GET /top", tone: .request),
                .note(at: 2, "ある（ヒット）", tone: .response),
                .message(from: 2, to: 0, "200 OK", tone: .response),
            ]),
        ]
    )

    private static let tier: BlockDiagram = {
        let places = ["東京", "ロンドン", "米国"]
        return BlockDiagram(
            blocks: places.indices.map { .init(id: "e\($0)", text: places[$0], x: Double($0) * 0.35, width: 0.3, y: 0) } + [
                .init(id: "mid", text: "中間のキャッシュ", x: 0.25, width: 0.5, y: 66),
                .init(id: "origin", text: "オリジン", x: 0.25, width: 0.5, y: 132),
                .init(id: "result", text: "", x: 0, width: 1, y: 164, style: .label),
            ],
            steps: [
                .init(caption: "東京の拠点にも、中間のキャッシュにもなければ、オリジンから取り寄せます。応答は、通った両方の場所に保存されます。", events: [
                    .link(from: "e0", to: "mid", .request),
                    .link(from: "mid", to: "origin", .request),
                    .mark(["mid"], .response), .text("e0", "東京：保存"), .mark(["e0"], .response),
                ]),
                .init(caption: "拠点どうしは、保存した応答を共有しません。ロンドンの拠点ではミスになりますが、中間のキャッシュから受け取れます。", events: [
                    .link(from: "e1", to: "mid", .request),
                    .text("e1", "ロンドン：保存"), .mark(["e1"], .response),
                    .link(from: "e2", to: "mid", .request),
                    .text("e2", "米国：保存"), .mark(["e2"], .response),
                    .text("result", "オリジンに届くのは1件"), .mark(["result"], .response),
                ]),
            ]
        )
    }()

    private static let directives: BlockDiagram = {
        let rows = ["max-age=60", "max-age=0, s-maxage=300", "private", "no-store"]
        func events(_ index: Int, cdn: (String, DiagramTone), browser: (String, DiagramTone)) -> [BlockDiagram.Event] {
            [
                .mark(["key\(index)"], .request),
                .text("cdn\(index)", cdn.0), .mark(["cdn\(index)"], cdn.1),
                .text("browser\(index)", browser.0), .mark(["browser\(index)"], browser.1),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "keyHead", text: "Cache-Control", x: 0, width: 0.53, y: 0, style: .label),
                .init(id: "cdnHead", text: "CDN", x: 0.55, width: 0.215, y: 0, style: .label),
                .init(id: "browserHead", text: "ブラウザ", x: 0.785, width: 0.215, y: 0, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(index) * 34
                return [
                    .init(id: "key\(index)", text: rows[index], x: 0, width: 0.53, y: y),
                    .init(id: "cdn\(index)", text: "", x: 0.55, width: 0.215, y: y),
                    .init(id: "browser\(index)", text: "", x: 0.785, width: 0.215, y: y),
                ]
            },
            steps: [
                .init(caption: "max-age だけを書くと、CDNもブラウザも、同じ60秒の間そのまま使います。", events:
                    events(0, cdn: ("60秒", .response), browser: ("60秒", .response)), secondsPerEvent: 0.4),
                .init(caption: "s-maxage は、CDNなどの共有のキャッシュだけに効きます。CDNは300秒使い、ブラウザは毎回CDNに確認します。", events:
                    events(1, cdn: ("300秒", .response), browser: ("毎回確認", .note)), secondsPerEvent: 0.4),
                .init(caption: "private を付けると、CDNは保存しません。保存できるのは、その利用者のブラウザだけです。", events:
                    events(2, cdn: ("保存しない", .waiting), browser: ("保存できる", .response)), secondsPerEvent: 0.4),
                .init(caption: "no-store は、CDNにもブラウザにも保存させません。", events:
                    events(3, cdn: ("保存しない", .waiting), browser: ("保存しない", .waiting)), secondsPerEvent: 0.4),
            ]
        )
    }()

    private static let key: BlockDiagram = {
        let urls = ["/?lang=ja&utm=a", "/?lang=ja&utm=b", "/?lang=en&utm=c"]
        func page(
            _ policy: String, keys: [String], results: [(String, DiagramTone)], note: String, tone: DiagramTone, caption: String, isFirst: Bool = false
        ) -> BlockDiagram.Step {
            .init(
                caption: caption,
                events: [.text("policy", policy), .mark(["policy"], .request)] + urls.indices.flatMap { index -> [BlockDiagram.Event] in
                    [
                        .link(from: "u\(index)", to: "k\(index)", .request), .text("k\(index)", keys[index]),
                        .text("r\(index)", results[index].0), .mark(["r\(index)"], results[index].1),
                    ]
                } + [.text("note", note), .mark(["note"], tone)],
                startsNewPage: true,
                secondsPerEvent: 0.3
            )
        }
        return BlockDiagram(
            blocks: [
                .init(id: "policy", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "urlHead", text: "リクエスト", x: 0, width: 0.38, y: 28, style: .label),
                .init(id: "keyHead", text: "キー", x: 0.44, width: 0.38, y: 28, style: .label),
                .init(id: "resultHead", text: "結果", x: 0.84, width: 0.16, y: 28, style: .label),
            ] + urls.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 54 + CGFloat(index) * 34
                return [
                    .init(id: "u\(index)", text: urls[index], x: 0, width: 0.38, y: y),
                    .init(id: "k\(index)", text: "", x: 0.44, width: 0.38, y: y),
                    .init(id: "r\(index)", text: "", x: 0.84, width: 0.16, y: y),
                ]
            } + [.init(id: "note", text: "", x: 0, width: 1, y: 156, style: .label)],
            steps: [
                page(
                    "キー：パスとすべてのクエリ文字列", keys: urls, results: [("ミス", .waiting), ("ミス", .waiting), ("ミス", .waiting)],
                    note: "同じ日本語のページを、2回取り寄せる", tone: .note,
                    caption: "utm は、どの広告から来たかを記録する値で、ページの内容を変えません。キーに入れると、同じページでも別のものとして扱われます。"
                ),
                page(
                    "キー：パスだけ", keys: ["/", "/", "/"], results: [("ミス", .waiting), ("ヒット", .response), ("ヒット", .failure)],
                    note: "英語の利用者に、日本語が返る", tone: .failure,
                    caption: "クエリ文字列をすべて外すと、内容を変える lang も区別されません。先に保存された日本語のページが、英語の利用者にも返ります。"
                ),
                page(
                    "キー：パスと lang", keys: ["/?lang=ja", "/?lang=ja", "/?lang=en"], results: [("ミス", .waiting), ("ヒット", .response), ("ミス", .waiting)],
                    note: "同じ内容だけを、使い回せる", tone: .response,
                    caption: "キーをパスと lang にすると、内容が同じリクエストだけがヒットします。"
                ),
            ]
        )
    }()

    private static let leak = SequenceDiagram(
        participants: ["利用者A", "利用者B", "拠点", "オリジン"],
        steps: [
            .init(caption: "ログイン中の利用者Aが、注文の一覧を開きました。拠点は、すべての応答を保存する設定になっています。", events: [
                .message(from: 0, to: 2, "GET /orders", detail: "Cookie: A", tone: .request),
                .message(from: 2, to: 3, "/orders", tone: .request),
                .message(from: 3, to: 2, "Aの注文", tone: .response),
                .note(at: 2, "保存する"),
                .message(from: 2, to: 0, "Aの注文", tone: .response),
            ], secondsPerEvent: 0.7),
            .init(caption: "利用者BのCookieは違いますが、キーは同じ /orders です。拠点は、保存してあるAの注文をBに返します。", events: [
                .message(from: 1, to: 2, "/orders", detail: "Cookie: B", tone: .request),
                .message(from: 2, to: 1, "Aの注文", tone: .failure),
            ]),
            .init(caption: "応答に no-store を付けると、拠点は保存しません。Bのリクエストはオリジンまで届き、Bの注文が返ります。", events: [
                .message(from: 3, to: 2, "Aの注文", detail: "no-store", tone: .response),
                .note(at: 2, "保存しない", tone: .waiting),
                .message(from: 1, to: 2, "/orders", detail: "Cookie: B", tone: .request),
                .message(from: 2, to: 3, "/orders", tone: .request),
                .message(from: 3, to: 2, "Bの注文", detail: "no-store", tone: .response),
                .message(from: 2, to: 1, "Bの注文", tone: .response),
            ], startsNewPage: true, secondsPerEvent: 0.7),
        ]
    )

    private static let update: TimelineDiagram = {
        let old = DiagramTone.request.color, stale = DiagramTone.failure.color, fresh = DiagramTone.response.color
        func updated(_ name: String) -> TimelineDiagram.Lane {
            .init(name: name, segments: [
                .init(start: 0, end: 10, label: "旧", color: old), .init(start: 10, end: 70, label: "新しい内容", color: fresh),
            ])
        }
        return TimelineDiagram(
            groups: [
                .init(title: "max-age=3600", lanes: [
                    updated("オリジン"), updated("拠点"),
                    .init(name: "ブラウザ", segments: [
                        .init(start: 0, end: 10, label: "旧", color: old),
                        .init(start: 10, end: 60, label: "古いまま", color: stale),
                        .init(start: 60, end: 70, label: "新", color: fresh),
                    ]),
                ], result: "50分遅れる"),
                .init(title: "max-age=0, s-maxage=3600", lanes: [
                    updated("オリジン"), updated("拠点"), updated("ブラウザ"),
                ], result: "すぐに変わる"),
            ],
            steps: [
                .init(caption: "保存されてから10分後に、オリジンの内容を更新し、CDNからも削除しました。拠点は、新しい内容を取り寄せます。", group: 0, until: 20, motion: 1.6),
                .init(caption: "ブラウザに保存された分は、CDNから削除しても消えません。max-age の60分が過ぎるまで、古い内容が表示されます。", group: 0, until: 70, motion: 2.4),
                .init(caption: "CDNだけに s-maxage で長く保存させ、ブラウザには毎回確認させます。CDNから削除すれば、すぐに新しい内容になります。", group: 1, until: 70, motion: 3),
            ],
            end: 70,
            axisLabel: "保存してからの時間（0〜70分）"
        )
    }()

    /// 1,000ページ（人気は順位に反比例）へ毎秒200件を送り、期限60秒の nginx からオリジンに届いた件数を1秒ごとに数えた結果
    private static let purgeLoad = OriginLoadChart(
        series: [
            .init(title: "すべてを削除", counts: [
                20, 21, 26, 19, 15, 20, 15, 16, 19, 15, 20, 14, 19, 17, 13,
                114, 69, 64, 46, 46, 49, 25, 38, 32, 27, 21, 23, 18, 13, 18, 17, 17, 11, 15, 17, 10, 12, 11, 18, 8,
            ], tone: .failure),
            .init(title: "変えた1ページだけを削除", counts: [
                18, 23, 24, 19, 16, 18, 15, 17, 18, 19, 17, 12, 23, 12, 20,
                16, 14, 12, 12, 18, 10, 13, 14, 12, 11, 8, 11, 7, 4, 9, 13, 12, 9, 8, 8, 11, 4, 11, 10, 8,
            ], tone: .response),
        ],
        secondsBefore: 15,
        steps: [
            .init(caption: "毎秒200件のリクエストを、1,000ページに送りました。応答は60秒保存します。オリジンに届くのは、毎秒18件ほどです。", series: 0, until: 15, motion: 1.6),
            .init(caption: "すべてを削除すると、直後の1秒に114件が届きました。ふだんの約6倍です。", series: 0, until: 40, motion: 2),
            .init(caption: "変えた1ページだけを削除したときは、ふだんの量から増えませんでした。", series: 1, until: 40, motion: 2.4),
        ]
    )

    /// 応答に200ミリ秒かかるオリジンで計った結果
    private static let revalidate: TimelineDiagram = {
        let origin = TimelineDiagram.Segment(start: 0, end: 205, label: "新しい応答を作る", color: DiagramTone.request.color)
        return TimelineDiagram(
            groups: [
                .init(title: "max-age=60", lanes: [
                    .init(name: "1人目", segments: [
                        .init(start: 0, end: 205, label: "取り寄せが終わるまで待つ", color: .clear, style: .waiting),
                        .init(start: 205, end: 213, color: DiagramTone.response.color),
                    ]),
                    .init(name: "オリジン", segments: [origin]),
                ], result: "209ミリ秒待つ"),
                .init(title: "stale-while-revalidate を追加", lanes: [
                    .init(name: "1人目", segments: [.init(start: 0, end: 8, color: DiagramTone.note.color)]),
                    .init(name: "オリジン", segments: [origin]),
                    .init(name: "2人目", segments: [.init(start: 225, end: 233, color: DiagramTone.response.color)]),
                ], result: "1ミリ秒で返る"),
            ],
            steps: [
                .init(caption: "期限が切れた直後のリクエストは、オリジンが新しい応答を作り終えるまで待たされます。", group: 0, until: 213, motion: 2),
                .init(caption: "stale-while-revalidate を付けると、期限が切れた応答（橙）をすぐに返し、裏で取り寄せます。", group: 1, until: 205, motion: 2),
                .init(caption: "取り寄せが終わった後の2人目からは、新しい応答（緑）が返ります。", group: 1, until: 240, motion: 1),
            ],
            end: 240,
            axisLabel: "期限が切れた後の時間（ミリ秒）"
        )
    }()

    private static let originError = SequenceDiagram(
        participants: ["利用者", "拠点", "オリジン"],
        steps: [
            .init(caption: "期限が切れた後に取り寄せようとすると、オリジンが500を返しました。stale-if-error を付けておくと、期限の切れた応答で代わりに答えます。", events: [
                .message(from: 0, to: 1, "GET /top", tone: .request),
                .message(from: 1, to: 2, "GET /top", tone: .request),
                .message(from: 2, to: 1, "500", tone: .failure),
                .note(at: 1, "期限切れの応答を使う"),
                .message(from: 1, to: 0, "200 OK", tone: .response),
            ], secondsPerEvent: 0.7),
            .init(caption: "保存していないページは、代わりに返すものがありません。エラーが、そのまま利用者に届きます。", events: [
                .message(from: 0, to: 1, "GET /new", tone: .request),
                .message(from: 1, to: 2, "GET /new", tone: .request),
                .message(from: 2, to: 1, "500", tone: .failure),
                .message(from: 1, to: 0, "500", tone: .failure),
            ], secondsPerEvent: 0.7),
        ]
    )

    private static let headers = MessageDiagram(
        messages: [
            .init(title: "保存した応答を返したとき", parts: [
                .init(name: "保存の指定", lines: ["cache-control: s-maxage=300"], color: DiagramTone.request.color),
                .init(name: "経過した秒数", lines: ["age: 120"], color: DiagramTone.note.color),
                .init(name: "処理の結果", lines: ["cache-status: ExampleCDN;", "  hit; ttl=180"], color: DiagramTone.response.color),
            ]),
            .init(title: "オリジンから取り寄せたとき", parts: [
                .init(name: "処理の結果", lines: ["cache-status: ExampleCDN;", "  fwd=uri-miss; stored"], color: DiagramTone.waiting.color),
            ]),
        ],
        steps: [
            .init(caption: "オリジンが、300秒まで保存してよいと指定した応答です。", message: 0, parts: [0]),
            .init(caption: "Ageは、オリジンが応答を作るか、変更がないと確認してからの秒数です。この行があれば、途中のキャッシュから返されています。", message: 0, parts: [1]),
            .init(caption: "Cache-Statusは、キャッシュが処理の結果を書くヘッダーです。hitは保存した応答を返したこと、ttlは期限までの残りの秒数を示します。", message: 0, parts: [2]),
            .init(caption: "fwdは、オリジン側へ転送した理由です。uri-missなら、このURLの応答が保存されていませんでした。", message: 1, parts: [0]),
        ]
    )
}
