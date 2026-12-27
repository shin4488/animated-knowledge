import KnowledgeUI
import SwiftUI

/// UUID の記事に差し込むアニメーション。値は実際に作ったもの、大きさとページの数は PostgreSQL 16 で測ったもの
enum UUIDScenes {
    static let all: [KnowledgeScene] = [
        merge.scene(id: "uuid-merge"),
        client.scene(id: "uuid-client"),
        structure.scene(id: "uuid-structure"),
        collision.scene(id: "uuid-collision"),
        time.scene(id: "uuid-v7"),
        insert.scene(id: "uuid-insert"),
        storage.scene(id: "uuid-storage"),
        publicID.scene(id: "uuid-public"),
        choose.scene(id: "uuid-choose"),
    ]

    /// UUID の文字列を、意味の違うところで分けて1行に並べる。文字列の「-」のところは間を空ける
    private static func digits(_ prefix: String, _ groups: [[String]], y: CGFloat, isShown: Bool = true) -> [BlockDiagram.Block] {
        func width(_ text: String) -> Double { 0.026 + 0.0218 * Double(text.count) }
        let gap = 0.024
        var x = (1 - groups.joined().map(width).reduce(0, +) - gap * Double(groups.count - 1)) / 2
        var blocks: [BlockDiagram.Block] = []
        for group in groups {
            for text in group {
                blocks.append(.init(id: "\(prefix)\(blocks.count)", text: isShown ? text : "", x: x, width: width(text), y: y))
                x += width(text)
            }
            x += gap
        }
        return blocks
    }

