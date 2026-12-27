import KnowledgeUI
import SwiftUI

/// デザインパターンの記事に差し込むアニメーション。金額の食い違い、呼ばれる回数、テストの失敗は、同じ形のコードを Python 3.13 で動かして確かめた。A社とB社のライブラリは架空
enum DesignPatternsScenes {
    static let all: [KnowledgeScene] = [
        overview.scene(id: "dp-overview"),
        strategy.scene(id: "dp-strategy"),
        adapter.scene(id: "dp-adapter"),
        observer.scene(id: "dp-observer"),
        decorator.scene(id: "dp-decorator"),
        middleware.scene(id: "dp-middleware"),
        factory.scene(id: "dp-factory"),
        sharedState.scene(id: "dp-singleton-test"),
        processes.scene(id: "dp-singleton-process"),
        choose.scene(id: "dp-choose"),
    ]

    private static let overview: BlockDiagram = {
        let parts: [(id: String, before: String, change: String, after: String, separated: String)] = [
            ("fee", "送料を計算する", "種類が増える", "送料の計算を呼ぶ", "種類ごとの計算\nStrategy"),
            ("pay", "A社に支払いを頼む", "会社が替わる", "支払いを頼む", "会社ごとの変換\nAdapter"),
            ("mail", "メールを送る", "後の処理が増える", "注文を知らせる", "注文の後の処理\nObserver"),
        ]
        let mixed: [BlockDiagram.Event] = parts.map { part in
            .together([.mark([part.id], .note), .text(part.id + "Change", part.change)])
        }
        let callers: [BlockDiagram.Event] = parts.map { .text($0.id, $0.after) }
        let separated: [BlockDiagram.Event] = parts.map { part in
            .together([.link(from: part.id, to: part.id + "Out", .response), .text(part.id + "Out", part.separated, .response)])
        }
        let hidden: [BlockDiagram.Event] = ["title", "sum", "fee", "pay", "mail"].map { .text($0, "") }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "注文の処理のファイル", x: 0, width: 0.46, y: 0, style: .label),
                .init(id: "sum", text: "商品の合計を出す", x: 0, width: 0.46, y: 24),
                .init(id: "result", text: "", x: 0, width: 1, y: 200, style: .note, lines: 2),
                .init(id: "review", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "long", text: "", x: 0, width: 1, y: 24, lines: 2),
                .init(id: "short", text: "", x: 0.16, width: 0.68, y: 104),
                .init(id: "meaning", text: "", x: 0, width: 1, y: 144, style: .note, lines: 2),
            ] + parts.indices.flatMap { index -> [BlockDiagram.Block] in
                let part = parts[index], y = 58 + CGFloat(index) * 46
                return [
                    .init(id: part.id, text: part.before, x: 0, width: 0.46, y: y, lines: 2),
                    .init(id: part.id + "Change", text: "", x: 0.54, width: 0.46, y: y + 7, style: .note),
                    .init(id: part.id + "Out", text: "", x: 0.58, width: 0.42, y: y, lines: 2),
                ]
            },
            steps: [
                .init(caption: "注文の処理に、変わりやすい部分が混ざっています。", events: mixed + [
                    .text("result", "どの変更でも、同じファイルを直す\n→ 関係のない処理まで、テストし直す", .failure),
                ]),
                .init(caption: "変わる部分を外に出すと、直す範囲が狭くなります。", events: callers + separated + [
                    .text("result", "どの変更でも、直すのは右側だけ\n注文の処理は、そのまま使える", .response),
                ], startsNewPage: true),
                .init(caption: "形に名前があると、短い言葉で伝わります。", events: hidden + [
                    .text("review", "コードレビューのコメント"),
                    .text("long", "送料の計算を、種類ごとの関数に分け\n呼び方をそろえて、引数で渡しませんか"),
                    .together([.link(from: "long", to: "short", .response), .text("short", "送料は、Strategyにしませんか", .response)]),
                    .text("meaning", "どちらのコメントも、同じ形を指す\n名前を知っている人どうしなら、短く伝わる", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let strategy: BlockDiagram = {
        let files = ["カートの画面", "注文の確定", "確認メール"]
        let fees = ["standard（通常）\n500円", "express（速達）\n800円", "pickup（受け取り）\n0円"]
        let old = "速達は800円\nほかは500円"
        let fixed = "受け取りは0円\n速達は800円、ほかは500円"
        let fileBlocks: [BlockDiagram.Block] = files.indices.flatMap { index -> [BlockDiagram.Block] in
            let y = 26 + CGFloat(index) * 46
            return [
                .init(id: "file\(index)", text: files[index], x: 0, width: 0.34, y: y, lines: 2),
                .init(id: "code\(index)", text: old, x: 0.38, width: 0.62, y: y, lines: 2),
                .init(id: "fee\(index)", text: "", x: 0.56, width: 0.44, y: y, lines: 2),
                .init(id: "caller\(index)", text: "", x: Double(index) * 0.345, width: 0.31, y: 170, lines: 2),
            ]
        }
        let hidden: [BlockDiagram.Event] = files.indices.flatMap { index -> [BlockDiagram.Event] in
            [.text("file\(index)", ""), .text("code\(index)", "")]
        }
        let separated: [BlockDiagram.Event] = hidden + files.indices.map { .text("caller\($0)", files[$0] + "\ntotalを呼ぶ") }
        func pass(_ index: Int, total: String) -> BlockDiagram.Event {
            .together([.link(from: "fee\(index)", to: "total", .request, label: "渡す"), .text("total", total, .request)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "依頼：送料に「店で受け取り（0円）」を足す", x: 0, width: 1, y: 0, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 166, style: .note, lines: 2),
                .init(id: "total", text: "", x: 0, width: 0.4, y: 72, lines: 2),
                .init(id: "meaning", text: "", x: 0, width: 1, y: 218, style: .note, lines: 2),
            ] + fileBlocks,
            steps: [
                .init(caption: "同じ分岐が、3つのファイルにあります。", events: [
                    .mark(["code0", "code1", "code2"], .note),
                    .text("result", "送料の種類が増えると、3か所とも直す", .note),
                ]),
                .init(caption: "1か所を直し忘れると、金額が食い違います。", events: [
                    .text("code0", fixed, .response),
                    .text("code1", fixed, .response),
                    .text("code2", "直し忘れ：受け取りも\n「ほか」の500円になる", .failure),
                    .together([
                        .text("file0", "カートの画面\n3,000円", .response), .text("file1", "注文の確定\n3,000円", .response),
                        .text("file2", "確認メール\n3,500円", .failure),
                        .text("result", "商品3,000円分を、店で受け取る注文\n→ メールの金額だけ、500円多い", .failure),
                    ]),
                ]),
                .init(caption: "種類ごとに関数を分け、選んだものを渡します。", events: separated + [
                    .text("title", "商品3,000円分を、通常の配送で送る注文"),
                    .text("total", "total（合計）\n3,000円＋送料"), .text("fee0", fees[0]), .text("fee1", fees[1]),
                    .mark(["fee0"], .request),
                    pass(0, total: "total（合計）\n3,000＋500円"),
                    .text("meaning", "Strategy＝種類ごとの計算の呼び方をそろえ\n外から渡す形。totalは、種類を知らない", .request),
                ], startsNewPage: true),
                .init(caption: "種類を足すときに直すのは、1つのファイルだけです。", events: separated + [
                    .text("title", "依頼：送料に「店で受け取り（0円）」を足す"),
                    .text("total", "total（合計）\n3,000円＋送料"), .text("fee0", fees[0]), .text("fee1", fees[1]),
                    .text("fee2", fees[2], .response),
                    pass(2, total: "total（合計）\n3,000＋0円"),
                    .together([
                        .text("caller0", "カートの画面\n3,000円", .response), .text("caller1", "注文の確定\n3,000円", .response),
                        .text("caller2", "確認メール\n3,000円", .response),
                    ]),
                    .text("meaning", "足したのは、関数1つと、選ぶための表の1行\n下の3つのファイルは、変えていない", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let adapter: BlockDiagram = {
        let callers = ["注文の確定", "定期便の注文", "電話の注文"]
        let calling: [BlockDiagram.Event] = [.text("library", "")] + callers.indices.map { .text("caller\($0)", callers[$0] + "\nchargeを呼ぶ") }
        let aAdapter = "A社用のAdapter\ncharge(1001, 3000)\nをA社の形に変換"
        let aLibrary = "A社のpay\nyen=3000\norder_no=1001"
        func links(to block: String, _ tone: DiagramTone, isBlocked: Bool = false) -> BlockDiagram.Event {
            .together(callers.indices.map { .link(from: "caller\($0)", to: block, tone, isBlocked: isBlocked) })
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "A社の決済を、3つのファイルから呼ぶ", x: 0, width: 1, y: 0, style: .label),
                .init(id: "library", text: "A社のライブラリにある、支払いの関数\npay(yen, order_no)", x: 0, width: 1, y: 118, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 170, style: .note, lines: 2),
                .init(id: "aAdapter", text: "", x: 0, width: 0.48, y: 106, lines: 3),
                .init(id: "bAdapter", text: "", x: 0.52, width: 0.48, y: 106, lines: 3),
                // 左端の四角からの矢印が、横の辺ではなく上の辺に届くよう、中心を変えずに幅を広げた矢印の端
                .init(id: "bAdapterTop", text: "", x: 0.3, width: 0.92, y: 106, lines: 3),
                .init(id: "a", text: "", x: 0, width: 0.48, y: 186, lines: 4),
                .init(id: "b", text: "", x: 0.52, width: 0.48, y: 186, lines: 4),
                .init(id: "meaning", text: "", x: 0, width: 1, y: 264, style: .note, lines: 2),
            ] + callers.indices.map {
                .init(id: "caller\($0)", text: callers[$0] + "\npayを呼ぶ", x: Double($0) * 0.345, width: 0.31, y: 24, lines: 2)
            },
            steps: [
                .init(caption: "A社の呼び方が、3つのファイルに書かれています。", events: [
                    links(to: "library", .request),
                ]),
                .init(caption: "B社に替えると、3つとも直すことになります。", events: [
                    .together([.text("title", "依頼：決済会社を、B社に替える"), .text("library", "B社のライブラリにある、支払いの関数\ncreate_payment(order, value, currency)", .note)]),
                    links(to: "library", .failure, isBlocked: true),
                    .text("result", "関数の名前、引数、失敗の伝え方が違う\n→ 3つのファイルを、それぞれ書き直す", .failure),
                ]),
                .init(caption: "間に、呼び方を変換する部分を置きます。", events: calling + [
                    .text("title", "charge＝自分たちで決めた、支払いの関数"),
                    .text("aAdapter", aAdapter, .request),
                    links(to: "aAdapter", .request),
                    .together([.link(from: "aAdapter", to: "a", .request), .text("a", aLibrary, .request)]),
                    .text("meaning", "Adapter＝呼び方を変換する部分\nA社の呼び方を知っているのは、ここだけ", .request),
                ], startsNewPage: true),
                .init(caption: "B社用を足せば、呼ぶ側は変えずに済みます。", events: calling + [
                    .text("title", "依頼：決済会社を、B社に替える"), .text("aAdapter", aAdapter), .text("a", aLibrary),
                    .text("bAdapter", "B社用のAdapter\ncharge(1001, 3000)\nをB社の形に変換", .response),
                    links(to: "bAdapterTop", .response),
                    .together([.link(from: "bAdapter", to: "b", .response), .text("b", "B社のcreate_payment\norder=1001\nvalue=\"3000\"\ncurrency=\"JPY\"", .response)]),
                    .text("meaning", "金額を文字列に変え、通貨を付けて渡す\n3つのファイルは、変えていない", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let observer: BlockDiagram = {
        let receivers = ["メールを送る", "在庫の表示を更新", "ポイントを付ける"]
        let names = ["1 メール", "2 在庫の表示", "3 ポイント"]
        let rowBlocks: [BlockDiagram.Block] = receivers.indices.flatMap { index -> [BlockDiagram.Block] in
            let y = 110 + CGFloat(index) * 46
            return [
                .init(id: "row\(index)", text: "", x: 0, width: 0.44, y: y, lines: 2),
                .init(id: "receiver\(index)", text: "", x: 0.58, width: 0.42, y: y, lines: 2),
            ]
        }
        let unregistered: [BlockDiagram.Event] = [.text("listName", "知らせる先の一覧")] + receivers.indices.map { .text("receiver\($0)", receivers[$0]) }
        let registered: [BlockDiagram.Event] = unregistered + names.indices.map { .text("row\($0)", names[$0]) }
        let register: [BlockDiagram.Event] = names.indices.map { index in
            .together([.link(from: "receiver\(index)", to: "row\(index)", .request, label: "登録"), .text("row\(index)", names[index], .request)])
        }
        let notify: [BlockDiagram.Event] = names.indices.map { index in
            .together([.link(from: "row\(index)", to: "receiver\(index)", .response), .mark(["receiver\(index)"], .response)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "依頼：注文の後に、ポイントを付ける", x: 0, width: 1, y: 0, style: .label),
                .init(id: "place", text: "注文の確定\n1001を保存", x: 0, width: 0.44, y: 26, lines: 2),
                .init(id: "error", text: "", x: 0.58, width: 0.42, y: 26, lines: 2),
                .init(id: "listName", text: "", x: 0, width: 0.44, y: 86, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 254, style: .note, lines: 2),
            ] + rowBlocks,
            steps: [
                .init(caption: "処理が増えるたびに、注文の確定を直します。", events: [
                    .text("listName", "中に書いた呼び出し"), .text("row0", "メールの処理を呼ぶ"), .text("row1", "在庫表示の処理を呼ぶ"),
                    .text("receiver0", receivers[0]), .text("receiver1", receivers[1]),
                    .together([
                        .link(from: "row0", to: "receiver0", .request), .link(from: "row1", to: "receiver1", .request),
                        .mark(["receiver0", "receiver1"], .request),
                    ]),
                    .text("receiver2", receivers[2], .note),
                    .text("row2", "ポイントの処理を呼ぶ", .note),
                    .link(from: "row2", to: "receiver2", .note),
                    .together([.mark(["place"], .failure), .text("result", "処理を足すたびに、注文の確定を直す\n→ 注文の保存から、テストし直す", .failure)]),
                ], startsNewPage: true),
                .init(caption: "先に、動かす処理を一覧に登録します。", events: unregistered + [.text("title", "呼び出しを、注文の確定の外に出す")] + register + [
                    .text("result", "Observer＝知らせる先を登録しておき\n何かが起きたら、順に知らせる形", .request),
                ], startsNewPage: true),
                .init(caption: "注文の確定は、一覧の順に知らせるだけです。", events: registered + [
                    .text("title", "注文1001を保存した後"),
                    .link(from: "place", to: "listName", .response),
                ] + notify + [
                    .text("result", "注文の確定は、だれが受け取るかを知らない\n処理を足すときは、一覧に1行登録する", .response),
                ], startsNewPage: true),
                .init(caption: "1つが失敗すると、後ろの処理は呼ばれません。", events: registered + [
                    .text("title", "メールサーバーが止まっているとき"),
                    .together([.link(from: "row0", to: "receiver0", .failure), .text("receiver0", receivers[0] + "\n接続できない", .failure)]),
                    .together([.text("receiver1", receivers[1] + "\n呼ばれない", .waiting), .text("receiver2", receivers[2] + "\n呼ばれない", .waiting)]),
                    .together([.link(from: "receiver0", to: "error", .failure), .text("error", "失敗の知らせ\n（例外）が戻る", .failure)]),
                    .together([.link(from: "error", to: "place", .failure), .text("place", "注文の確定\n保存した後に失敗", .failure)]),
                    .text("result", "1件ずつ失敗を受け止めて記録すれば\n後ろの2つも動き、注文も失敗しない", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    /// 行きと帰りの矢印が重ならないよう、文字のない四角を矢印の端に使う
    private static func anchor(_ id: String, x: Double, y: CGFloat) -> BlockDiagram.Block {
        .init(id: id, text: "", x: x - 0.01, width: 0.02, y: y)
    }

    private static let decorator = RegionDiagram(
        regions: [
            .init(title: "キャッシュ：前の結果を返す", x: 0, width: 1, y: 52, height: 158, steps: 2 ... 2, tones: [2: .response]),
            .init(title: "再試行：3回まで呼ぶ", x: 0.03, width: 0.94, y: 114, height: 88, steps: 1 ... 2, tones: [1: .request]),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "caller", text: "画面：get_price(\"本\")を呼ぶ", x: 0, width: 1, y: 0),
                .init(id: "saved", text: "", x: 0.52, width: 0.42, y: 80),
                .init(id: "tries", text: "get_priceの中身は\nfetch_priceだけ", x: 0.06, width: 0.4, y: 150, style: .note, lines: 2),
                .init(id: "fetch", text: "fetch_price\n通信して調べる", x: 0.52, width: 0.42, y: 150, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 220, style: .note, lines: 2),
                anchor("callerDown", x: 0.6, y: 0), anchor("callerUp", x: 0.87, y: 0),
                anchor("fetchDown", x: 0.6, y: 150), anchor("fetchUp", x: 0.87, y: 150),
                anchor("retry", x: 0.735, y: 90), anchor("fetchRetry", x: 0.735, y: 150),
                anchor("savedDown", x: 0.6, y: 80), anchor("savedUp", x: 0.87, y: 80),
            ],
            steps: [
                .init(caption: "通信が1回失敗しただけで、価格を表示できません。", events: [
                    .together([.link(from: "callerDown", to: "fetchDown", .request), .text("fetch", "fetch_price\n応答がない", .failure)]),
                    .link(from: "fetchUp", to: "callerUp", .failure, label: "失敗"),
                    .text("result", "依頼：失敗したら、もう一度呼ぶ（再試行）", .note),
                ]),
                .init(caption: "同じ呼び方のまま、再試行の層で包みます。", events: [
                    .text("tries", ""),
                    .together([.link(from: "callerDown", to: "fetchDown", .request), .text("fetch", "fetch_price\n応答がない", .failure), .text("tries", "1回目：失敗", .failure)]),
                    .together([.link(from: "retry", to: "fetchRetry", .request), .text("fetch", "fetch_price\n2,000円", .response), .text("tries", "1回目：失敗\n2回目：2,000円", .response)]),
                    .link(from: "fetchUp", to: "callerUp", .response, label: "2,000円"),
                    .text("result", "get_priceの中身を、包んだ関数に替える\n画面もfetch_priceも、変えていない", .response),
                ], startsNewPage: true),
                .init(caption: "キャッシュも、外側から包むだけで足せます。", events: [
                    .text("tries", ""), .text("caller", "画面：get_price(\"本\")を、もう一度呼ぶ"),
                    .text("saved", "前の結果：2,000円", .response),
                    .link(from: "callerDown", to: "savedDown", .request),
                    .together([.link(from: "savedUp", to: "callerUp", .response), .text("fetch", "fetch_price\n呼ばれない", .waiting)]),
                    .text("result", "Decorator＝同じ呼び方のまま、外側から\n処理を足す形。何重にも包める", .response),
                ], startsNewPage: true),
            ]
        )
    )

    private static let middleware: BlockDiagram = {
        let log = "ログ：結果を記録する"
        let auth = "認証：だれかを確かめる"
        let view = "注文の一覧を作る"
        func y(_ layer: Int) -> CGFloat { 26 + CGFloat(layer) * 54 }
        func down(_ layer: Int, _ tone: DiagramTone = .request) -> BlockDiagram.Event { .link(from: "down\(layer)", to: "down\(layer + 1)", tone) }
        func up(_ layer: Int, _ status: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .link(from: "up\(layer)", to: "up\(layer - 1)", tone, label: status)
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "どのリクエストでも、処理の前後に動く2つの層", x: 0, width: 1, y: 0, style: .label),
                .init(id: "layer0", text: "GET /orders", x: 0, width: 0.6, y: y(0)),
                .init(id: "layer1", text: log, x: 0, width: 0.6, y: y(1)),
                .init(id: "layer2", text: auth, x: 0, width: 0.6, y: y(2)),
                .init(id: "layer3", text: view, x: 0, width: 0.6, y: y(3)),
                .init(id: "result", text: "", x: 0, width: 1, y: 224, style: .note, lines: 2),
            ] + (0 ... 3).flatMap { layer in
                [
                    anchor("down\(layer)", x: 0.14, y: y(layer)), anchor("up\(layer)", x: 0.46, y: y(layer)),
                    .init(id: "note\(layer)", text: "", x: 0.64, width: 0.36, y: y(layer), style: .note),
                ]
            },
            steps: [
                .init(caption: "リクエストは、外側の層から順に通ります。", events: [
                    .together([down(0), .mark(["layer1"], .request)]),
                    .together([down(1), .mark(["layer2"], .request), .text("note2", "ログイン中", .response)]),
                    .together([down(2), .mark(["layer3"], .request)]),
                ]),
                .init(caption: "応答は、逆の順に戻ります。", events: [
                    up(3, "200", .response),
                    .together([up(2, "200", .response), .text("note1", "200を記録", .response)]),
                    up(1, "200", .response),
                    .text("result", "ミドルウェア＝リクエストの処理の前後に動く層\n一覧を作る処理は変えずに、足せる", .response),
                ]),
                .init(caption: "認証が断ると、内側の処理は動きません。", events: [
                    .together([down(0), .mark(["layer1"], .request)]),
                    .together([down(1), .mark(["layer2"], .failure), .text("note2", "ログインしていない", .failure)]),
                    .together([.mark(["layer3"], .waiting), .text("note3", "呼ばれない", .waiting)]),
                    .together([up(2, "401", .failure), .text("note1", "401を記録", .response)]),
                    up(1, "401", .failure),
                ], startsNewPage: true),
                .init(caption: "認証を外側に置くと、断った記録がログに残りません。", events: [
                    .text("title", "ログと認証の順を、入れ替えた場合"), .text("layer1", auth), .text("layer2", log),
                    .together([down(0), .mark(["layer1"], .failure), .text("note1", "ログインしていない", .failure)]),
                    .together([.mark(["layer2", "layer3"], .waiting), .text("note2", "記録がない", .failure), .text("note3", "呼ばれない", .waiting)]),
                    up(1, "401", .failure),
                    .text("result", "包む順で、結果が変わる\n→ すべてを記録するログは、外側に置く", .note),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let factory: BlockDiagram = {
        let entries = ["画面のサーバー", "管理画面", "夜間の返金処理"]
        let payments = ["production\n本番の決済", "staging\nテスト用の決済", "development\n通信しない偽物"]
        let old = "開発なら通信しない偽物\nほかは本番の決済"
        let fixed = "検証ならテスト用の決済\n開発なら偽物、ほかは本番"
        let entryBlocks: [BlockDiagram.Block] = entries.indices.flatMap { index -> [BlockDiagram.Block] in
            let y = 26 + CGFloat(index) * 52
            return [
                .init(id: "entry\(index)", text: entries[index], x: 0, width: 0.34, y: y, lines: 2),
                .init(id: "code\(index)", text: old, x: 0.38, width: 0.62, y: y, lines: 2),
                .init(id: "caller\(index)", text: "", x: Double(index) * 0.345, width: 0.31, y: 24),
                .init(id: "payment\(index)", text: "", x: Double(index) * 0.345, width: 0.31, y: 144, lines: 2),
            ]
        }
        let gathered: [BlockDiagram.Event] = entries.indices.flatMap { index -> [BlockDiagram.Event] in
            [.text("entry\(index)", ""), .text("code\(index)", ""), .text("caller\(index)", entries[index]), .text("payment\(index)", payments[index])]
        }
        let calls: [BlockDiagram.Event] = entries.indices.map { .link(from: "caller\($0)", to: "create", .request) }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "依頼：検証環境（公開前に試す場所）を足す", x: 0, width: 1, y: 0, style: .label),
                .init(id: "result", text: "", x: 0, width: 1, y: 196, style: .note, lines: 2),
                .init(id: "create", text: "", x: 0.1, width: 0.8, y: 84),
            ] + entryBlocks,
            steps: [
                .init(caption: "1か所を直し忘れると、本番の決済につながります。", events: [
                    .text("code0", fixed, .response),
                    .text("code1", fixed, .response),
                    .text("code2", "直し忘れ：検証環境も\n「ほか」の本番になる", .failure),
                    .text("result", "試すつもりの返金が\n本番の決済サービスに届く", .failure),
                ]),
                .init(caption: "どれを作るかの条件を、1つの関数にまとめます。", events: gathered + [
                    .text("title", "検証環境（staging）で、起動するとき"),
                    .text("create", "create_payment(環境の名前)"),
                    .together(calls + [.text("create", "create_payment(\"staging\")", .response)]),
                    .together([.link(from: "create", to: "payment1", .response), .mark(["payment1"], .response)]),
                    .text("result", "Factory＝条件に合うものを作って返す部分\n環境を足すときに直すのは、ここだけ", .response),
                ], startsNewPage: true),
                .init(caption: "知らない名前は、本番にせず、エラーで止めます。", events: gathered + [
                    .text("title", "環境の名前を、prodと書き間違えた場合"),
                    .text("create", "create_payment(環境の名前)"),
                    .together(calls + [.text("create", "create_payment(\"prod\")", .failure)]),
                    .together(payments.indices.map { .link(from: "create", to: "payment\($0)", .failure, isBlocked: true) }),
                    .text("result", "エラー（ValueError）になり、起動が止まる\n→ 注文を受ける前に、間違いに気付ける", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let sharedState = BlockDiagram(
        blocks: [
            .init(id: "title", text: "Singleton＝1つだけ作り、どこからでも使える形", x: 0, width: 1, y: 0, style: .label),
            .init(id: "left", text: "注文の処理", x: 0, width: 0.47, y: 26, lines: 2),
            .init(id: "right", text: "返金の処理", x: 0.53, width: 0.47, y: 26, lines: 2),
            .init(id: "shared", text: "", x: 0.24, width: 0.52, y: 122, lines: 2),
            .init(id: "ownLeft", text: "", x: 0, width: 0.47, y: 122, lines: 2),
            .init(id: "ownRight", text: "", x: 0.53, width: 0.47, y: 122, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 174, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "コネクションプールは、1つを共有します。", events: [
                .text("shared", "コネクションプール\n接続5本", .request),
                .together([.link(from: "left", to: "shared", .request), .link(from: "right", to: "shared", .request)]),
                .text("result", "コネクションプール＝データベースへの接続を\nためて使い回す仕組み。別々に作ると、10本になる", .request),
            ]),
            .init(caption: "設定も共有すると、どこからでも変えられます。", events: [
                .text("title", "3,000円の注文の合計を確かめる、2つのテスト"),
                .text("left", "テスト1\n送料無料の場合"), .text("right", "テスト2\n通常（送料500円）"),
                .text("shared", "設定\n送料無料：いいえ"),
                .together([.link(from: "left", to: "shared", .note, label: "書き換える"), .text("shared", "設定\n送料無料：はい", .note)]),
                .text("left", "テスト1：成功\n合計3,000円", .response),
            ], startsNewPage: true),
            .init(caption: "前のテストの変更が、次のテストに残ります。", events: [
                .together([.link(from: "shared", to: "right", .failure, label: "読む"), .text("right", "テスト2：失敗\n合計3,000円", .failure)]),
                .text("result", "3,500円になるはずのテストが、失敗する\nテスト2だけを動かすと、成功する", .failure),
            ]),
            .init(caption: "設定をテストごとに作って渡せば、互いに影響しません。", events: [
                .text("title", "3,000円の注文の合計を確かめる、2つのテスト"),
                .text("left", "テスト1\n送料無料の場合"), .text("right", "テスト2\n通常（送料500円）"),
                .together([.text("ownLeft", "設定\n送料無料：はい", .request), .text("ownRight", "設定\n送料無料：いいえ", .request)]),
                .together([.link(from: "ownLeft", to: "left", .response, label: "渡す"), .text("left", "テスト1：成功\n合計3,000円", .response)]),
                .together([.link(from: "ownRight", to: "right", .response, label: "渡す"), .text("right", "テスト2：成功\n合計3,500円", .response)]),
                .text("result", "どの順に動かしても、結果は同じ", .response),
            ], startsNewPage: true),
        ]
    )

    private static let processes: RegionDiagram = {
        let others = 1 ... 3
        return RegionDiagram(
            regions: [
                .init(title: "サーバー1", x: 0, width: 1, y: 26, height: 72),
                .init(title: "サーバー2〜10", x: 0, width: 1, y: 108, height: 60, steps: 1 ... 1),
            ],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "title", text: "コネクションプールは、プロセスごとに1つできる", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "servers", text: "", x: 0.02, width: 0.96, y: 134),
                    .init(id: "admin", text: "", x: 0, width: 0.48, y: 142),
                    .init(id: "result", text: "", x: 0, width: 1, y: 178, style: .note, lines: 2),
                ] + (0 ... 3).map {
                    .init(id: "process\($0)", text: "プロセス\($0 + 1)", x: 0.02 + Double($0) * 0.2425, width: 0.2325, y: 50, lines: 2)
                },
                steps: [
                    .init(caption: "1つを共有できるのは、同じプロセスの中だけです。", events: [
                        .text("process0", "プロセス1\n接続5本", .request),
                        .together(others.map { .text("process\($0)", "プロセス\($0 + 1)\n接続5本", .request) }),
                        .text("result", "プロセス＝実行中のプログラム\n1台で、5本 × 4プロセス ＝ 20本", .request),
                    ]),
                    .init(caption: "台数を増やすと、接続の数も増えます。", events: [
                        .text("servers", "20本 × 9台 ＝ 180本", .request),
                        .text("result", "10台で、合わせて200本\nPostgreSQLの上限の初期値（100）を超える", .failure),
                    ]),
                    .init(caption: "値を変えても、ほかのプロセスには届きません。", events: [
                        .text("title", "設定を変えた後の、同じ注文の合計"), .text("admin", "管理画面：送料無料にする"),
                        .together([.link(from: "admin", to: "process0", .response), .text("process0", "プロセス1\n3,000円", .response)]),
                        .together(others.map { .text("process\($0)", "プロセス\($0 + 1)\n3,500円", .failure) }),
                        .text("result", "応答したプロセスによって、金額が変わる\n→ そろえたい値は、データベースに置く", .failure),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let choose: BlockDiagram = {
        func ask(_ from: String, _ to: String, _ label: String? = nil) -> BlockDiagram.Event {
            .together([.link(from: from, to: to, .request, label: label), .mark([to], .request)])
        }
        func answer(_ from: String, _ to: String, _ label: String) -> BlockDiagram.Event {
            .together([.link(from: from, to: to, .response, label: label), .mark([to], .response)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "target", text: "送料は、どの注文も500円", x: 0, width: 1, y: 0),
                .init(id: "count", text: "種類が\n2つ以上ある？", x: 0, width: 0.46, y: 50, lines: 2),
                .init(id: "value", text: "違うのは\n値だけ？", x: 0, width: 0.46, y: 126, lines: 2),
                .init(id: "function", text: "違うのは\n計算1つだけ？", x: 0, width: 0.46, y: 202, lines: 2),
                .init(id: "plain", text: "そのまま書く", x: 0.64, width: 0.36, y: 50, lines: 2),
                .init(id: "table", text: "値を表に書く", x: 0.64, width: 0.36, y: 126, lines: 2),
                .init(id: "pass", text: "関数を渡す", x: 0.64, width: 0.36, y: 202, lines: 2),
                .init(id: "class", text: "クラスに分ける", x: 0, width: 0.46, y: 278, lines: 2),
                .init(id: "reason", text: "", x: 0.5, width: 0.5, y: 278, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "種類が1つなら、そのまま書きます。", events: [
                    ask("target", "count"),
                    answer("count", "plain", "いいえ"),
                    .text("reason", "クラスに分けるより\n短く書ける", .response),
                ]),
                .init(caption: "値が違うだけなら、表で足ります。", events: [
                    .text("target", "送料は、通常500円、速達800円"),
                    ask("target", "count"), ask("count", "value", "はい"),
                    answer("value", "table", "はい"),
                    .text("reason", "種類を足すときは\n表に1行足す", .response),
                ], startsNewPage: true),
                .init(caption: "計算が違うなら、関数を渡します。", events: [
                    .text("target", "通常の送料だけ、5,000円以上なら無料"),
                    ask("target", "count"), ask("count", "value", "はい"), ask("value", "function", "いいえ"),
                    answer("function", "pass", "はい"),
                    .text("reason", "Strategyを\n関数で書く形", .response),
                ], startsNewPage: true),
                .init(caption: "操作がいくつもあれば、クラスに分けます。", events: [
                    .text("target", "決済会社ごとに、支払いと返金が違う"),
                    ask("target", "count"), ask("count", "value", "はい"), ask("value", "function", "いいえ"),
                    answer("function", "class", "いいえ"),
                    .text("reason", "支払いと返金を\n会社ごとにまとめる", .response),
                ], startsNewPage: true),
            ]
        )
    }()
}
