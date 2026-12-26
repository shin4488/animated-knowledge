import KnowledgeUI
import SwiftUI

/// キャッシュの記事に差し込むアニメーション。順序と件数は、Redis 7.4 と PostgreSQL 16 で確かめたもの
enum CacheScenes {
    static let all: [KnowledgeScene] = [
        benefit.scene(id: "cache-benefit"),
        aside.scene(id: "cache-aside"),
        location.scene(id: "cache-location"),
        expiry.scene(id: "cache-ttl"),
        rewrite.scene(id: "cache-rewrite"),
        staleSet.scene(id: "cache-stale-set"),
        stampede.scene(id: "cache-stampede"),
        jitter.scene(id: "cache-jitter"),
        negative.scene(id: "cache-negative"),
        eviction.scene(id: "cache-eviction"),
        hitRate.scene(id: "cache-hit-rate"),
        outage.scene(id: "cache-outage"),
    ]

    private static let benefit: TimelineDiagram = {
        func query(_ name: String) -> TimelineDiagram.Lane {
            .init(name: name, segments: [.init(start: 0, end: 37, label: "データベースで集計", color: DiagramTone.request.color)])
        }
        func hit(_ name: String) -> TimelineDiagram.Lane {
            .init(name: name, segments: [.init(start: 0, end: 0.6, color: DiagramTone.response.color)])
        }
        return TimelineDiagram(
            groups: [
                .init(title: "キャッシュなし", lanes: [query("1回目"), query("2回目"), query("3回目")], result: "集計は3回"),
                .init(title: "キャッシュあり", lanes: [query("1回目"), hit("2回目"), hit("3回目")], result: "集計は1回"),
            ],
            steps: [
                .init(caption: "売れ筋の上位10件を、100万行から集計します。1回に37ミリ秒かかり、画面が開かれるたびに同じ計算を繰り返します。", group: 0, until: 37, motion: 2.5),
                .init(caption: "1回目の結果をキャッシュに保存すると、2回目からは0.2ミリ秒で返せます。データベースの集計は、1回で済みます。", group: 1, until: 37, motion: 2.5),
            ],
            end: 40,
            axisLabel: "1回の読み取りにかかる時間"
        )
    }()

    private static let aside = SequenceDiagram(
        participants: ["アプリ", "キャッシュ", "データベース"],
        steps: [
            .init(caption: "商品1を読みます。先にキャッシュを調べましたが、まだ保存されていません。これをミスと呼びます。", events: [
                .message(from: 0, to: 1, "商品1", tone: .request),
                .message(from: 1, to: 0, "なし", tone: .waiting),
            ]),
            .init(caption: "データベースから読み、300秒の期限を付けてキャッシュに保存します。", events: [
                .message(from: 0, to: 2, "商品1を読む", tone: .request),
                .message(from: 2, to: 0, "1200円", tone: .response),
                .message(from: 0, to: 1, "保存", detail: "期限 300秒", tone: .note),
            ]),
            .init(caption: "次に読むときは、キャッシュから返ります。これをヒットと呼びます。300秒の間、データベースには問い合わせません。", events: [
                .message(from: 0, to: 1, "商品1", tone: .request),
                .message(from: 1, to: 0, "1200円", tone: .response),
            ]),
        ]
    )