    private static let merge: BlockDiagram = {
        let rows: [(y: CGFloat, number: String, uuid: String)] = [
            (46, "id=1 本", "1c3a…1add 本"), (76, "id=2 ペン", "926d…d84b ペン"), (134, "id=1 傘", "e34c…1ed1 傘"), (164, "id=2 靴", "567f…d58e 靴"),
        ]
        func move(_ index: Int, _ text: String) -> BlockDiagram.Event {
            .together([.link(from: "shop\(index)", to: "head\(index)", .response), .text("head\(index)", text, .response)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "tokyo", text: "東京の店のDB", x: 0, width: 0.42, y: 20, style: .label),
                .init(id: "osaka", text: "大阪の店のDB", x: 0, width: 0.42, y: 108, style: .label),
                .init(id: "headName", text: "本社のDB", x: 0.58, width: 0.42, y: 20, style: .label),
                .init(id: "title", text: "注文のIDを、連番にする", x: 0, width: 1, y: 0, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 204, style: .note, lines: 2),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "shop\(index)", text: rows[index].number, x: 0, width: 0.42, y: rows[index].y),
                    .init(id: "head\(index)", text: "", x: 0.58, width: 0.42, y: rows[index].y),
                ]
            },
            steps: [
                .init(caption: "連番は、データベースごとに1から始まります。", events: [
                    .mark(["shop0", "shop1"], .request),
                    .mark(["shop2", "shop3"], .request),
                    .text("result", "連番＝1、2、3と順に付ける番号\nどちらの店にも、id=1の注文がある"),
                ]),
                .init(caption: "1つにまとめると、番号が重なります。", events: [
                    move(0, "id=1 本"), move(1, "id=2 ペン"),
                    .together([.link(from: "shop2", to: "head2", .failure, isBlocked: true), .text("head2", "id=1は使用済み", .failure)]),
                    .together([.link(from: "shop3", to: "head3", .failure, isBlocked: true), .text("head3", "id=2は使用済み", .failure)]),
                    .text("result", "番号を付け直す\n→ 元の番号を書いたデータも、すべて直す", .failure),
                ]),
                .init(caption: "UUIDは、店ごとに作っても重なりません。", events: [.text("title", "注文のIDを、UUIDにする")]
                    + rows.indices.map { .text("shop\($0)", rows[$0].uuid) } + [
                        .mark(["shop0", "shop1"], .request),
                        .mark(["shop2", "shop3"], .request),
                        .text("result", "UUID＝どこで作っても、ほかと重ならないID\nほかの店に聞かず、その場で作れる", .request),
                    ], startsNewPage: true),
                .init(caption: "付け直さずに、そのまままとめられます。", events: rows.indices.map { move($0, rows[$0].uuid) } + [
                    .text("result", "IDを付ける処理を、1か所にまとめなくてよい", .response),
                ]),
            ]
        )
    }()

    private static let client = SequenceDiagram(
        participants: ["アプリ\n注文を受け付ける", "データベース\n注文と明細を保存"],
        steps: [
            .init(caption: "連番は、注文を保存するまで決まりません。", events: [
                .marker("データベースが連番を付ける場合"),
                .message(from: 0, to: 1, "注文を追加", tone: .request),
                .note(at: 1, "id=1001 を付ける"),
                .message(from: 1, to: 0, "id=1001", tone: .response),
                .note(at: 0, "これで、明細に書く\n注文のIDが決まる"),
                .message(from: 0, to: 1, "明細を追加", detail: "注文のID：1001", tone: .request),
            ]),
            .init(caption: "UUIDなら、送る前に作れます。", events: [
                .marker("アプリがUUIDを作る場合"),
                .note(at: 0, "注文のIDを作る\n01a2…faed"),
                .message(from: 0, to: 1, "注文と明細", detail: "注文のID：01a2…faed", tone: .request),
                .note(at: 1, "1回で、両方を保存", tone: .response),
            ], startsNewPage: true),
            .init(caption: "応答が消えても、同じIDで送り直せます。", events: [
                .message(from: 1, to: 0, "保存した", tone: .response, isLost: true),
                .note(at: 0, "保存できたか分からない\n→ 同じIDで送り直す", tone: .waiting),
                .message(from: 0, to: 1, "注文と明細", detail: "注文のID：01a2…faed", tone: .request),
                .note(at: 1, "このIDは保存済み\n→ 2件目を追加しない", tone: .response),
            ]),
        ]
    )

    private static let structure: BlockDiagram = {
        let parts = [["1c3a898a"], ["7509"], ["4", "3fe"], ["b", "852"], ["841474861add"]]
        return BlockDiagram(
            blocks: digits("part", parts, y: 86, isShown: false) + [
                .init(id: "value", text: "1c3a898a-7509-43fe-b852-841474861add", x: 0, width: 1, y: 0),
                .init(id: "size", text: "", x: 0, width: 1, y: 36, style: .note, lines: 2),
                .init(id: "version", text: "", x: 0, width: 0.48, y: 120, style: .note, lines: 3),
                .init(id: "variant", text: "", x: 0.52, width: 0.48, y: 120, style: .note, lines: 3),
                .init(id: "random", text: "", x: 0, width: 1, y: 184, style: .note, lines: 3),
            ],
            steps: [
                .init(caption: "UUIDは、128ビットの値です。", events: [
                    .mark(["value"], .request),
                    .text("size", "16進数（0〜9とa〜f）が、32文字\n1文字で4ビット → 32×4＝128ビット", .request),
                ]),
                .init(caption: "決まった場所に、種類が書いてあります。", events: [
                    .together(parts.joined().enumerated().map { .text("part\($0)", $1) }),
                    .together([.mark(["part2"], .note), .text("version", "3つ目の先頭＝作り方\n4なら「乱数で作った」\nバージョン4（v4）")]),
                    .together([.mark(["part4"], .waiting), .text("variant", "4つ目の先頭＝規格の種類\n上位2ビットは「10」\n→ 8、9、a、bのどれか", .waiting)]),
                ]),
                .init(caption: "v4の残り122ビットは、すべて乱数です。", events: [
                    .together([
                        .mark(["part0", "part1", "part3", "part5", "part6"], .response),
                        .text("random", "作り方に4ビット、規格の種類に上位の2ビットを使う\n残りの128−4−2＝122ビットが乱数\n→ 約5.3×10の36乗通りの値がある", .response),
                    ]),
                ]),
            ]
        )
    }()

    private static let collision: BlockDiagram = {
        func pair(_ from: Int, _ to: Int) -> BlockDiagram.Event { .link(from: "value\(from)", to: "value\(to)", .request) }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "同じ値になるかもしれない、2つの値の組", x: 0, width: 1, y: 0, style: .label),
                .init(id: "value0", text: "", x: 0, width: 0.2, y: 34),
                .init(id: "value1", text: "", x: 0.36, width: 0.2, y: 34),
                .init(id: "value2", text: "", x: 0, width: 0.2, y: 114),
                .init(id: "value3", text: "", x: 0.36, width: 0.2, y: 114),
                .init(id: "count", text: "", x: 0.64, width: 0.36, y: 34, style: .note, lines: 2),
                .init(id: "growth", text: "", x: 0.64, width: 0.36, y: 86, style: .note, lines: 4),
                .init(id: "fullName", text: "", x: 0, width: 1, y: 34, style: .label),
                .init(id: "full", text: "", x: 0, width: 1, y: 58),
                .init(id: "fullNote", text: "", x: 0, width: 1, y: 90, style: .note, lines: 2),
                .init(id: "shortName", text: "", x: 0, width: 1, y: 144, style: .label),
                .init(id: "short", text: "", x: 0, width: 0.24, y: 168),
                .init(id: "shortNote", text: "", x: 0, width: 1, y: 200, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "個数が増えると、組の数は急に増えます。", events: [
                    .text("value0", "1個目", .request),
                    .text("value1", "2個目", .request),
                    .together([pair(1, 0), .text("count", "どれか1組でも\n同じなら重なる")]),
                    .text("value2", "3個目", .request),
                    .together([pair(2, 0), pair(2, 1), .text("growth", "2個 → 1組\n3個 → 3組")]),
                    .text("value3", "4個目", .request),
                    .together([pair(3, 0), pair(3, 1), pair(3, 2), .text("growth", "2個 → 1組\n3個 → 3組\n4個 → 6組\n1万個 → 約5千万組")]),
                ]),
                .init(caption: "それでも、v4が重なることは、まずありません。", events: [
                    .text("title", "どれか1組が重なる確率が、50%になる個数"),
                    .together([.text("fullName", "v4の全体：約5.3×10の36乗通り"), .text("full", "1c3a898a-7509-43fe-b852-841474861add", .response)]),
                    .text("fullNote", "約270京個\n1秒に10億個ずつ作って、約86年かかる", .response),
                ], startsNewPage: true),
                .init(caption: "短く切って使うと、すぐに重なります。", events: [
                    .together([.text("shortName", "先頭の8文字だけ：約43億通り"), .text("short", "1c3a898a", .failure)]),
                    .text("shortNote", "約7万7千個\n1日に1,000件なら、2か月半で届く", .failure),
                ]),
            ]
        )
    }()

    private static let time: BlockDiagram = {
        let first = [["01a2a346"], ["9e61"], ["7", "a64"], ["b", "def"], ["87772ece600f"]]
        let second = [["01a2a346"], ["9e62"], ["7", "db9"], ["b", "759"], ["55d190427512"]]
        return BlockDiagram(
            blocks: digits("first", first, y: 0) + digits("second", second, y: 136, isShown: false) + [
                .init(id: "time", text: "", x: 0, width: 0.52, y: 34, style: .note, lines: 3),
                .init(id: "version", text: "", x: 0.56, width: 0.44, y: 34, style: .note),
                .init(id: "random", text: "", x: 0.56, width: 0.44, y: 66, style: .note, lines: 2),
                .init(id: "later", text: "", x: 0, width: 1, y: 110, style: .label),
                .init(id: "order", text: "", x: 0, width: 1, y: 172, style: .note, lines: 2),
                .init(id: "same", text: "", x: 0, width: 1, y: 222, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "v7は、作った時刻から始まります。", events: [
                    .together([.mark(["first0", "first1"], .request), .text("time", "先頭の48ビット＝時刻\n12月23日 23:20:44.001\n（日本時間）", .request)]),
                    .together([.mark(["first2"], .note), .text("version", "7＝バージョン7")]),
                    .together([.mark(["first4"], .waiting), .mark(["first3", "first5", "first6"], .response), .text("random", "残りの74ビットは\n乱数など", .response)]),
                ]),
                .init(caption: "後に作った値ほど、大きくなります。", events: [
                    .together([.text("later", "1ミリ秒後に作った値")] + second.joined().enumerated().map { .text("second\($0)", $1) }),
                    .together([
                        .mark(["second0", "second1"], .request),
                        .text("order", "9e61 < 9e62\n→ 値の順に並べると、作った順になる", .request),
                    ]),
                ]),
                .init(caption: "細かい順序までは、保証されません。", events: [
                    .text("same", "同じミリ秒に作った値や、時計のずれた\nサーバーの値は、順序が入れ替わることがある", .waiting),
                ]),
            ]
        )
    }()

    private static let insert: BlockDiagram = {
        let ranges = ["0〜2", "3〜5", "6〜8", "9〜b", "c〜f"]
        let times = ["23:16", "23:17", "23:18", "23:19", "23:20"]
        func leaf(_ index: Int) -> String { "leaf\(index)" }
        func write(from row: String, to index: Int, count: Int, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.link(from: row, to: leaf(index), tone), .mark([leaf(index)], tone), .text("count", "書き換えたリーフ：\(count)")])
        }
        // 矢印がほかの行の四角を横切らない順に並べる
        let rows = [(value: "567f…", leaf: 1), (value: "1c3a…", leaf: 0), (value: "926d…", leaf: 3), (value: "e34c…", leaf: 4)]
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "主キーがv4の行を、4つ追加する", x: 0, width: 1, y: 0, style: .label),
                .init(id: "rows", text: "", x: 0, width: 1, y: 24),
                .init(id: "name", text: "インデックスのリーフ（値の先頭の文字の順）", x: 0, width: 1, y: 124, style: .label),
                .init(id: "count", text: "", x: 0, width: 1, y: 148, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 176, style: .note, lines: 2),
                .init(id: "v4", text: "", x: 0, width: 0.1, y: 34, style: .label),
                .init(id: "v4Bar", text: "", x: 0.12, width: 0.62, y: 34),
                .init(id: "v4Pages", text: "", x: 0.76, width: 0.2, y: 34, style: .label),
                .init(id: "v7", text: "", x: 0, width: 0.1, y: 70, style: .label),
                .init(id: "v7Bar", text: "", x: 0.12, width: 0.62 * 388 / 10239, y: 70),
                .init(id: "v7Pages", text: "", x: 0.16, width: 0.14, y: 70, style: .label),
                .init(id: "measured", text: "", x: 0, width: 1, y: 112, style: .note, lines: 2),
            ] + rows.indices.map {
                .init(id: "row\($0)", text: "", x: Double($0) * 0.255, width: 0.235, y: 24)
            } + ranges.indices.map {
                .init(id: leaf($0), text: ranges[$0], x: Double($0) * 0.204, width: 0.184, y: 96)
            },
            steps: [
                .init(caption: "インデックスは、値の順に並んでいます。", events: [
                    .text("result", "ページ＝読み書きの単位。1行の追加でも丸ごと書く\nリーフ＝値を順に入れておくページ"),
                ]),
                .init(caption: "v4は、入る場所がばらばらです。", events: [
                    .together(rows.indices.map { .text("row\($0)", rows[$0].value) }),
                ] + rows.indices.map { write(from: "row\($0)", to: rows[$0].leaf, count: $0 + 1, .failure) } + [
                    .text("result", "追加するたびに、別のリーフを読み書きする\nインデックスがメモリに入りきらないと、さらに遅い", .failure),
                ]),
                .init(caption: "v7は、右端に続けて入ります。", events: [
                    .text("title", "主キーがv7の行を、4つ追加する"), .text("name", "インデックスのリーフ（値の先頭＝作った時刻の順）"),
                ] + times.indices.map { .text(leaf($0), times[$0]) } + [
                    .text("rows", "23:20:44 23:20:45 23:20:46 23:20:47"),
                    write(from: "rows", to: 4, count: 1, .response),
                    .text("result", "同じリーフに続けて入れる\nいっぱいになったら、右に新しいリーフを足す", .response),
                ], startsNewPage: true),
                .init(caption: "行が増えると、大きな差になります。", events: [
                    .text("title", "200万行に10万行を足したとき、書き換えたページの数"), .text("name", ""),
                ] + ranges.indices.map { .text(leaf($0), "") } + [
                    .together([.text("v4", "v4"), .text("v4Bar", " ", .failure), .text("v4Pages", "10,239")]),
                    .together([.text("v7", "v7"), .text("v7Bar", " ", .response), .text("v7Pages", "388")]),
                    .text("measured", "v4は、インデックスのほぼすべてのページを書き換えた\n（PostgreSQL 16で測った値。1ページは8KB）"),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let storage: BlockDiagram = {
        let sizes: [(name: String, megabytes: Int, tone: DiagramTone)] = [
            ("文字列のv4", 153, .failure), ("uuid型のv4", 80, .response), ("uuid型のv7", 63, .response), ("bigintの連番", 45, .waiting),
        ]
        return BlockDiagram(
            blocks: [
                .init(id: "textName", text: "文字列の型：36文字と、長さの情報で37バイト", x: 0, width: 1, y: 0, style: .label),
                .init(id: "text", text: "1c3a898a-7509-43fe-b852-841474861add", x: 0, width: 1, y: 22),
                .init(id: "uuidName", text: "uuid型：元の128ビットのまま", x: 0, width: 1, y: 60, style: .label),
                .init(id: "uuid", text: "", x: 0.28, width: 0.44, y: 82),
                .init(id: "chart", text: "", x: 0, width: 1, y: 120, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 268, style: .note, lines: 2),
            ] + sizes.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 144 + CGFloat(index) * 30
                let width = 0.42 * Double(sizes[index].megabytes) / 153
                return [
                    .init(id: "name\(index)", text: "", x: 0, width: 0.32, y: y, style: .label),
                    .init(id: "bar\(index)", text: "", x: 0.33, width: width, y: y),
                    .init(id: "size\(index)", text: "", x: 0.33 + width, width: 0.2, y: y, style: .label),
                ]
            },
            steps: [
                .init(caption: "文字列にすると、2倍以上の大きさです。", events: [
                    .mark(["text"], .failure),
                    .text("uuid", "16バイト", .response),
                ]),
                .init(caption: "主キーのインデックスも、大きくなります。", events: [
                    .text("chart", "210万行の主キーのインデックス（PostgreSQL 16）"),
                ] + sizes.indices.map { index in
                    .together([.text("name\(index)", sizes[index].name), .text("bar\(index)", " ", sizes[index].tone), .text("size\(index)", "\(sizes[index].megabytes)MB")])
                } + [
                    .text("result", "v4は、いっぱいのリーフを2つに分けて空きが残る\nbigint＝8バイトの整数の型"),
                ]),
            ]
        )
    }()

    private static let publicID: BlockDiagram = {
        BlockDiagram(
            blocks: [
                .init(id: "title", text: "注文のページのURL", x: 0, width: 1, y: 0, style: .label),
                .init(id: "url", text: "/orders/1001", x: 0, width: 1, y: 22),
                .init(id: "person", text: "URLを見た人", x: 0, width: 0.27, y: 94),
                .init(id: "guess", text: "", x: 0.42, width: 0.58, y: 62, style: .note, lines: 2),
                .init(id: "read", text: "", x: 0.42, width: 0.58, y: 112, style: .note, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 168, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "連番は、ほかの番号と件数の目安が分かります。", events: [
                    .together([.link(from: "person", to: "guess", .failure), .text("guess", "1002や1003も\nあるはず", .failure)]),
                    .together([.link(from: "person", to: "read", .failure), .text("read", "先月見た番号は101\n→ 1か月で約900件", .failure)]),
                ]),
                .init(caption: "v4からは、何も読み取れません。", events: [
                    .text("url", "/orders/1c3a898a-7509-43fe-b852-…"),
                    .together([.link(from: "person", to: "guess", .response, isBlocked: true), .text("guess", "ほかの注文のIDは\n推測しにくい", .response)]),
                    .together([.link(from: "person", to: "read", .response, isBlocked: true), .text("read", "件数も時刻も\n分からない", .response)]),
                ], startsNewPage: true),
                .init(caption: "v7からは、作った時刻が分かります。", events: [
                    .text("url", "/orders/01a2a346-9e61-7a64-bdef-…"),
                    .together([.link(from: "person", to: "guess", .response, isBlocked: true), .text("guess", "ほかの注文のIDは\n推測しにくい", .response)]),
                    .together([.link(from: "person", to: "read", .note), .text("read", "先頭の12桁を時刻に直すと\n12月23日 23:20（日本時間）", .note)]),
                ], startsNewPage: true),
                .init(caption: "どのIDでも、持ち主の確認が必要です。", events: [
                    .text("result", "どのIDも、URLの共有やログから他人に知られる\n→ ログイン中の人の注文かを、毎回確かめる", .failure),
                ]),
            ]
        )
    }()

    private static let choose: BlockDiagram = {
        func answer(_ from: String, _ to: String, _ label: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.link(from: from, to: to, tone, label: label), .mark([to], tone)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "target", text: "商品の分類（1つのDBで作り、社内だけで使う）", x: 0, width: 1, y: 0),
                .init(id: "first", text: "1つでも当てはまる？\n複数の場所で作る\n保存する前に決める\n件数を隠してURLに出す", x: 0, width: 0.52, y: 62, lines: 4),
                .init(id: "second", text: "作った時刻を\n知られてもよい？", x: 0, width: 0.52, y: 180, lines: 2),
                .init(id: "number", text: "連番\nbigint", x: 0.72, width: 0.28, y: 76, lines: 2),
                .init(id: "v7", text: "UUIDv7", x: 0.72, width: 0.28, y: 187),
                .init(id: "v4", text: "UUIDv4", x: 0.12, width: 0.28, y: 268),
                .init(id: "reason", text: "", x: 0.5, width: 0.5, y: 261, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "どれにも当てはまらなければ、連番で足ります。", events: [
                    .together([.link(from: "target", to: "first", .request), .mark(["target", "first"], .request)]),
                    answer("first", "number", "いいえ", .response),
                    .text("reason", "8バイトで小さく\n番号も短い", .response),
                ]),
                .init(caption: "当てはまり、時刻も問題なければv7にします。", events: [
                    .text("target", "注文（店ごとのDBで作り、本社にまとめる）"),
                    .together([.link(from: "target", to: "first", .request), .mark(["target", "first"], .request)]),
                    answer("first", "second", "はい", .request),
                    answer("second", "v7", "はい", .response),
                    .text("reason", "追加が速い\n作った順に並ぶ", .response),
                ], startsNewPage: true),
                .init(caption: "時刻を隠したいときは、v4を選びます。", events: [
                    .text("target", "利用者（人数と登録時刻を隠して、URLに出す）"),
                    .together([.link(from: "target", to: "first", .request), .mark(["target", "first"], .request)]),
                    answer("first", "second", "はい", .request),
                    answer("second", "v4", "いいえ", .response),
                    .text("reason", "登録した時刻を\n他人に知られない", .response),
                ], startsNewPage: true),
            ]
        )
    }()
}
