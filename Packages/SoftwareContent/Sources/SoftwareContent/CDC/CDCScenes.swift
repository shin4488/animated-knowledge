import KnowledgeUI
import SwiftUI

/// CDC の記事に差し込むアニメーション。動作とデータの量は PostgreSQL 16 で確かめたもの。時刻は、説明のための例
enum CDCScenes {
    static let all: [KnowledgeScene] = [
        benefit.scene(id: "cdc-benefit"),
        log.scene(id: "cdc-log"),
        missedChanges.scene(id: "cdc-poll-delete"),
        lateCommit.scene(id: "cdc-poll-late"),
        snapshot.scene(id: "cdc-snapshot"),
        duplicate.scene(id: "cdc-duplicate"),
        slot.scene(id: "cdc-slot"),
        schema.scene(id: "cdc-schema"),
        choose.scene(id: "cdc-choose"),
    ]

    private static let benefit = BlockDiagram(
        blocks: [
            .init(id: "title", text: "全部の行を、1日1回、2:00に写す場合（例）", x: 0, width: 1, y: 0, style: .label),
            .init(id: "sourceName", text: "本番のDB\n注文の処理に使う", x: 0, width: 0.36, y: 24, style: .label, lines: 2),
            .init(id: "copyName", text: "分析用のDB\n集計に使う", x: 0.64, width: 0.36, y: 24, style: .label, lines: 2),
            .init(id: "source", text: "注文1001\npaid", x: 0, width: 0.36, y: 68, lines: 2),
            .init(id: "copy", text: "", x: 0.64, width: 0.36, y: 68, lines: 2),
            .init(id: "change", text: "", x: 0, width: 0.36, y: 114, style: .note, lines: 2),
            .init(id: "stale", text: "", x: 0.64, width: 0.36, y: 114, style: .note, lines: 2),
            .init(id: "allName", text: "", x: 0, width: 0.24, y: 118, style: .label),
            .init(id: "allBar", text: "", x: 0.26, width: 0.56, y: 118),
            .init(id: "allSize", text: "", x: 0.83, width: 0.17, y: 118, style: .label),
            .init(id: "changedName", text: "", x: 0, width: 0.24, y: 148, style: .label),
            // 81MB に対する 0.25MB の長さでは線が見えないため、見える太さにする
            .init(id: "changedBar", text: "", x: 0.26, width: 0.008, y: 148),
            .init(id: "changedSize", text: "", x: 0.28, width: 0.2, y: 148, style: .label),
            .init(id: "result", text: "", x: 0, width: 1, y: 182, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "1日1回の写しでは、翌日まで古いままです。", events: [
                .together([.link(from: "source", to: "copy", .request, label: "2:00に写す"), .text("copy", "注文1001\npaid", .request)]),
                .together([.text("source", "注文1001\nreturned", .note), .text("change", "10:00に返品\n（returned）")]),
                .together([.mark(["copy"], .failure), .text("stale", "翌日の2:00まで\n支払い済み（paid）", .failure)]),
                .text("result", "返品した注文の3,000円が\n16時間、売上に入ったままになる", .failure),
            ]),
            .init(caption: "回数を増やすと、変わらない行も何度も写します。", events: [
                .text("title", "全部の行を、1時間に1回写す場合（例）"), .text("source", "注文\n100万行"),
                .together([.link(from: "source", to: "copy", .failure, label: "1時間ごと"), .text("copy", "注文\n100万行", .failure)]),
                .together([.text("allName", "全部の行"), .text("allBar", " ", .failure), .text("allSize", "81MB")]),
                .text("result", "変わったのは、このうち1,000行だけ\n残りの99万9,000行も、毎回読んで送る", .failure),
            ], startsNewPage: true),
            .init(caption: "CDCは、変わった行だけを随時送ります。", events: [
                .text("title", "変わった行だけを、随時写す場合（CDC）"), .text("source", "変わった\n1,000行"),
                .text("allName", "全部の行"), .text("allBar", " "), .text("allSize", "81MB"),
                .together([.link(from: "source", to: "copy", .response, label: "随時送る"), .text("copy", "1,000行を\n反映", .response)]),
                .together([.text("changedName", "変わった行"), .text("changedBar", " ", .response), .text("changedSize", "0.25MB")]),
                .text("result", "CDC＝データベースに書かれた変更の記録を読み\nほかのデータベースなどへ、順に反映する仕組み", .response),
            ], startsNewPage: true),
        ]
    )