    private static let location = BlockDiagram(
        blocks: [
            .init(id: "headA", text: "アプリのメモリに置く", x: 0, width: 1, y: 0, style: .label),
            .init(id: "a1", text: "サーバー1", x: 0, width: 0.4, y: 28),
            .init(id: "a2", text: "サーバー2", x: 0.6, width: 0.4, y: 28),
            .init(id: "m1", text: "1200円", x: 0, width: 0.4, y: 58),
            .init(id: "m2", text: "1200円", x: 0.6, width: 0.4, y: 58),
            .init(id: "noteA", text: "", x: 0, width: 1, y: 88, style: .label),
            .init(id: "headB", text: "共有のキャッシュに置く", x: 0, width: 1, y: 130, style: .label),
            .init(id: "b1", text: "サーバー1", x: 0, width: 0.4, y: 158),
            .init(id: "b2", text: "サーバー2", x: 0.6, width: 0.4, y: 158),
            .init(id: "shared", text: "1200円", x: 0.3, width: 0.4, y: 222),
            .init(id: "noteB", text: "", x: 0, width: 1, y: 252, style: .label),
        ],
        steps: [
            .init(caption: "アプリのメモリに置くと、サーバーごとに別の値を持ちます。サーバー1で価格を更新しても、サーバー2の値は古いままです。", events: [
                .text("m1", "1000円"), .mark(["m1"], .response),
                .mark(["m2"], .failure),
                .text("noteA", "サーバーによって、価格が違う"), .mark(["noteA"], .failure),
            ]),
            .init(caption: "Redisなどの共有のキャッシュに置くと、どのサーバーも同じ値を読みます。その代わり、毎回ネットワークの通信が要ります。", events: [
                .link(from: "b1", to: "shared", .request),
                .text("shared", "1000円"), .mark(["shared"], .response),
                .link(from: "shared", to: "b2", .response),
                .text("noteB", "どのサーバーでも、同じ価格"), .mark(["noteB"], .response),
            ]),
        ]
    )

    private static let expiry: TimelineDiagram = {
        let old = DiagramTone.failure.color, fresh = DiagramTone.response.color
        let database = TimelineDiagram.Lane(name: "元の値", segments: [
            .init(start: 0, end: 25, label: "1200円", color: DiagramTone.request.color),
            .init(start: 25, end: 90, label: "1000円", color: fresh),
        ])
        return TimelineDiagram(
            groups: [
                .init(title: "期限 60秒", lanes: [
                    database,
                    .init(name: "返す値", segments: [
                        .init(start: 0, end: 25, label: "1200円", color: DiagramTone.request.color),
                        .init(start: 25, end: 60, label: "古い1200円", color: old),
                        .init(start: 60, end: 90, label: "1000円", color: fresh),
                    ]),
                ], result: "読み直しは60秒ごと"),
                .init(title: "期限 10秒", lanes: [
                    database,
                    .init(name: "返す値", segments: [
                        .init(start: 0, end: 10, color: DiagramTone.request.color),
                        .init(start: 10, end: 20, color: DiagramTone.request.color),
                        .init(start: 20, end: 25, color: DiagramTone.request.color),
                        .init(start: 25, end: 30, color: old),
                    ] + (3 ..< 9).map { .init(start: Double($0) * 10, end: Double($0 + 1) * 10, color: fresh) }),
                ], result: "読み直しは10秒ごと"),
            ],
            steps: [
                .init(caption: "価格を1200円で保存した25秒後に、データベースの価格が1000円に変わりました。", group: 0, until: 40, motion: 1.8),
                .init(caption: "期限の60秒が過ぎるまで、キャッシュは古い価格を返し続けます。期限の後に読み直して、新しい価格になります。", group: 0, until: 90, motion: 2),
                .init(caption: "期限を10秒にすると、古い価格が出るのは5秒で済みます。その代わり、データベースから読み直す回数は6倍になります。", group: 1, until: 90, motion: 3),
            ],
            end: 90,
            axisLabel: "保存してからの秒数（0〜90）"
        )
    }()

