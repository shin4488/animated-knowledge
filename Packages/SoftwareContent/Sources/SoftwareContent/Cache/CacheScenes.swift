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

    private static let benefit: BlockDiagram = {
        // 帯の長さは、かかる時間を表す。0.2ミリ秒の帯だけは、見えるように実際より長くする
        let left = 0.17, width = 0.5
        func title(_ condition: String) -> BlockDiagram.Event { .text("title", "\(condition)\n売れ筋の上位10件を出す画面を、3回開く") }
        func query(_ row: String) -> BlockDiagram.Event {
            .together([.text("bar\(row)", "データベースが100万行を集計", .request), .text("time\(row)", "37ミリ秒", .request)])
        }
        func hit(_ row: String) -> [BlockDiagram.Event] {
            [.text("bar\(row)", " ", .response), .text("text\(row)", "保存した結果を返す", .response), .text("time\(row)", "0.2ミリ秒", .response)]
        }
        func row(_ id: String, y: CGFloat, isHit: Bool = false) -> [BlockDiagram.Block] {
            [
                .init(id: "name\(id)", text: "", x: 0, width: 0.16, y: y, style: .label),
                .init(id: "bar\(id)", text: "", x: left, width: isHit ? 0.02 : width, y: y),
                .init(id: "text\(id)", text: "", x: left + 0.04, width: width - 0.08, y: y, style: .label),
                .init(id: "time\(id)", text: "", x: 0.7, width: 0.3, y: y, style: .label),
            ]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label, lines: 2),
                .init(id: "resultA", text: "", x: 0, width: 1, y: 150, style: .note),
                .init(id: "cache", text: "", x: left, width: width, y: 112),
                .init(id: "cacheName", text: "", x: 0.69, width: 0.31, y: 105, style: .label, lines: 2),
                .init(id: "resultB", text: "", x: 0, width: 1, y: 244, style: .note),
            ] + row("A1", y: 50) + row("A2", y: 82) + row("A3", y: 114)
                + row("B1", y: 50) + row("B2", y: 174, isHit: true) + row("B3", y: 206, isHit: true),
            steps: [
                .init(caption: "開かれるたびに、データベースが計算します。", events: [
                    title("キャッシュを使わない場合"),
                    .text("nameA1", "1回目"), .text("nameA2", "2回目"), .text("nameA3", "3回目"),
                    query("A1"), query("A2"), query("A3"),
                    .text("resultA", "毎回待たされ、データベースの負荷も増える", .failure),
                ], startsNewPage: true),
                .init(caption: "1回目の結果を、取っておきます。", events: [
                    title("キャッシュを使う場合"),
                    .text("nameB1", "1回目"),
                    query("B1"),
                    .together([
                        .link(from: "barB1", to: "cache", .note, label: "結果を保存"),
                        .text("cache", "上位10件", .note), .text("cacheName", "キャッシュ\n結果の置き場所", .note),
                    ]),
                ], startsNewPage: true),
                .init(caption: "2回目からは、計算せずに返せます。", events: [
                    .together([.link(from: "cache", to: "textB2", .response, label: "読むだけ"), .text("nameB2", "2回目")] + hit("B2")),
                    .together([.text("nameB3", "3回目")] + hit("B3")),
                    .text("resultB", "集計は、1回目だけで済む", .response),
                ]),
            ]
        )
    }()

    private static let aside = SequenceDiagram(
        participants: ["アプリ", "キャッシュ\n結果の一時保存", "データベース\n元のデータ"],
        steps: [
            .init(caption: "先に、キャッシュを調べます。", events: [
                .message(from: 0, to: 1, "商品1の価格は？", tone: .request),
                .message(from: 1, to: 0, "まだない", detail: "これをミスと呼ぶ", tone: .waiting),
            ]),
            .init(caption: "なければ元のデータを読み、保存しておきます。", events: [
                .message(from: 0, to: 2, "商品1の価格は？", tone: .request),
                .message(from: 2, to: 0, "1200円", tone: .response),
                .message(from: 0, to: 1, "1200円を保存", detail: "300秒で消える", tone: .note),
            ]),
            .init(caption: "次からは、キャッシュだけで答えられます。", events: [
                .marker("300秒以内に、もう一度読む"),
                .message(from: 0, to: 1, "商品1の価格は？", tone: .request),
                .message(from: 1, to: 0, "1200円", detail: "ヒットと呼ぶ", tone: .response),
                .note(at: 2, "問い合わせが来ない", tone: .response),
            ]),
        ]
    )

    private static let location = BlockDiagram(
        blocks: [
            .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
            .init(id: "change", text: "", x: 0, width: 0.47, y: 30),
            .init(id: "missed", text: "", x: 0.53, width: 0.47, y: 30, style: .note),
            .init(id: "memory1", text: "", x: 0, width: 0.47, y: 88, lines: 2),
            .init(id: "memory2", text: "", x: 0.53, width: 0.47, y: 88, lines: 2),
            .init(id: "screen1", text: "", x: 0, width: 0.47, y: 162, lines: 2),
            .init(id: "screen2", text: "", x: 0.53, width: 0.47, y: 162, lines: 2),
            .init(id: "shared", text: "", x: 0.12, width: 0.76, y: 170, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 220, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "変更を受けたサーバーだけが、新しくなります。", events: [
                .text("title", "価格のキャッシュを、アプリのメモリに置く場合"),
                .text("memory1", "サーバー1のメモリ\n1200円"), .text("memory2", "サーバー2のメモリ\n1200円"),
                .text("change", "1000円に値下げ", .request),
                .together([.link(from: "change", to: "memory1", .request), .text("memory1", "サーバー1のメモリ\n1000円", .response)]),
                .together([.text("missed", "値下げが伝わらない", .failure), .mark(["memory2"], .failure)]),
            ], startsNewPage: true),
            .init(caption: "どちらのサーバーが返すかで、表示が変わります。", events: [
                .together([.link(from: "memory1", to: "screen1", .response), .text("screen1", "利用者Aの画面\n1000円", .response)]),
                .together([.link(from: "memory2", to: "screen2", .failure), .text("screen2", "利用者Bの画面\n1200円", .failure)]),
                .text("result", "同じ商品なのに、価格が違う", .failure),
            ]),
            .init(caption: "全部のサーバーが、同じ1つの値を使います。", events: [
                .text("title", "価格のキャッシュを、共有の場所に置く場合"),
                .text("memory1", "サーバー1"), .text("memory2", "サーバー2"),
                .text("shared", "共有のキャッシュ（Redisなど）\n1200円"),
                .text("change", "1000円に値下げ", .request),
                .link(from: "change", to: "memory1", .request),
                .together([
                    .link(from: "memory1", to: "shared", .request, label: "消して入れ直す"),
                    .text("shared", "共有のキャッシュ（Redisなど）\n1000円", .response),
                ]),
                .together([.link(from: "shared", to: "memory2", .response, label: "読む"), .text("memory2", "サーバー2\n1000円", .response)]),
                .text("result", "どのサーバーでも、同じ価格になる\n（その代わり、読むたびに通信が必要）", .response),
            ], startsNewPage: true),
        ]
    )

    private static let expiry: TimelineDiagram = {
        let before = DiagramTone.request.color, old = DiagramTone.failure.color, fresh = DiagramTone.response.color
        let original = TimelineDiagram.Lane(name: "元の価格", segments: [
            .init(start: 0, end: 25, label: "1200円", color: before),
            .init(start: 25, end: 90, label: "25秒後に1000円", color: fresh),
        ])
        func reloads(every seconds: Double) -> [TimelineDiagram.Segment] {
            stride(from: seconds, to: 90, by: seconds).map { .init(start: $0, end: $0 + 1.5, color: DiagramTone.note.color) }
        }
        return TimelineDiagram(
            groups: [
                .init(title: "期限60秒：60秒で消える", lanes: [
                    original,
                    .init(name: "返す価格", segments: [
                        .init(start: 0, end: 25, label: "1200円", color: before),
                        .init(start: 25, end: 60, label: "古い1200円のまま", color: old),
                        .init(start: 60, end: 90, label: "1000円", color: fresh),
                    ]),
                    .init(name: "読み直し", segments: [
                        .init(start: 0, end: 60, label: "期限まで、元の価格を見ない", color: DiagramTone.waiting.color, style: .text),
                    ] + reloads(every: 60) + [
                        .init(start: 62, end: 90, label: "60秒に1回", color: DiagramTone.note.color, style: .text),
                    ]),
                ], result: "古い価格は35秒（最長60秒）"),
                .init(title: "期限10秒", lanes: [
                    original,
                    .init(name: "返す価格", segments: [
                        .init(start: 0, end: 25, label: "1200円", color: before),
                        .init(start: 25, end: 30, color: old),
                        .init(start: 30, end: 90, label: "1000円", color: fresh),
                    ]),
                    .init(name: "読み直し", segments: reloads(every: 10)),
                ], result: "古い価格は5秒、読み直しは10秒に1回"),
            ],
            steps: [
                .init(caption: "はじめは、元の価格と同じ価格を返します。", group: 0, until: 25),
                .init(caption: "期限が切れるまで、変わったことに気付きません。", group: 0, until: 60),
                .init(caption: "期限が切れると、元の価格を読み直します。", group: 0, until: 90),
                .init(caption: "期限が短いと、早く直りますが負荷が増えます。", group: 1, until: 90),
            ],
            end: 90,
            axisLabel: "キャッシュに保存してからの時間（右端は90秒）"
        )
    }()

    private static let rewrite = SequenceDiagram(
        participants: ["更新A\n1000円にする", "データベース\n元の価格", "キャッシュ\n価格の一時保存", "更新B\n900円にする"],
        steps: [
            .init(caption: "後から変えた900円が、正しい価格です。", events: [
                .marker("キャッシュを書き換える場合"),
                .message(from: 0, to: 1, "1000円", detail: "先に変更", tone: .request),
                .message(from: 3, to: 1, "900円", detail: "後から変更", tone: .request),
                .note(at: 1, "900円が正しい", tone: .response),
            ]),
            .init(caption: "順序が入れ替わると、誤った価格が残ります。", events: [
                .message(from: 3, to: 2, "900円", detail: "書き換え", tone: .request),
                .note(at: 0, "処理が遅れる", tone: .waiting),
                .message(from: 0, to: 2, "1000円", detail: "遅れて書き換え", tone: .failure),
                .note(at: 2, "誤った1000円が残る", tone: .failure),
            ]),
            .init(caption: "消す方法なら、順序が変わっても困りません。", events: [
                .marker("キャッシュを消す場合"),
                .message(from: 0, to: 1, "1000円", detail: "先に変更", tone: .request),
                .message(from: 3, to: 1, "900円", detail: "後から変更", tone: .request),
                .message(from: 3, to: 2, "消す", tone: .request),
                .message(from: 0, to: 2, "消す", detail: "遅れて届く", tone: .request),
                .note(at: 2, "どちらが先でも、空になる", tone: .response),
                .note(at: 2, "次に読む処理が\n正しい900円を保存する", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let staleSet = SequenceDiagram(
        participants: ["読む処理\n価格を表示", "キャッシュ\nはじめは空", "データベース\n元の価格", "更新\n1000円にする"],
        steps: [
            .init(caption: "読んだ価格を、まだ保存していません。", events: [
                .marker("消す方法で、読み取りと更新が重なった場合"),
                .message(from: 0, to: 2, "価格は？", tone: .request),
                .message(from: 2, to: 0, "1200円", tone: .response),
                .note(at: 0, "保存はこれから", tone: .waiting),
            ]),
            .init(caption: "保存する前の短い間に、更新が重なりました。", events: [
                .marker("保存する前に、値下げが入る"),
                .message(from: 3, to: 2, "値下げ", detail: "1000円に変更", tone: .request),
                .message(from: 3, to: 1, "消す", detail: "空なので、何も変わらない", tone: .request),
            ]),
            .init(caption: "消した後に保存したので、古い値が残ります。", events: [
                .message(from: 0, to: 1, "1200円", detail: "保存", tone: .failure),
                .note(at: 1, "値下げ前の1200円が\n期限まで残る\n→ 消す方法でも、期限を付ける", tone: .failure),
            ]),
        ]
    )

    private static let stampede: BlockDiagram = {
        let readers = (0 ..< 4).map { "r\($0)" }, waiting = Array(readers.dropFirst())
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "cache", text: "", x: 0.15, width: 0.7, y: 28, lines: 2),
                .init(id: "db", text: "データベース", x: 0.15, width: 0.7, y: 188, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 236, style: .note, lines: 2),
            ] + readers.indices.map { .init(id: readers[$0], text: "処理\($0 + 1)", x: Double($0) * 0.26, width: 0.22, y: 110, lines: 2) },
            steps: [
                .init(caption: "期限が切れた直後に、読み取りが重なります。", events: [
                    .text("title", "よく読まれる結果の期限が切れ、何もしない場合"),
                    .text("cache", "キャッシュ\n売れ筋の上位10件"),
                    .text("cache", "キャッシュ\n期限が切れて、空", .failure),
                    .together(readers.map { .link(from: $0, to: "cache", .waiting) }),
                    .together(readers.indices.map { .text(readers[$0], "処理\($0 + 1)\n結果がない", .waiting) }),
                ], startsNewPage: true),
                .init(caption: "全員が、同じ計算を始めます。", events: [
                    .together(readers.map { .link(from: $0, to: "db", .failure) } + [.text("db", "データベース\n同じ集計を、同時に4回", .failure)]),
                    .text("result", "重なるほど遅くなり、その間に次の読み取りも来る\n50回重ねると、37ミリ秒が約1秒に延びた", .failure),
                ]),
                .init(caption: "ロックを取れた1つだけが、計算します。", events: [
                    .text("title", "作り直す処理を1つに限る場合"),
                    .text("cache", "キャッシュ\n期限が切れて、空"),
                    .text("result", "ロック（作り直す権利）は、1つだけが取れる", .note),
                    .text("r0", "処理1\nロックあり", .request),
                    .together(waiting.indices.map { .text(waiting[$0], "処理\($0 + 2)\n待つ", .waiting) }),
                    .together([.link(from: "r0", to: "db", .request), .text("db", "データベース\n集計は1回だけ", .response)]),
                ], startsNewPage: true),
                .init(caption: "待っていた処理は、保存された結果を使います。", events: [
                    .together([.link(from: "r0", to: "cache", .request, label: "結果を保存"), .text("cache", "キャッシュ\n売れ筋の上位10件", .response)]),
                    .together(waiting.map { .link(from: "cache", to: $0, .response) }
                        + waiting.indices.map { .text(waiting[$0], "処理\($0 + 2)\n受け取る", .response) }),
                    .text("result", "集計は1回だけで、全員に返せる\n50回重ねても、0.2秒以内に返せた", .response),
                ]),
            ]
        )
    }()

    /// 1,000件のキーに期限を付けて Redis に保存し、残り時間を1秒ごとに数えた結果
    private static let jitter = ExpiryChart(
        heading: "1,000件のデータを、同時にキャッシュに保存した\n棒の高さは、その1秒に期限が切れる数",
        series: [
            .init(title: "期限をすべて300秒にする", start: 300, counts: [1_000], tone: .failure),
            .init(title: "270〜330秒から、ランダムに選ぶ", start: 270, counts: [
                14, 21, 13, 20, 23, 25, 16, 15, 18, 24, 13, 13, 18, 17, 18, 16, 22, 16, 15, 15, 12,
                16, 16, 13, 11, 21, 11, 13, 17, 19, 21, 17, 27, 19, 15, 21, 13, 13, 12, 17, 17,
                16, 17, 15, 19, 13, 15, 15, 13, 15, 10, 20, 19, 15, 10, 11, 18, 15, 16, 13, 22,
            ], tone: .response),
        ],
        steps: [
            .init(caption: "同時に保存すると、同時に期限が切れます。", note: "300秒後の1秒間に\n1,000件が全部切れる\n→ データベースへ\n    読み直しが集中する"),
            .init(caption: "期限をずらすと、読み直しも分かれます。", note: "1秒に切れるのは、最大27件\n→ 読み直しが散らばる"),
        ],
        range: 260 ... 340
    )

    private static let negative = SequenceDiagram(
        participants: ["アプリ", "キャッシュ\n結果の一時保存", "データベース\n元のデータ"],
        steps: [
            .init(caption: "元のデータがないと、保存するものがありません。", events: [
                .marker("何もしない場合"),
                .message(from: 0, to: 1, "商品99999は？", tone: .request),
                .message(from: 1, to: 0, "保存がない", tone: .waiting),
                .message(from: 0, to: 2, "商品99999は？", tone: .request),
                .message(from: 2, to: 0, "存在しない（0件）", tone: .failure),
                .note(at: 1, "何も保存されない", tone: .failure),
            ]),
            .init(caption: "そのため、次も同じことを繰り返します。", events: [
                .marker("2回目も、その後も"),
                .message(from: 0, to: 1, "商品99999は？", tone: .request),
                .message(from: 1, to: 0, "保存がない", tone: .waiting),
                .message(from: 0, to: 2, "商品99999は？", tone: .request),
                .note(at: 2, "毎回ここまで届く", tone: .failure),
            ]),
            .init(caption: "「存在しない」という結果も、短い間だけ保存します。", events: [
                .marker("「存在しない」も保存する場合"),
                .message(from: 0, to: 1, "商品99999は？", tone: .request),
                .message(from: 1, to: 0, "保存がない", tone: .waiting),
                .message(from: 0, to: 2, "商品99999は？", tone: .request),
                .message(from: 2, to: 0, "存在しない（0件）", tone: .failure),
                .message(from: 0, to: 1, "「ない」を保存", detail: "30秒で消える", tone: .note),
                .marker("次に読むとき"),
                .message(from: 0, to: 1, "商品99999は？", tone: .request),
                .message(from: 1, to: 0, "存在しない", tone: .response),
                .note(at: 2, "問い合わせが来ない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let eviction: RegionDiagram = {
        let rows = [("session:8 ログイン", "なし", "60分前"), ("session:9 ログイン", "なし", "1分前"), ("product:1 商品", "あり", "20分前"), ("product:2 商品", "あり", "5分前")]
        func cells(_ row: Int) -> [String] { ["key\(row)", "ttl\(row)", "used\(row)"] }
        let save: BlockDiagram.Event = .link(from: "new", to: "gate", .response, label: "保存できる")
        return RegionDiagram(
            regions: [.init(title: "Redisのメモリ（上限まで使っている）", x: 0, width: 1, y: 46, height: 180)],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "policy", text: "", x: 0, width: 1, y: 0, style: .label, lines: 2),
                    .init(id: "keyHead", text: "キー", x: 0.02, width: 0.5, y: 66, style: .label),
                    .init(id: "ttlHead", text: "期限", x: 0.54, width: 0.17, y: 66, style: .label),
                    .init(id: "usedHead", text: "最後の利用", x: 0.73, width: 0.25, y: 66, style: .label),
                ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                    let y = 92 + CGFloat(index) * 32
                    return [
                        .init(id: "key\(index)", text: rows[index].0, x: 0.02, width: 0.5, y: y),
                        .init(id: "ttl\(index)", text: rows[index].1, x: 0.54, width: 0.17, y: y),
                        .init(id: "used\(index)", text: rows[index].2, x: 0.73, width: 0.25, y: y),
                    ]
                } + [
                    .init(id: "gate", text: "", x: 0.02, width: 0.5, y: 200),
                    .init(id: "new", text: "product:3 商品", x: 0.02, width: 0.5, y: 266),
                    .init(id: "newName", text: "新しく保存したいキー", x: 0.54, width: 0.46, y: 266, style: .label),
                    .init(id: "result", text: "", x: 0, width: 1, y: 300, style: .note, lines: 2),
                ],
                steps: [
                    .init(caption: "初期設定では、上限に達すると保存できません。", events: [
                        .text("policy", "noeviction（初期設定）\n何も消さない"),
                        .mark(["policy"], .request),
                        .link(from: "new", to: "gate", .failure, isBlocked: true),
                        .together([.mark(["new"], .failure), .text("newName", "メモリに入らない", .failure)]),
                        .text("result", "新しいキーの保存が、エラーになる", .failure),
                    ], startsNewPage: true),
                    .init(caption: "期限のないキーも、消える対象になります。", events: [
                        .text("policy", "allkeys-lru\n全部のキーから、最も長く使っていないものを消す"),
                        .mark(["policy"], .request),
                        .together([.mark((0 ..< 4).map { "used\($0)" }, .note), .text("result", "最後に使った時刻を比べる", .note)]),
                        .together([.mark(cells(0), .failure), .text("key0", "session:8 消える")]),
                        .together([save, .mark(["new"], .response)]),
                        .text("result", "セッション（ログインの記録）が消え\n利用者のログインが切れる", .failure),
                    ], startsNewPage: true),
                    .init(caption: "期限のないキーは、消えずに残ります。", events: [
                        .text("policy", "volatile-lru\n期限のあるキーから、最も長く使っていないものを消す"),
                        .mark(["policy"], .request),
                        .together([.mark(["ttl2", "ttl3"], .note), .text("result", "期限のあるキーだけを選ぶ", .note)]),
                        .together([.mark(["used2", "used3"], .note), .text("result", "その中で、最後に使った時刻を比べる", .note)]),
                        .together([.mark(cells(2), .failure), .text("key2", "product:1 消える")]),
                        .together([save, .mark(["new"], .response)]),
                        .together([.mark(["key0", "key1"], .response), .text("result", "セッション（ログインの記録）は残る", .response)]),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let hitRate: BlockDiagram = {
        let left = 0.2, width = 0.52
        let rows = [("ヒット率\n99%", 10), ("ヒット率\n90%", 100), ("キャッシュ\nが停止", 1_000)]
        func y(_ index: Int) -> CGFloat { 68 + CGFloat(index) * 46 }
        func show(_ index: Int, _ note: String, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            let saved: [BlockDiagram.Event] = index < 2 ? [.text("saved\(index)", "キャッシュが返す", .response)] : []
            let database = index < 2 ? " " : "全部データベースへ"
            return saved + [.together([.text("database\(index)", database, .failure), .text("count\(index)", "\(rows[index].1.formatted())回\(note)", tone)])]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "head", text: "1秒に1,000回の読み取りがある場合\nヒット率は、キャッシュから返せた割合", x: 0, width: 1, y: 0, style: .label, lines: 2),
                .init(id: "countHead", text: "データベースに届く", x: 0.55, width: 0.45, y: 42, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 212, style: .note, lines: 2),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let database = width * Double(rows[index].1) / 1_000
                return [
                    .init(id: "name\(index)", text: rows[index].0, x: 0, width: 0.19, y: y(index), style: .label, lines: 2),
                    .init(id: "saved\(index)", text: "", x: left, width: width - database, y: y(index), lines: 2),
                    .init(id: "database\(index)", text: "", x: left + width - database, width: database, y: y(index), lines: 2),
                    .init(id: "count\(index)", text: "", x: 0.74, width: 0.26, y: y(index), style: .label, lines: 2),
                ]
            },
            steps: [
                .init(caption: "ほとんどを、キャッシュが引き受けています。", events: show(0, "", .response)),
                .init(caption: "ヒット率が少し下がるだけで、大きく増えます。", events: show(1, "\n(10倍)", .note)),
                .init(caption: "キャッシュが止まると、全部が届きます。", events: show(2, "\n(100倍)", .failure) + [
                    .text("result", "ふだん10回のデータベースに、1,000回が届く\n→ 耐えられないことがある", .failure),
                ]),
            ]
        )
    }()

    private static let outage = SequenceDiagram(
        participants: ["アプリ", "キャッシュ\n先に調べる", "データベース\n元のデータ"],
        steps: [
            .init(caption: "待つ時間に上限がないと、アプリも止まります。", events: [
                .marker("待つ時間を決めていない場合"),
                .note(at: 1, "応答しない", tone: .failure),
                .message(from: 0, to: 1, "商品1の価格は？", tone: .request),
                .note(at: 0, "返事を待ち続ける", tone: .waiting),
                .note(at: 0, "処理中のリクエストがたまり\nアプリ全体が止まる", tone: .failure),
            ]),
            .init(caption: "早めにあきらめて、元のデータを読みます。", events: [
                .marker("待つのを0.1秒までにした場合"),
                .note(at: 1, "応答しない", tone: .failure),
                .message(from: 0, to: 1, "商品1の価格は？", tone: .request),
                .note(at: 0, "0.1秒であきらめる", tone: .note),
                .message(from: 0, to: 2, "商品1の価格は？", tone: .request),
                .message(from: 2, to: 0, "1200円", tone: .response),
            ], startsNewPage: true),
            .init(caption: "ただし、全部を流してはいけません。", events: [
                .marker("全部の読み取りを流すと"),
                .message(from: 0, to: 2, "大量の問い合わせ", tone: .failure),
                .note(at: 2, "負荷に耐えられず\n止まることがある", tone: .failure),
            ]),
            .init(caption: "同時に読む数を決め、超えた分は断ります。", events: [
                .marker("同時に読む数を20件までにした場合"),
                .note(at: 1, "応答しない", tone: .failure),
                .message(from: 0, to: 2, "20件までは読む", tone: .request),
                .message(from: 2, to: 0, "結果", tone: .response),
                .note(at: 0, "超えた分は、すぐに断る\n503（一時的に利用不可）", tone: .note),
                .note(at: 2, "止まらずに動き続ける", tone: .response),
            ], startsNewPage: true),
        ]
    )
}