    private static let log: BlockDiagram = {
        let rowY: [CGFloat] = [24, 54, 84]
        func write(_ index: Int, _ sql: String, _ record: String) -> BlockDiagram.Event {
            .together([.link(from: "app\(index)", to: "record\(index)", .request, label: sql), .text("record\(index)", record, .request)])
        }
        func read(_ index: Int) -> BlockDiagram.Event {
            .together([.link(from: "record\(index)", to: "reader\(index)", .response), .mark(["record\(index)"], .response)])
        }
        func apply(_ row: String, _ text: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.link(from: "readerOut", to: "copyIn", .response), .text(row, text, tone)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "logName", text: "本番のDBのWAL（変更の記録）", x: 0.27, width: 0.58, y: 0, style: .label),
                .init(id: "app", text: "アプリ", x: 0, width: 0.15, y: 26, lines: 5),
                .init(id: "reader", text: "", x: 0.85, width: 0.15, y: 26, lines: 5),
                .init(id: "readerOut", text: "", x: 0.85, width: 0.15, y: 82),
                .init(id: "tableName", text: "本番のDBのテーブル", x: 0, width: 0.42, y: 126, style: .label),
                .init(id: "row1", text: "", x: 0, width: 0.42, y: 150),
                .init(id: "row2", text: "1002 paid", x: 0, width: 0.42, y: 180),
                .init(id: "same", text: "", x: 0.42, width: 0.16, y: 165, style: .label, lines: 2),
                .init(id: "copyName", text: "分析用のDB", x: 0.58, width: 0.27, y: 126, style: .label),
                .init(id: "copy1", text: "", x: 0.58, width: 0.42, y: 150),
                .init(id: "copy2", text: "1002 paid", x: 0.58, width: 0.42, y: 180),
                // 見出しをよけて、行の右側に縦の矢印を引くための、表示しない四角
                .init(id: "copyIn", text: "", x: 0.85, width: 0.15, y: 150),
                .init(id: "note", text: "", x: 0, width: 1, y: 216, style: .note, lines: 2),
            ] + rowY.indices.flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "app\(index)", text: "", x: 0, width: 0.15, y: rowY[index]),
                    .init(id: "record\(index)", text: "", x: 0.32, width: 0.41, y: rowY[index]),
                    .init(id: "reader\(index)", text: "", x: 0.85, width: 0.15, y: rowY[index]),
                ]
            },
            steps: [
                .init(caption: "変更は、テーブルより先にWALへ書かれます。", events: [
                    write(0, "INSERT", "追加 1001 paid"),
                    .text("row1", "1001 paid", .request),
                    .text("note", "WAL＝変更の記録。障害で変更を失わないように\nテーブルのファイルより先に、ディスクへ書く"),
                ]),
                .init(caption: "変更も削除も、WALに書き足されます。", events: [
                    write(1, "UPDATE", "変更 1001 returned"),
                    .text("row1", "1001 returned", .request),
                    write(2, "DELETE", "削除 1002"),
                    .text("row2", "（行なし）", .waiting),
                    .text("note", "消した行は、テーブルには残らないが\n削除したことは、WALに残る"),
                ]),
                .init(caption: "CDCがWALを順に読み、同じ変更を行います。", events: [
                    .text("reader", "CDCの\n処理\n\n読んで\n写す", .response),
                    read(0), apply("copy1", "1001 paid", .response),
                    read(1), apply("copy1", "1001 returned", .response),
                    read(2), apply("copy2", "（行なし）", .waiting),
                    .text("same", "同じ\n内容", .response),
                    .text("note", "どこまで読んだかは、本番のDBが覚える\n（この仕組みを、レプリケーションスロットと呼ぶ）"),
                ]),
            ]
        )
    }()

    private static let missedChanges: BlockDiagram = {
        let ids = ["1001", "1002", "1003"]
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "更新日時の新しい行だけを、1時間ごとに写す場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "condition", text: "11:00に写す行：更新日時 > 10:00（前回の最新）", x: 0, width: 1, y: 24),
                .init(id: "sourceName", text: "本番のDB\n番号・状態・更新日時", x: 0, width: 0.46, y: 58, style: .label, lines: 2),
                .init(id: "copyName", text: "分析用のDB\n番号・状態", x: 0.64, width: 0.36, y: 58, style: .label, lines: 2),
                .init(id: "note", text: "", x: 0, width: 1, y: 200, style: .note, lines: 2),
            ] + ids.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 102 + CGFloat(index) * 32
                return [
                    .init(id: "source\(index)", text: "\(ids[index]) paid 9:00", x: 0, width: 0.46, y: y),
                    .init(id: "copy\(index)", text: "\(ids[index]) paid", x: 0.64, width: 0.36, y: y),
                ]
            },
            steps: [
                .init(caption: "変わった行は、更新日時で見つかります。", events: [
                    .text("source0", "1001 returned 10:20", .request),
                    .together([.link(from: "source0", to: "copy0", .response, label: "写す"), .text("copy0", "1001 returned", .response)]),
                    .text("note", "10:20は、10:00より新しい\n→ 写す", .response),
                ]),
                .init(caption: "消した行は、検索に出てきません。", events: [
                    .together([.text("source1", "（10:30に削除）", .waiting), .text("note", "")]),
                    .together([.link(from: "source1", to: "copy1", .failure, isBlocked: true), .mark(["copy1"], .failure)]),
                    .text("note", "消えた行は、条件で探しても見つからない\n→ 1002が分析用のDBに残り、売上に入ったままになる", .failure),
                ]),
                .init(caption: "途中の状態は、写されません。", events: [
                    .together([.text("source2", "1003 shipped 10:40", .note), .text("note", "")]),
                    .text("source2", "1003 returned 10:50", .request),
                    .together([.link(from: "source2", to: "copy2", .response, label: "写す"), .text("copy2", "1003 returned", .note)]),
                    .text("note", "10:40の発送（shipped）は、返品で上書きされた\n→ 発送したことが、分析用のDBでは分からない", .failure),
                ]),
            ]
        )
    }()

    private static let lateCommit = SequenceDiagram(
        participants: ["処理A\n注文1001を変更", "本番のDB", "写す処理\n1時間に1回"],
        steps: [
            .init(caption: "更新日時は、確定より前に決まります。", events: [
                .message(from: 0, to: 1, "1001を変更", detail: "更新日時\n10:59:50", tone: .request),
                .note(at: 1, "まだ確定していない\n→ ほかの処理には見えない", tone: .waiting),
                .note(at: 1, "別の処理が1002を変更し、すぐに確定\n更新日時は10:59:55"),
            ]),
            .init(caption: "そのときに見える行だけを、写します。", events: [
                .marker("11:00の写し"),
                .message(from: 2, to: 1, "新しい行は？", tone: .request),
                .message(from: 1, to: 2, "1002だけ", tone: .response),
                .note(at: 2, "10:59:55まで写した\n→ 次は、その後を探す"),
            ]),
            .init(caption: "後から確定した行は、見つかりません。", events: [
                .marker("11:00の写しの後"),
                .message(from: 0, to: 1, "1001を確定", detail: "更新日時は\n10:59:50のまま", tone: .request),
                .marker("12:00の写し"),
                .message(from: 2, to: 1, "新しい行は？", detail: "10:59:55より後", tone: .request),
                .message(from: 1, to: 2, "0件", tone: .failure),
                .note(at: 2, "1001は、10:59:55より前\n→ 次に変わるまで、写されない", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let snapshot: BlockDiagram = {
        func apply() -> BlockDiagram.Event {
            .together([.link(from: "after", to: "copy0", .response), .mark(["after"], .response), .text("copy0", "1001 returned", .response)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "全件を写した後で、読み始める位置を決める場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "logName", text: "本番のDBのWAL\n上から順に書かれる", x: 0, width: 0.44, y: 24, style: .label, lines: 2),
                .init(id: "copyName", text: "分析用のDB", x: 0.62, width: 0.38, y: 38, style: .label),
                .init(id: "start", text: "", x: 0, width: 0.44, y: 66, style: .label),
                .init(id: "before", text: "", x: 0, width: 0.44, y: 96),
                .init(id: "position", text: "", x: 0, width: 0.44, y: 126, style: .label),
                .init(id: "after", text: "", x: 0, width: 0.44, y: 156),
                .init(id: "copy0", text: "", x: 0.62, width: 0.38, y: 66),
                .init(id: "copy1", text: "", x: 0.62, width: 0.38, y: 96),
                .init(id: "copy2", text: "", x: 0.62, width: 0.38, y: 126),
                .init(id: "note", text: "", x: 0, width: 1, y: 194, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "先に全件を写すと、間の変更が抜けます。", events: [
                    .text("start", "① 全件を写す", .request),
                    .together([.link(from: "start", to: "copy0", .request, label: "全件"), .text("copy0", "1001 paid", .request), .text("copy1", "1002 paid", .request)]),
                    .text("before", "追加 1003 paid", .note),
                    .text("position", "② ここから読む", .request),
                    .text("after", "変更 1001 returned", .note),
                    apply(),
                    .together([.mark(["before"], .failure), .text("copy2", "1003がない", .failure)]),
                    .text("note", "①と②の間に追加した1003は\n写しにも、続きにも入らない", .failure),
                ]),
                .init(caption: "先に位置を決め、その時点の全件を写します。", events: [
                    .text("title", "読み始める位置を、先に決める場合"), .text("before", "追加 1003 paid"),
                    .text("position", "① ここから読む", .request),
                    .together([
                        .link(from: "position", to: "copy2", .request, label: "② 全件"),
                        .text("copy0", "1001 paid", .request), .text("copy1", "1002 paid", .request), .text("copy2", "1003 paid", .request),
                    ]),
                    .together([.mark(["before"], .response), .text("note", "写すのは、①の時点の内容\n→ その前に追加した1003も入っている", .response)]),
                ], startsNewPage: true),
                .init(caption: "写し終えたら、続きを順に反映します。", events: [
                    .text("title", "読み始める位置を、先に決める場合"), .text("before", "追加 1003 paid"), .text("position", "① ここから読む"),
                    .text("copy0", "1001 paid"), .text("copy1", "1002 paid"), .text("copy2", "1003 paid"),
                    .together([.text("after", "変更 1001 returned", .note), .text("note", "写している間の変更は、WALに残しておく")]),
                    apply(),
                    .text("note", "③ 続きを、①の位置から反映する\n→ 本番と同じ内容になる", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let duplicate = BlockDiagram(
        blocks: [
            .init(id: "title", text: "反映した直後に、CDCの処理が止まった場合", x: 0, width: 1, y: 0, style: .label),
            .init(id: "changeName", text: "届いた変更", x: 0, width: 0.46, y: 24, style: .label),
            .init(id: "change0", text: "", x: 0, width: 0.46, y: 48),
            .init(id: "change1", text: "", x: 0, width: 0.46, y: 80),
            .init(id: "againName", text: "", x: 0, width: 0.46, y: 108, style: .label),
            .init(id: "change2", text: "", x: 0, width: 0.46, y: 132),
            .init(id: "targetName", text: "CDCの処理", x: 0.62, width: 0.38, y: 24, style: .label),
            .init(id: "target", text: " ", x: 0.62, width: 0.38, y: 48, lines: 7),
            // 届いた変更と同じ高さに矢印を引くための、表示しない四角
            .init(id: "target0", text: "", x: 0.62, width: 0.38, y: 48),
            .init(id: "target1", text: "", x: 0.62, width: 0.38, y: 80),
            .init(id: "target2", text: "", x: 0.62, width: 0.38, y: 132),
            .init(id: "note", text: "", x: 0, width: 1, y: 170, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "位置を保存する前に止まると、同じ変更がまた届きます。", events: [
                .together([.text("change0", "位置1 1001 paid", .request), .text("note", "位置＝WALの中で、その変更が書かれた場所")]),
                .together([.link(from: "change0", to: "target0", .request), .text("target", "位置1を反映", .request)]),
                .text("change1", "位置2 1001 shipped", .request),
                .together([.link(from: "change1", to: "target1", .request), .text("target", "位置1を反映\n位置2を反映", .request)]),
                .text("target", "位置1を反映\n位置2を反映\n\n停止", .failure),
                .together([.text("againName", "再起動の後"), .text("change2", "位置1 1001 paid", .note)]),
                .text("note", "読み終えた位置を、まだ保存していなかった\n→ 前に保存した位置から、もう一度届く"),
            ]),
            .init(caption: "届くたびに足すと、同じ注文を2回数えます。", events: [
                .text("title", "注文の追加が届くたびに、金額を売上に足す場合"), .text("change0", "位置1 追加 3,000円"),
                .text("targetName", "売上"), .text("target", "0円"), .text("againName", "再起動の後"), .text("change2", "位置1 追加 3,000円"),
                .together([.link(from: "change0", to: "target0", .request), .text("target", "3,000円", .request)]),
                .together([.link(from: "change2", to: "target2", .failure), .text("target", "6,000円", .failure)]),
                .text("note", "注文は1件なのに、2件分の売上になる", .failure),
            ], startsNewPage: true),
            .init(caption: "主キーと位置で、古い変更を見分けます。", events: [
                .text("title", "番号（主キー）が同じ行を、新しい変更で上書きする場合"),
                .text("change0", "位置1 1001 paid"), .text("change1", "位置2 1001 shipped"), .text("targetName", "写した注文の行"), .text("target", " "),
                .text("againName", "再起動の後"), .text("change2", "位置1 1001 paid"),
                .together([.link(from: "change0", to: "target0", .request), .text("target", "1001 paid\n位置1", .request)]),
                .together([.link(from: "change1", to: "target1", .request), .text("target", "1001 shipped\n位置2", .request)]),
                .together([.link(from: "change2", to: "target2", .response, isBlocked: true), .mark(["target"], .response)]),
                .text("note", "位置1は、保存してある位置2より前\n→ 古い変更なので、上書きしない", .response),
            ], startsNewPage: true),
        ]
    )

    private static let slot: BlockDiagram = {
        /// 1GB を表す棒の幅
        let unit = 0.55
        let growing: [(name: String, megabytes: Int, tone: DiagramTone)] = [
            ("読んでいる間", 0, .response), ("＋100万行", 155, .failure), ("＋200万行", 310, .failure), ("＋300万行", 465, .failure),
        ]
        let limited: [(name: String, megabytes: Int, tone: DiagramTone)] = [("＋500万行", 775, .note), ("＋600万行", 930, .note), ("＋700万行", 0, .response)]
        func y(_ index: Int) -> CGFloat { 134 + CGFloat(index) * 30 }
        func bars(_ prefix: String, _ rows: [(name: String, megabytes: Int, tone: DiagramTone)]) -> [BlockDiagram.Block] {
            rows.indices.map { index in
                // 0MB でも、棒があることが見える太さにする
                let width: Double = max(0.008, unit * Double(rows[index].megabytes) / 1024)
                return .init(id: "\(prefix)\(index)", text: "", x: 0.28, width: width, y: y(index))
            }
        }
        let labels: [BlockDiagram.Block] = growing.indices.flatMap { index -> [BlockDiagram.Block] in
            [
                .init(id: "name\(index)", text: "", x: 0, width: 0.26, y: y(index), style: .label),
                .init(id: "size\(index)", text: "", x: 0.85, width: 0.15, y: y(index), style: .label),
            ]
        }
        let measured: [BlockDiagram.Block] = labels + bars("growing", growing) + bars("limited", limited)
        func show(_ prefix: String, _ index: Int, _ row: (name: String, megabytes: Int, tone: DiagramTone)) -> BlockDiagram.Event {
            .together([.text("name\(index)", row.name), .text("\(prefix)\(index)", " ", row.tone), .text("size\(index)", "\(row.megabytes)MB")])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "注文を、100万行ずつ追加し続けた場合（測った例）", x: 0, width: 1, y: 0, style: .label),
                .init(id: "source", text: "本番のDB\n書き込み中", x: 0, width: 0.36, y: 26, lines: 2),
                .init(id: "reader", text: "CDCの処理\n読んで写す", x: 0.64, width: 0.36, y: 26, lines: 2),
                .init(id: "slot", text: "", x: 0, width: 1, y: 74, style: .note),
                .init(id: "chart", text: "スロットが残しているWAL", x: 0, width: 0.6, y: 108, style: .label),
                .init(id: "limitName", text: "", x: 0.72, width: 0.22, y: 108, style: .label),
                .init(id: "limit", text: "", x: 0.28 + unit - 0.002, width: 0.006, y: 134, lines: 5),
                .init(id: "full", text: "", x: 0.28, width: 0.72, y: y(4)),
                .init(id: "fullName", text: "", x: 0, width: 0.26, y: y(4), style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: y(5) + 4, style: .note, lines: 2),
            ] + measured,
            steps: [
                .init(caption: "読み終えたWALは、消されていきます。", events: [
                    .together([.link(from: "source", to: "reader", .response, label: "WAL"), .mark(["source", "reader"], .response)]),
                    .text("slot", "スロット＝どこまで読んだかの記録（本番のDBにある）", .response),
                    show("growing", 0, growing[0]),
                ]),
                .init(caption: "まだ読まれていないWALは、消せません。", events: [
                    .text("reader", "CDCの処理\n停止", .failure),
                    .together([.link(from: "source", to: "reader", .failure, isBlocked: true), .text("slot", "スロット：まだ読まれていない分は、消させない", .failure)]),
                    show("growing", 1, growing[1]), show("growing", 2, growing[2]), show("growing", 3, growing[3]),
                ]),
                .init(caption: "ディスクがいっぱいになると、本番も止まります。", events: [
                    .together([.text("fullName", "止まったまま"), .text("full", "ディスクの空きがなくなる", .failure)]),
                    .text("source", "本番のDB\n停止", .failure),
                    .text("result", "WALを書けないと、データベースは動けない\n→ 注文も受け付けられない", .failure),
                ]),
                .init(caption: "上限を決めると、WALは増え続けません。", events: [
                    .text("title", "残すWALの上限を、1GBに決めた場合（測った例）"),
                    .text("reader", "CDCの処理\n停止"), .text("slot", "スロット：まだ読まれていない分は、消させない"),
                    .together([.text("limitName", "上限 1GB", .failure), .text("limit", " ", .failure)]),
                    show("limited", 0, limited[0]), show("limited", 1, limited[1]),
                    .together([.text("slot", "スロット：上限を超えたので、もう使えない（lost）", .failure), .text("name2", limited[2].name), .text("limited2", " ", .response), .text("size2", "なし")]),
                    .together([.mark(["source"], .response), .text("result", "たまったWALを消したので、本番は動き続ける\n→ CDCは、全件の写しからやり直す", .response)]),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let schema: BlockDiagram = {
        let columns = ["id", "amount", "status", "coupon"]
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "本番だけに、クーポンの列（coupon）を足した場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "sourceName", text: "本番のDBの列", x: 0, width: 0.34, y: 24, style: .label),
                .init(id: "copyName", text: "分析用のDBの列", x: 0.66, width: 0.34, y: 24, style: .label),
                .init(id: "note", text: "", x: 0, width: 1, y: 178, style: .note, lines: 2),
            ] + columns.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 50 + CGFloat(index) * 30
                let text = index == 3 ? "" : columns[index]
                return [
                    .init(id: "source\(index)", text: text, x: 0, width: 0.34, y: y),
                    .init(id: "copy\(index)", text: text, x: 0.66, width: 0.34, y: y),
                ]
            },
            steps: [
                .init(caption: "本番だけに列を足すと、反映が止まります。", events: [
                    .text("source3", "coupon", .note),
                    .together([.link(from: "source3", to: "copy3", .failure, label: "1002の追加", isBlocked: true), .text("copy3", "列がない", .failure)]),
                    .text("note", "エラーになり、後の変更もすべて待たされる\n→ その間、本番のDBにWALがたまる", .failure),
                ]),
                .init(caption: "写す先にも足すと、続きから進みます。", events: [
                    .together([.text("copy3", "coupon", .response), .text("note", "写す先にも、同じ列を足す", .response)]),
                    .link(from: "source3", to: "copy3", .response, label: "1002の追加"),
                    .text("note", "待っていた変更が、順に反映される", .response),
                ]),
                .init(caption: "列を足すときは、写す先を先にします。", events: [
                    .text("title", "写す先、本番の順に、列を足す場合"),
                    .together([.text("copy3", "coupon", .response), .text("note", "先に、写す先へ足す", .response)]),
                    .together([.text("source3", "coupon", .response), .text("note", "次に、本番へ足す", .response)]),
                    .link(from: "source3", to: "copy3", .response, label: "1002の追加"),
                    .text("note", "列がそろっているので、反映は止まらない\n消すときは逆に、本番が先、写す先が後", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let choose: BlockDiagram = {
        func ask(_ from: String, _ to: String, _ label: String? = nil) -> BlockDiagram.Event {
            .together([.link(from: from, to: to, .request, label: label), .mark([from, to], .request)])
        }
        func answer(_ from: String, _ to: String, _ label: String) -> BlockDiagram.Event {
            .together([.link(from: from, to: to, .response, label: label), .mark([to], .response)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "target", text: "商品の分類（500行。変わるのは月に数回）", x: 0, width: 1, y: 0),
                .init(id: "first", text: "1日前の値でよく\n全部の行を\n写しきれる量？", x: 0, width: 0.5, y: 60, lines: 3),
                .init(id: "second", text: "行を消さず\n途中の状態も\n要らない？", x: 0, width: 0.5, y: 158, lines: 3),
                .init(id: "full", text: "全件の写し", x: 0.7, width: 0.3, y: 74),
                .init(id: "poll", text: "更新日時で\n写す", x: 0.7, width: 0.3, y: 165, lines: 2),
                .init(id: "cdc", text: "CDC", x: 0.1, width: 0.3, y: 258),
                .init(id: "reason", text: "", x: 0.5, width: 0.5, y: 251, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "小さく、急がないデータは、全件を写します。", events: [
                    ask("target", "first"),
                    answer("first", "full", "はい"),
                    .text("reason", "消した行も反映され\n仕組みが最も簡単", .response),
                ]),
                .init(caption: "追加だけのデータは、更新日時で足ります。", events: [
                    .text("target", "閲覧の記録（毎日100万行増える。追加だけ）"),
                    ask("target", "first"),
                    ask("first", "second", "いいえ"),
                    answer("second", "poll", "はい"),
                    .text("reason", "増えた行だけを読める\n範囲は少し重ねて読む", .response),
                ], startsNewPage: true),
                .init(caption: "削除や途中の状態も要るなら、CDCにします。", events: [
                    .text("target", "注文（返品を数分で知りたい。削除もある）"),
                    ask("target", "first"),
                    ask("first", "second", "いいえ"),
                    answer("second", "cdc", "いいえ"),
                    .text("reason", "WALの監視と\n列を変える手順も要る"),
                ], startsNewPage: true),
            ]
        )
    }()
}
