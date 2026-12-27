import KnowledgeUI
import SwiftUI

/// オブジェクト指向の記事に差し込むアニメーション。在庫、ポイント、請求の値は、同じ形のコードを Python 3.13 で動かした結果に合わせている
enum ObjectOrientedScenes {
    static let all: [KnowledgeScene] = [
        encapsulation.scene(id: "oop-encapsulation"),
        instance.scene(id: "oop-instance"),
        polymorphism.scene(id: "oop-polymorphism"),
        operation.scene(id: "oop-operation"),
        inheritance.scene(id: "oop-inheritance"),
        composition.scene(id: "oop-composition"),
        injection.scene(id: "oop-injection"),
        choose.scene(id: "oop-choose"),
    ]

    private static let encapsulation: RegionDiagram = {
        let callers = ["Webの注文", "電話の注文", "CSVの一括注文"]
        func caller(_ index: Int, _ action: String, _ tone: DiagramTone? = nil) -> BlockDiagram.Event {
            .text("caller\(index)", "\(callers[index])\n\(action)", tone)
        }
        func call(_ to: String) -> [BlockDiagram.Event] {
            callers.indices.map { .link(from: "caller\($0)", to: to, .request) }
        }
        let callerBlocks: [BlockDiagram.Block] = callers.indices.map {
            .init(id: "caller\($0)", text: "", x: 0, width: 0.36, y: 30 + 52 * CGFloat($0), lines: 2)
        }
        return RegionDiagram(
            regions: [.init(title: "傘の在庫（Stock）", x: 0.58, width: 0.42, y: 30, height: 144, steps: 2 ... 3)],
            blocks: BlockDiagram(
                blocks: callerBlocks + [
                    .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "stock", text: "", x: 0.62, width: 0.34, y: 82, lines: 2),
                    .init(id: "sell", text: "", x: 0.62, width: 0.34, y: 55, lines: 3),
                    .init(id: "count", text: "", x: 0.62, width: 0.34, y: 142),
                    .init(id: "result", text: "", x: 0, width: 1, y: 184, style: .note, lines: 2),
                ],
                steps: [
                    .init(caption: "変更の依頼が来ると、3か所とも直すことになります。", events: [
                        .text("title", "在庫を減らすコードが、3か所にある"),
                        caller(0, "在庫 − 注文数"), caller(1, "在庫 − 注文数"), caller(2, "在庫 − 注文数"),
                        .text("stock", "傘の在庫\n10個"),
                        .together(call("stock")),
                        .text("result", "それぞれが、傘の在庫を直接書き換える"),
                    ], startsNewPage: true),
                    .init(caption: "1か所でも直し忘れると、在庫を超える注文が通ります。", events: [
                        .text("title", "依頼：在庫より多くは売れないようにする"),
                        .together([caller(0, "確かめて減らす", .response), caller(1, "確かめて減らす", .response)]),
                        caller(2, "直し忘れた", .failure),
                        .together([
                            .link(from: "caller2", to: "stock", .failure, label: "12個"),
                            .text("stock", "傘の在庫\n−2個", .failure),
                        ]),
                        .text("result", "直し忘れた所から12個売れて\n在庫がマイナスになる", .failure),
                    ]),
                    .init(caption: "在庫を書き換えるコードが、1か所になります。", events: [
                        .text("title", "在庫の数と、減らす操作をまとめる"),
                        caller(0, "sellを呼ぶ"), caller(1, "sellを呼ぶ"), caller(2, "sellを呼ぶ"),
                        .text("sell", "sell（売る）\n在庫 − 注文数"), .text("count", "在庫 10個"),
                        .together(call("sell") + [.mark(["sell"], .request)]),
                        .together([.link(from: "sell", to: "count", .request), .mark(["count"], .request)]),
                        .text("result", "Stockクラス＝在庫の数と操作をまとめた型\n数を書き換えるのは、sellだけにする", .request),
                    ], startsNewPage: true),
                    .init(caption: "どの注文も、同じ確認を通ります。", events: [
                        .text("title", "依頼：在庫より多くは売れないようにする"),
                        .text("sell", "sell（売る）\n確かめて\n減らす", .response),
                        .link(from: "caller2", to: "sell", .request, label: "12個"),
                        .together([
                            .link(from: "sell", to: "count", .failure, isBlocked: true),
                            .text("count", "10個のまま", .response),
                        ]),
                        .text("result", "直すのは、sellの1か所\nどこから呼んでも、在庫より多い注文を断る", .response),
                    ]),
                ]
            )
        )
    }()

    private static let instance = RegionDiagram(
        regions: [.init(title: "Stockクラス", x: 0, width: 1, y: 30, height: 56)],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "クラスに、持つ値と操作を書く", x: 0, width: 1, y: 0, style: .label),
                .init(id: "value", text: "持つ値：在庫の数", x: 0.02, width: 0.46, y: 54),
                .init(id: "sell", text: "操作：sell（売る）", x: 0.52, width: 0.46, y: 54),
                // クラスの枠の下端から矢印を出すための、見えない四角
                .init(id: "umbrellaStart", text: " ", x: 0, width: 0.46, y: 60, style: .label),
                .init(id: "bookStart", text: " ", x: 0.54, width: 0.46, y: 60, style: .label),
                .init(id: "umbrella", text: "", x: 0, width: 0.46, y: 138, lines: 2),
                .init(id: "book", text: "", x: 0.54, width: 0.46, y: 138, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 188, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "クラスには、どんな値を持ち、どう操作できるかを書きます。", events: [
                    .mark(["value"], .request),
                    .mark(["sell"], .request),
                    .text("result", "クラス＝持つ値と操作を書いた型\nまだ、どの商品の在庫も入っていない", .request),
                ]),
                .init(caption: "インスタンスは、必要な数だけ作れます。", events: [
                    .text("title", "クラスから、商品ごとの在庫を作る"),
                    .text("result", "インスタンス＝クラスから作った、1つ1つのデータ\n（オブジェクトとも呼ぶ）", .response),
                    .together([
                        .link(from: "umbrellaStart", to: "umbrella", .response, label: "Stock(10)"),
                        .text("umbrella", "傘の在庫\n10個", .response),
                    ]),
                    .together([
                        .link(from: "bookStart", to: "book", .response, label: "Stock(3)"),
                        .text("book", "本の在庫\n3個", .response),
                    ]),
                ]),
                .init(caption: "傘を売っても、本の在庫は変わりません。", events: [
                    .text("title", "傘を1個売る"),
                    .together([
                        .link(from: "sell", to: "umbrella", .note, label: "sell(1)"),
                        .text("umbrella", "傘の在庫\n9個", .note),
                    ]),
                    .text("book", "本の在庫\n3個のまま", .waiting),
                    .text("result", "操作は、クラスに書いた1つを共有する\n値は、インスタンスが別々に持つ"),
                ]),
            ]
        )
    )

    private static let paymentNames = ["カード", "コンビニ", "後払い"]
    private static let paymentClasses = ["Card（カード）", "Convenience（コンビニ）", "Deferred（後払い）"]
    private static let paymentFees = ["0円", "200円", "300円"]
    private static let paymentDues = ["当日", "3日後", "30日後"]

    private static let polymorphism: RegionDiagram = {
        let indices = 0 ..< 3
        let classRegions: [RegionDiagram.Region] = indices.map { index in
            .init(
                title: paymentClasses[index], x: 0.36, width: 0.64, y: 30 + 60 * CGFloat(index), height: 54,
                steps: index == 2 ? 3 ... 3 : 2 ... 3, tones: index == 2 ? [3: .response] : [:]
            )
        }
        let branchBlocks: [BlockDiagram.Block] = indices.flatMap { index -> [BlockDiagram.Block] in
            let y = 54 + 46 * CGFloat(index)
            return [
                .init(id: "ifFee\(index)", text: "", x: 0.02, width: 0.45, y: y, lines: 2),
                .init(id: "ifDue\(index)", text: "", x: 0.53, width: 0.45, y: y, lines: 2),
            ]
        }
        let classBlocks: [BlockDiagram.Block] = indices.flatMap { index -> [BlockDiagram.Block] in
            let y = 54 + 60 * CGFloat(index)
            return [
                .init(id: "fee\(index)", text: "", x: 0.38, width: 0.29, y: y),
                .init(id: "due\(index)", text: "", x: 0.69, width: 0.29, y: y),
            ]
        }
        func branch(_ index: Int, _ tone: DiagramTone? = nil) -> [BlockDiagram.Event] {
            [
                .text("ifFee\(index)", "\(paymentNames[index])なら\n\(paymentFees[index])", tone),
                .text("ifDue\(index)", "\(paymentNames[index])なら\n\(paymentDues[index])", tone),
            ]
        }
        func method(_ index: Int, _ tone: DiagramTone? = nil) -> [BlockDiagram.Event] {
            [
                .text("fee\(index)", "手数料 \(paymentFees[index])", tone),
                .text("due\(index)", "期限 \(paymentDues[index])", tone),
            ]
        }
        let branchPage: [BlockDiagram.Event] = [.text("title", "支払い方法の種類を、ifで分ける")] + branch(0) + branch(1)
        let classPage: [BlockDiagram.Event] = [
            .text("title", "支払い方法ごとに、クラスを作る"), .text("caller", "注文画面\n確認メール"),
        ] + method(0) + method(1)
        return RegionDiagram(
            regions: [
                .init(title: "注文画面：手数料を足す", x: 0, width: 0.49, y: 30, height: 162, steps: 0 ... 1),
                .init(title: "確認メール：期限を書く", x: 0.51, width: 0.49, y: 30, height: 162, steps: 0 ... 1),
            ] + classRegions,
            blocks: BlockDiagram(
                blocks: branchBlocks + classBlocks + [
                    .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "caller", text: "", x: 0, width: 0.25, y: 97, lines: 2),
                    .init(id: "result", text: "", x: 0, width: 1, y: 214, style: .note, lines: 2),
                ],
                steps: [
                    .init(caption: "支払い方法を分けるifが、2つの処理にあります。", events: branchPage + [
                        .mark(["ifFee0", "ifDue0"], .request),
                        .mark(["ifFee1", "ifDue1"], .request),
                        .text("result", "どちらの処理も、種類を確かめてから値を決める"),
                    ], startsNewPage: true),
                    .init(caption: "1種類足すだけで、両方を直すことになります。", events: [
                        .text("title", "依頼：後払いを足す"),
                        branch(2, .response)[0],
                        .text("ifDue2", "後払いの分岐を\n書き忘れた", .failure),
                        .text("result", "種類で分けた所を、すべて探して直す\n1つ忘れると、期限を誤るか、エラーになる", .failure),
                    ]),
                    .init(caption: "種類ごとの違いは、クラスの中に書きます。", events: classPage + [
                        .together([.link(from: "caller", to: "fee0", .request), .mark(["fee0", "due0"], .request)]),
                        .together([.link(from: "caller", to: "fee1", .request), .mark(["fee1", "due1"], .request)]),
                        .text("result", "どのクラスも、手数料と期限を同じ名前で呼べる\n→ 使う側に、種類を分けるifが要らない", .request),
                    ], startsNewPage: true),
                    .init(caption: "使う側は、そのままで動きます。", events: [
                        .text("title", "依頼：後払いを足す"),
                        .together(method(2, .response)),
                        .link(from: "caller", to: "fee2", .response),
                        .text("result", "足すのは、クラス1つと、それを選ぶ1行\n注文画面と確認メールは、直さない", .response),
                    ]),
                ]
            )
        )
    }()

    private static let operation: RegionDiagram = {
        let indices = 0 ..< 3
        let refunds = ["決済の取消", "振り込み", "請求の取消"]
        let functions = ["手数料の関数", "期限の関数", "返金の関数"]
        let classRegions: [RegionDiagram.Region] = indices.map {
            .init(title: paymentClasses[$0], x: 0, width: 1, y: 30 + 60 * CGFloat($0), height: 54, steps: 0 ... 0)
        }
        let functionRegions: [RegionDiagram.Region] = indices.map { index in
            .init(
                title: functions[index], x: 0.34 * Double(index), width: 0.32, y: 30, height: 162,
                steps: index == 2 ? 2 ... 2 : 1 ... 2, tones: index == 2 ? [2: .response] : [:]
            )
        }
        let blocks: [BlockDiagram.Block] = indices.flatMap { row in
            indices.flatMap { column -> [BlockDiagram.Block] in
                [
                    .init(id: "class\(row)\(column)", text: "", x: 0.02 + 0.325 * Double(column), width: 0.31, y: 54 + 60 * CGFloat(row)),
                    .init(id: "function\(row)\(column)", text: "", x: 0.015 + 0.34 * Double(column), width: 0.29, y: 54 + 46 * CGFloat(row), lines: 2),
                ]
            }
        }
        let classPage: [BlockDiagram.Event] = indices.flatMap { row -> [BlockDiagram.Event] in
            [.text("class\(row)0", "手数料 \(paymentFees[row])"), .text("class\(row)1", "期限 \(paymentDues[row])")]
        }
        let classRefunds: [BlockDiagram.Event] = indices.map { .text("class\($0)2", "返金 \(refunds[$0])", .note) }
        let functionPage: [BlockDiagram.Event] = indices.flatMap { row -> [BlockDiagram.Event] in
            [
                .text("function\(row)0", "\(paymentNames[row])\n\(paymentFees[row])"),
                .text("function\(row)1", "\(paymentNames[row])\n\(paymentDues[row])"),
            ]
        }
        return RegionDiagram(
            regions: classRegions + functionRegions,
            blocks: BlockDiagram(
                blocks: blocks + [
                    .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "result", text: "", x: 0, width: 1, y: 214, style: .note, lines: 2),
                ],
                steps: [
                    .init(caption: "クラスで分けると、操作は足しにくくなります。", events: [
                        .text("title", "依頼：返金の操作を足す（クラスで分けた場合）"),
                    ] + classPage + classRefunds + [
                        .text("result", "種類の数だけ、クラスを直す"),
                    ], startsNewPage: true),
                    .init(caption: "手数料や期限を、操作ごとの関数で計算します。", events: [
                        .text("title", "依頼：返金の操作を足す（関数で分けた場合）"),
                    ] + functionPage + [
                        .text("result", "関数の中で、支払い方法の種類を分ける", .note),
                    ], startsNewPage: true),
                    .init(caption: "関数で分けてあれば、操作は足しやすくなります。", events: [
                        .together(indices.map { .text("function\($0)2", "\(paymentNames[$0])\n\(refunds[$0])", .response) }),
                        .text("result", "足すのは、返金の関数1つ\nほかの関数は直さない", .response),
                    ]),
                ]
            )
        )
    }()

    private static let addAll = "add_all\nまとめて足す", addAllByAdd = "add_all\naddを繰り返す"
    private static let add = "add\n1つ足す", addWithCheck = "add\n確かめて足す"

    private static let inheritance = RegionDiagram(
        regions: [
            .init(title: "PointOrder（子）", x: 0, width: 0.45, y: 30, height: 128),
            .init(title: "Order（親）", x: 0.55, width: 0.45, y: 30, height: 128),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "3,000円の商品を、add_allで足す", x: 0, width: 1, y: 0, style: .label),
                .init(id: "childAll", text: "add_all\nポイントを付ける", x: 0.02, width: 0.41, y: 54, lines: 2),
                .init(id: "childAdd", text: "add\nポイントを付ける", x: 0.02, width: 0.41, y: 110, lines: 2),
                .init(id: "parentAll", text: addAll, x: 0.57, width: 0.41, y: 54, lines: 2),
                .init(id: "parentAdd", text: add, x: 0.57, width: 0.41, y: 110, lines: 2),
                .init(id: "points", text: "", x: 0, width: 0.45, y: 166),
                .init(id: "result", text: "", x: 0, width: 1, y: 202, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "ポイントは子が付け、商品は親が足します。", events: [
                    .text("result", "継承＝親のクラスの操作を、子が引き継ぐこと\n子は、100円ごとに1ポイントを付ける"),
                    .together([.mark(["childAll"], .request), .text("points", "30ポイント", .response)]),
                    .together([.link(from: "childAll", to: "parentAll", .request), .mark(["parentAll"], .request)]),
                ]),
                .init(caption: "確認を足すために、親だけを直しました。", events: [
                    .text("title", "依頼：商品を足す前に、在庫を確かめる"),
                    .text("parentAdd", addWithCheck, .note),
                    .text("parentAll", addAllByAdd, .note),
                    .text("result", "確認を1か所に書くため、add_allもaddを使う\n子は直していない"),
                ]),
                .init(caption: "直していない子の結果が、変わりました。", events: [
                    .text("title", "もう一度、3,000円の商品を足す"), .text("parentAdd", addWithCheck), .text("parentAll", addAllByAdd),
                    .together([.mark(["childAll"], .request), .text("points", "30ポイント", .response)]),
                    .together([.link(from: "childAll", to: "parentAll", .request), .mark(["parentAll"], .request)]),
                    .together([
                        .link(from: "parentAll", to: "childAdd", .failure),
                        .mark(["childAdd"], .failure), .text("points", "30＋30＝60ポイント", .failure),
                    ]),
                    .text("result", "親が呼ぶaddは、子が書き換えたaddになる\n→ ポイントを2回付ける", .failure),
                ], startsNewPage: true),
            ]
        )
    )

    private static let composition = RegionDiagram(
        regions: [
            .init(title: "PointOrder", x: 0, width: 1, y: 30, height: 188),
            .init(title: "部品：Order", x: 0.53, width: 0.45, y: 48, height: 128, tones: [0: .note]),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "Orderを部品として持ち、3,000円の商品を足す", x: 0, width: 1, y: 0, style: .label),
                .init(id: "outerAll", text: "add_all\nポイントを付ける", x: 0.02, width: 0.41, y: 72, lines: 2),
                .init(id: "partAll", text: addAll, x: 0.55, width: 0.41, y: 72, lines: 2),
                .init(id: "partAdd", text: add, x: 0.55, width: 0.41, y: 128, lines: 2),
                .init(id: "outerAdd", text: "add\nポイントを付ける", x: 0.02, width: 0.41, y: 128, lines: 2),
                .init(id: "points", text: "", x: 0.02, width: 0.41, y: 184),
                .init(id: "result", text: "", x: 0, width: 1, y: 226, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "継承せずに、Orderを中に1つ持ちます。", events: [
                    .text("result", "コンポジション＝ほかのクラスのインスタンスを\n中に持ち、その操作を呼ぶこと"),
                    .together([.mark(["outerAll"], .request), .text("points", "30ポイント", .response)]),
                    .together([.link(from: "outerAll", to: "partAll", .request), .mark(["partAll"], .request)]),
                ]),
                .init(caption: "Orderを同じように直しても、ポイントは変わりません。", events: [
                    .text("title", "依頼：商品を足す前に、在庫を確かめる"),
                    .text("partAdd", addWithCheck, .note),
                    .text("partAll", addAllByAdd, .note),
                    .link(from: "outerAll", to: "partAll", .request),
                    .together([
                        .link(from: "partAll", to: "partAdd", .response),
                        .mark(["partAdd"], .response), .text("points", "30ポイントのまま", .response),
                    ]),
                    .text("outerAdd", "add\n呼ばれない", .waiting),
                    .text("result", "呼ばれるのは、Orderの中のadd\n→ ポイントを付けるのは、1回だけ", .response),
                ]),
            ]
        )
    )

    private static let injection: BlockDiagram = {
        let api = "A社の決済\n（本物）", unused: BlockDiagram.Event = .text("apiA", "A社の決済\n呼ばれない", .waiting)
        let receivingPage: [BlockDiagram.Event] = [.text("slot", "payment\ncharge\n(番号, 金額)"), .text("apiA", api)]
        func pass(_ payment: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .link(from: payment, to: "slot", tone, label: "渡す")
        }
        func call(_ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.link(from: "checkout", to: "slot", tone, label: "呼ぶ"), .mark(["slot"], tone)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "checkout", text: "注文を確定\ncheckout", x: 0, width: 0.21, y: 97, lines: 2),
                .init(id: "slot", text: "", x: 0.32, width: 0.26, y: 90, lines: 3),
                .init(id: "fake", text: "", x: 0.75, width: 0.25, y: 28, lines: 3),
                .init(id: "apiA", text: "", x: 0.75, width: 0.25, y: 97, lines: 2),
                .init(id: "apiB", text: "", x: 0.75, width: 0.25, y: 160, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 214, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "請求を送らずには、注文の処理を試せません。", events: [
                    .text("title", "テスト：処理の中で、決済サービスを直接使う場合"), .text("apiA", api),
                    .together([.link(from: "checkout", to: "apiA", .failure, label: "3,000円を請求"), .mark(["apiA"], .failure)]),
                    .text("result", "テストのたびに、外部のサービスへ請求を送る\n（接続先が本番なら、本当に請求される）", .failure),
                ], startsNewPage: true),
                .init(caption: "何を使うかは、渡す側が決めます。", events: [
                    .text("title", "本番：決済サービスを、引数のpaymentで受け取る"),
                ] + receivingPage + [
                    pass("apiA", .request),
                    call(.request),
                    .mark(["apiA"], .request),
                    .text("result", "インターフェース＝操作の名前と引数の決まり\ncheckoutが知るのは、charge（請求）の決まりだけ", .request),
                ], startsNewPage: true),
                .init(caption: "請求を送らずに、注文の処理を確かめられます。", events: [
                    .text("title", "テスト：記録するだけの偽物を渡す"),
                ] + receivingPage + [
                    .together([pass("fake", .response), .text("fake", "記録する偽物", .response)]),
                    call(.response),
                    .together([.text("fake", "記録する偽物\n1001番\n3,000円", .response), unused]),
                    .text("result", "番号と金額を正しく渡したかを、記録で確かめる", .response),
                ], startsNewPage: true),
                .init(caption: "決済サービスを変えても、注文の処理は同じです。", events: [
                    .text("title", "依頼：決済サービスを、B社に変える"),
                ] + receivingPage + [
                    .together([pass("apiB", .response), .text("apiB", "B社の決済\n（本物）", .response), unused]),
                    call(.response),
                    .text("result", "B社用のクラスを足し、渡す所の1行を変える\ncheckoutは直さない", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let choose: BlockDiagram = {
        func answer(_ from: String, _ to: String, _ label: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.link(from: from, to: to, tone, label: label), .mark([to], tone)])
        }
        let start: BlockDiagram.Event = .together([.link(from: "target", to: "first", .request), .mark(["target", "first"], .request)])
        return BlockDiagram(
            blocks: [
                .init(id: "target", text: "傘の在庫（マイナスにしない）", x: 0, width: 1, y: 0),
                .init(id: "first", text: "操作で変わる値に\n守りたい決まりがある？", x: 0, width: 0.52, y: 60, lines: 2),
                .init(id: "second", text: "種類ごとに処理が違い\nその種類が増える？", x: 0, width: 0.52, y: 140, lines: 2),
                .init(id: "guarded", text: "値と操作を\nまとめたクラス", x: 0.68, width: 0.32, y: 60, lines: 2),
                .init(id: "kinds", text: "種類ごとの\nクラス", x: 0.68, width: 0.32, y: 140, lines: 2),
                .init(id: "plain", text: "関数とデータ", x: 0.08, width: 0.36, y: 227),
                .init(id: "reason", text: "", x: 0.52, width: 0.48, y: 220, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "守りたい決まりがあれば、クラスにします。", events: [
                    start,
                    answer("first", "guarded", "はい", .response),
                    .text("reason", "確認を通らずに\n変えられない形にする", .response),
                ]),
                .init(caption: "種類が増えるなら、呼び方をそろえます。", events: [
                    .text("target", "支払い方法（カード、コンビニ、後払い）"),
                    start,
                    answer("first", "second", "いいえ", .request),
                    answer("second", "kinds", "はい", .response),
                    .text("reason", "使う側を直さずに\n種類を足せる", .response),
                ], startsNewPage: true),
                .init(caption: "どちらにも当てはまらなければ、クラスは要りません。", events: [
                    .text("target", "税込みの計算（3,000円 → 3,300円）"),
                    start,
                    answer("first", "second", "いいえ", .request),
                    answer("second", "plain", "いいえ", .response),
                    .text("reason", "覚えておく値も\n種類の違いもない", .response),
                ], startsNewPage: true),
            ]
        )
    }()
}