    private static let rewrite = SequenceDiagram(
        participants: ["更新A", "データ\nベース", "キャッシュ", "更新B"],
        steps: [
            .init(caption: "更新Aが価格を1000円に、続けて更新Bが900円に変えました。正しい価格は、後から更新した900円です。", events: [
                .message(from: 0, to: 1, "1000円", tone: .request),
                .message(from: 3, to: 1, "900円", tone: .request),
                .note(at: 1, "900円", tone: .response),
            ]),
            .init(caption: "それぞれがキャッシュを書き換えます。更新Aの処理が遅れて順序が入れ替わると、キャッシュには1000円が残ります。", events: [
                .message(from: 3, to: 2, "900円", tone: .request),
                .message(from: 0, to: 2, "1000円", tone: .failure),
                .note(at: 2, "1000円が残る", tone: .failure),
            ]),
            .init(caption: "書き換えずに、消すことにします。どちらが先に消しても、結果は「空」で同じです。次の読み取りが、900円を保存します。", events: [
                .message(from: 0, to: 1, "1000円", tone: .request),
                .message(from: 3, to: 1, "900円", tone: .request),
                .message(from: 3, to: 2, "消す", tone: .request),
                .message(from: 0, to: 2, "消す", tone: .request),
                .note(at: 2, "空", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let staleSet = SequenceDiagram(
        participants: ["読む処理", "キャッシュ", "データ\nベース", "更新"],
        steps: [
            .init(caption: "キャッシュが空のときに、読む処理がデータベースから1200円を読みました。キャッシュには、まだ保存していません。", events: [
                .message(from: 0, to: 1, "調べる", tone: .request),
                .message(from: 1, to: 0, "なし", tone: .waiting),
                .message(from: 0, to: 2, "読む", tone: .request),
                .message(from: 2, to: 0, "1200円", tone: .response),
            ], secondsPerEvent: 0.7),
            .init(caption: "その間に、価格が1000円に更新され、キャッシュも消されました。まだ空なので、消しても何も変わりません。", events: [
                .message(from: 3, to: 2, "1000円", tone: .request),
                .message(from: 3, to: 1, "消す", tone: .request),
            ]),
            .init(caption: "読む処理が、先に読んだ1200円を保存します。消した後に古い値が入ったため、期限が切れるまで残ります。", events: [
                .message(from: 0, to: 1, "1200円", tone: .failure),
                .note(at: 1, "期限まで1200円", tone: .failure),
            ]),
        ]
    )

    private static let stampede: BlockDiagram = {
        let readers = (0 ..< 4).map { "r\($0)" }
        return BlockDiagram(
            blocks: [
                .init(id: "cache", text: "キャッシュ：空", x: 0.2, width: 0.6, y: 0),
            ] + readers.indices.map { .init(id: readers[$0], text: "処理\($0 + 1)", x: Double($0) * 0.26, width: 0.22, y: 72) } + [
                .init(id: "db", text: "データベース", x: 0.2, width: 0.6, y: 144),
                .init(id: "result", text: "", x: 0, width: 1, y: 176, style: .label),
            ],
            steps: [
                .init(caption: "よく読まれるキーの期限が切れました。同時に来た読み取りは、すべてミスになります。", events:
                    readers.map { .link(from: $0, to: "cache", .waiting) }, secondsPerEvent: 0.5),
                .init(caption: "全員がデータベースで同じ集計を始めます。負荷が重なって1回あたりが遅くなり、その間にも次の読み取りが来ます。", events:
                    readers.map { .link(from: $0, to: "db", .failure) } + [
                        .mark(["db"], .failure), .text("result", "同じ集計が4回"), .mark(["result"], .failure),
                    ], secondsPerEvent: 0.4),
                .init(caption: "作り直すのを1つに限ります。先に作り直す権利（ロック）を取った処理1だけが集計し、ほかは少し待ちます。", events: [
                    .mark(["r0"], .note), .text("r0", "作り直す"),
                    .mark(["r1", "r2", "r3"], .waiting), .text("r1", "待つ"), .text("r2", "待つ"), .text("r3", "待つ"),
                    .link(from: "r0", to: "db", .request),
                    .text("result", "集計は1回"), .mark(["result"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.4),
                .init(caption: "結果を保存すると、待っていた読み取りは、キャッシュから受け取れます。", events: [
                    .link(from: "r0", to: "cache", .note),
                    .text("cache", "キャッシュ：保存済み"), .mark(["cache"], .response),
                    .link(from: "cache", to: "r1", .response), .link(from: "cache", to: "r2", .response), .link(from: "cache", to: "r3", .response),
                    .text("r1", "受け取る"), .text("r2", "受け取る"), .text("r3", "受け取る"), .mark(["r1", "r2", "r3"], .response),
                ], secondsPerEvent: 0.35),
            ]
        )
    }()

    /// 1,000件のキーに期限を付けて Redis に保存し、残り時間を1秒ごとに数えた結果
    private static let jitter = ExpiryChart(
        series: [
            .init(title: "すべて300秒", start: 300, counts: [1_000], tone: .failure),
            .init(title: "270〜330秒のどれか", start: 270, counts: [
                14, 21, 13, 20, 23, 25, 16, 15, 18, 24, 13, 13, 18, 17, 18, 16, 22, 16, 15, 15, 12,
                16, 16, 13, 11, 21, 11, 13, 17, 19, 21, 17, 27, 19, 15, 21, 13, 13, 12, 17, 17,
                16, 17, 15, 19, 13, 15, 15, 13, 15, 10, 20, 19, 15, 10, 11, 18, 15, 16, 13, 22,
            ], tone: .response),
        ],
        captions: [
            "夜間の処理で、1,000件のキーを一度に保存しました。期限をすべて300秒にすると、300秒後の1秒間に全部が切れます。",
            "期限を270〜330秒からランダムに選ぶと、期限切れが散らばります。1秒間に切れるのは、多くても27件でした。",
        ],
        range: 260 ... 340
    )

    private static let negative = SequenceDiagram(
        participants: ["アプリ", "キャッシュ", "データベース"],
        steps: [
            .init(caption: "存在しない商品99999を読みます。データベースにもないため、キャッシュには何も保存しません。", events: [
                .message(from: 0, to: 1, "商品99999", tone: .request),
                .message(from: 1, to: 0, "なし", tone: .waiting),
                .message(from: 0, to: 2, "商品99999を読む", tone: .request),
                .message(from: 2, to: 0, "0件", tone: .failure),
            ], secondsPerEvent: 0.7),
            .init(caption: "次に同じ商品を読んでも、キャッシュは空のままです。何度読んでも、毎回データベースまで届きます。", events: [
                .message(from: 0, to: 1, "商品99999", tone: .request),
                .message(from: 1, to: 0, "なし", tone: .waiting),
                .message(from: 0, to: 2, "商品99999を読む", tone: .request),
                .message(from: 2, to: 0, "0件", tone: .failure),
            ], secondsPerEvent: 0.7),
            .init(caption: "「存在しない」という結果を、30秒の期限で保存します。次からは、キャッシュだけで「存在しない」と答えられます。", events: [
                .message(from: 0, to: 2, "商品99999を読む", tone: .request),
                .message(from: 2, to: 0, "0件", tone: .failure),
                .message(from: 0, to: 1, "「存在しない」", detail: "期限 30秒", tone: .note),
                .message(from: 0, to: 1, "商品99999", tone: .request),
                .message(from: 1, to: 0, "存在しない", tone: .response),
            ], startsNewPage: true, secondsPerEvent: 0.7),
        ]
    )

    private static let eviction: BlockDiagram = {
        let rows = [("session:8", "なし", "60分前"), ("session:9", "なし", "1分前"), ("product:1", "あり", "20分前"), ("product:2", "あり", "5分前")]
        return BlockDiagram(
            blocks: [
                .init(id: "policy", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "keyHead", text: "キー", x: 0, width: 0.42, y: 30, style: .label),
                .init(id: "ttlHead", text: "期限", x: 0.45, width: 0.2, y: 30, style: .label),
                .init(id: "usedHead", text: "最後の利用", x: 0.68, width: 0.32, y: 30, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 56 + CGFloat(index) * 32
                return [
                    .init(id: "key\(index)", text: rows[index].0, x: 0, width: 0.42, y: y),
                    .init(id: "ttl\(index)", text: rows[index].1, x: 0.45, width: 0.2, y: y),
                    .init(id: "used\(index)", text: rows[index].2, x: 0.68, width: 0.32, y: y),
                ]
            } + [
                .init(id: "new", text: "product:3 を保存", x: 0, width: 0.55, y: 196),
                .init(id: "result", text: "", x: 0.58, width: 0.42, y: 196, style: .label),
            ],
            steps: [
                .init(caption: "メモリの上限に達したところへ、新しいキーを保存します。初期設定のnoevictionでは何も消さず、保存がエラーになります。", events: [
                    .text("policy", "noeviction"), .mark(["policy"], .request),
                    .mark(["new"], .failure),
                    .text("result", "保存できない"), .mark(["result"], .failure),
                ]),
                .init(caption: "allkeys-lruは、長く使われていないキーから消します。期限のないセッション（ログインの記録）も消え、ログインが切れます。", events: [
                    .text("policy", "allkeys-lru"), .mark(["policy"], .request),
                    .mark(["key0", "ttl0", "used0"], .failure),
                    .text("result", "session:8が消える"), .mark(["result"], .failure),
                    .mark(["new"], .response),
                ], startsNewPage: true),
                .init(caption: "volatile-lruは、期限のあるキーだけから選んで消します。期限のないセッションは残ります。", events: [
                    .text("policy", "volatile-lru"), .mark(["policy"], .request),
                    .mark(["key2", "ttl2", "used2"], .note),
                    .text("result", "product:1が消える"), .mark(["result"], .note),
                    .mark(["new"], .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let hitRate: BlockDiagram = {
        let results = [("99%", 10), ("90%", 100), ("停止中", 1_000)]
        let widest = 0.5
        func events(_ index: Int, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            [.text("bar\(index)", " "), .mark(["bar\(index)"], tone), .text("count\(index)", "\(results[index].1.formatted())回"), .mark(["count\(index)"], tone)]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "head", text: "ヒット率", x: 0, width: 0.22, y: 0, style: .label),
                .init(id: "countHead", text: "データベースに届く読み取り（毎秒）", x: 0.25, width: 0.75, y: 0, style: .label),
            ] + results.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 30 + CGFloat(index) * 36
                return [
                    .init(id: "name\(index)", text: results[index].0, x: 0, width: 0.22, y: y),
                    .init(id: "bar\(index)", text: "", x: 0.25, width: max(widest * Double(results[index].1) / 1_000, 0.026), y: y),
                    .init(id: "count\(index)", text: "", x: 0.77, width: 0.23, y: y, style: .label),
                ]
            },
            steps: [
                .init(caption: "1秒に1,000回の読み取りがあるとします。ヒット率が99%なら、データベースに届くのは10回だけです。", events: events(0, .response), secondsPerEvent: 0.4),
                .init(caption: "ヒット率が90%に下がると、100回になります。9ポイントの低下で、負荷は10倍です。", events: events(1, .note), secondsPerEvent: 0.4),
                .init(caption: "キャッシュが止まると、1,000回すべてが届きます。ふだんの100倍の負荷に、データベースは耐えられないことがあります。", events: events(2, .failure), secondsPerEvent: 0.4),
            ]
        )
    }()

    private static let outage = SequenceDiagram(
        participants: ["アプリ", "キャッシュ", "データベース"],
        steps: [
            .init(caption: "キャッシュが応答しなくなりました。待つ時間に上限がないと、アプリは待ち続け、処理中のリクエストがたまって全体が止まります。", events: [
                .note(at: 1, "応答しない", tone: .failure),
                .message(from: 0, to: 1, "商品1", tone: .request, isLost: true),
                .note(at: 0, "待ち続ける", tone: .failure),
            ]),
            .init(caption: "待つ時間を、0.1秒までにします。応答がなければあきらめて、データベースから読みます。", events: [
                .note(at: 1, "応答しない", tone: .failure),
                .message(from: 0, to: 1, "商品1", tone: .request, isLost: true),
                .marker("0.1秒"),
                .message(from: 0, to: 2, "商品1を読む", tone: .request),
                .message(from: 2, to: 0, "1200円", tone: .response),
            ], startsNewPage: true),
            .init(caption: "ただし、すべてを流すとデータベースも止まります。同時に読む数に上限を付け、超えた分は503（一時的に利用不可）を返して断ります。", events: [
                .note(at: 0, "同時に20件まで"),
                .note(at: 0, "超えた分は 503", tone: .failure),
            ]),
        ]
    )
}
