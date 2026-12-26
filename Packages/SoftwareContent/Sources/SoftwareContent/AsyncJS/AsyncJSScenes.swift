import KnowledgeUI
import SwiftUI

/// JavaScriptの非同期処理の記事に差し込むアニメーション。実行の順番と時間は、Node.js 24 と Chrome で動かした結果に合わせている
enum AsyncJSScenes {
    static let all: [KnowledgeScene] = [
        benefit.scene(id: "async-benefit"),
        order.scene(id: "async-order"),
        awaiting.scene(id: "async-await"),
        interleaving.scene(id: "async-interleaving"),
        blocking.scene(id: "async-blocking"),
        blockedServer.scene(id: "async-blocked-server"),
        parallel.scene(id: "async-parallel"),
        limit.scene(id: "async-limit"),
        lostError.scene(id: "async-lost-error"),
        staleResponse.scene(id: "async-stale-response"),
        abort.scene(id: "async-abort"),
    ]

    private static let busy = DiagramTone.note.color
    private static let handled = DiagramTone.response.color
    private static let network = DiagramTone.request.color

    private static let benefit = TimelineDiagram(
        groups: [
            .init(title: "応答が届くまで止まる", lanes: [
                .init(name: "コード", segments: [
                    .init(start: 0, end: 8, label: "送る", color: busy),
                    .init(start: 8, end: 68, label: "何もできない", color: DiagramTone.waiting.color, style: .waiting),
                    .init(start: 68, end: 78, label: "表示", color: busy),
                ]),
                .init(name: "通信", segments: [.init(start: 8, end: 68, label: "応答を待つ", color: network)]),
                .init(name: "クリック", segments: [
                    .init(start: 28, end: 78, label: "待たされる", color: DiagramTone.waiting.color, style: .waiting),
                    .init(start: 78, end: 88, label: "反応", color: handled),
                ]),
            ]),
            .init(title: "待つ間に、ほかの処理を進める", lanes: [
                .init(name: "コード", segments: [
                    .init(start: 0, end: 8, label: "送る", color: busy),
                    .init(start: 28, end: 38, label: "反応", color: handled),
                    .init(start: 68, end: 78, label: "表示", color: busy),
                ]),
                .init(name: "通信", segments: [.init(start: 8, end: 68, label: "応答を待つ", color: network)]),
                .init(name: "クリック", segments: [.init(start: 28, end: 38, label: "すぐ", color: handled)]),
            ]),
        ],
        steps: [
            .init(caption: "コードを動かすスレッドは1つです。応答を待つ間もスレッドを止めると、クリックに反応できません。", group: 0, until: 88, motion: 3),
            .init(caption: "非同期処理では、通信を始めたら、応答を待たずに次へ進みます。空いた時間に、クリックの処理が動きます。", group: 1, until: 50, motion: 2),
            .init(caption: "応答が届いたら、続きのコードを動かします。待つ時間は同じでも、その間に画面が止まりません。", group: 1, until: 88, motion: 2),
        ],
        end: 90,
        axisLabel: "経過時間（模式図）"
    )

    private static let order: EventLoopDiagram = {
        let logA = "log(\"A\")", logB = "log(\"B\")", logC = "log(\"C\")", logD = "log(\"D\")"
        return EventLoopDiagram(
            code: [
                "log(\"A\");",
                "setTimeout(() => log(\"B\"), 0);",
                "Promise.resolve().then(() => log(\"C\"));",
                "log(\"D\");",
            ],
            laneNames: ["実行中", "マイクロタスク", "タスク"],
            steps: [
                .init(caption: "上から順に動き、Aを出力します。setTimeoutは0ミリ秒でも、Bの処理をタスクの待ち行列に入れるだけで、すぐには動かしません。", frames: [
                    .init(line: 0, lanes: [[logA], [], []], output: "A"),
                    .init(line: 1, lanes: [["setTimeout"], [], []]),
                    .init(line: 1, lanes: [["setTimeout"], [], [logB]]),
                ]),
                .init(caption: "Promiseのthenに渡した処理は、マイクロタスクの待ち行列に入ります。先に最後の行が動き、Dを出力します。", frames: [
                    .init(line: 2, lanes: [["then"], [], [logB]]),
                    .init(line: 2, lanes: [["then"], [logC], [logB]]),
                    .init(line: 3, lanes: [[logD], [logC], [logB]], output: "D"),
                ]),
                .init(caption: "動いているコードがなくなると、まずマイクロタスクを、待ち行列が空になるまで動かします。Cが出力されます。", frames: [
                    .init(lanes: [[], [logC], [logB]]),
                    .init(line: 2, lanes: [[logC], [], [logB]], output: "C"),
                ]),
                .init(caption: "次に、タスクを1つ取り出します。先に登録したBが、最後になります。", frames: [
                    .init(lanes: [[], [], [logB]]),
                    .init(line: 1, lanes: [[logB], [], []], output: "B"),
                ]),
            ]
        )
    }()

    private static let awaiting = EventLoopDiagram(
        code: [
            "async function load() {",
            "  log(\"1\");",
            "  const user = await getUser();",
            "  log(\"3\");",
            "}",
            "load();",
            "log(\"2\");",
        ],
        laneNames: ["実行中", "応答を待つ", "マイクロタスク"],
        steps: [
            .init(caption: "loadを呼ぶと、最初のawaitまでは、ふつうの関数と同じように、その場で動きます。", frames: [
                .init(line: 5, lanes: [["load"], [], []]),
                .init(line: 1, lanes: [["log(\"1\")", "load"], [], []], output: "1"),
                .init(line: 2, lanes: [["getUser", "load"], [], []]),
            ]),
            .init(caption: "awaitに来ると、loadはそこで中断し、呼び出した側に戻ります。応答を待たずに次の行が動き、2を出力します。", frames: [
                .init(line: 2, lanes: [[], ["load"], []]),
                .init(line: 6, lanes: [["log(\"2\")"], ["load"], []], output: "2"),
            ]),
            .init(caption: "応答が届くと、loadの続きがマイクロタスクの待ち行列に入ります。ほかに動いているコードがなければ、続きが動きます。", frames: [
                .init(lanes: [[], ["load"], []]),
                .init(lanes: [[], [], ["load"]]),
                .init(line: 3, lanes: [["load"], [], []], output: "3"),
            ]),
        ]
    )

    private static let interleaving = SequenceDiagram(
        participants: ["1回目の送信", "sending", "2回目の送信"],
        steps: [
            .init(caption: "送信中かどうかをsendingで確かめます。1回目の送信が在庫の確認をawaitで待つ間に、2回目の送信も動き、同じくfalseを見ます。", events: [
                .message(from: 1, to: 0, "false", tone: .response),
                .note(at: 0, "在庫の確認をawait", tone: .waiting),
                .message(from: 1, to: 2, "false", tone: .response),
                .note(at: 2, "在庫の確認をawait", tone: .waiting),
            ]),
            .init(caption: "どちらも送信に進み、注文が2件になります。awaitの前に確かめたことは、awaitの後では変わっていることがあります。", events: [
                .message(from: 0, to: 1, "trueにする", tone: .failure),
                .message(from: 2, to: 1, "trueにする", tone: .failure),
                .note(at: 1, "注文が2件", tone: .failure),
            ]),
            .init(caption: "確かめた直後、awaitより前にtrueにします。その間には割り込まれないため、2回目の送信は必ずtrueを見て、やめられます。", events: [
                .message(from: 1, to: 0, "false", tone: .response),
                .message(from: 0, to: 1, "すぐにtrueにする", tone: .request),
                .note(at: 0, "在庫の確認をawait", tone: .waiting),
                .message(from: 1, to: 2, "true", tone: .response),
                .note(at: 2, "送信しない", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let blocking: TimelineDiagram = {
        func waiting(until end: Double) -> TimelineDiagram.Segment {
            .init(start: 100, end: end, label: "待たされる", color: DiagramTone.waiting.color, style: .waiting)
        }
        func chunks(_ range: Range<Int>, width: Double) -> [TimelineDiagram.Segment] {
            range.map { .init(start: Double($0) * width, end: Double($0 + 1) * width, color: busy) }
        }
        return TimelineDiagram(
            groups: [
                .init(title: "続けて計算する", lanes: [
                    .init(name: "コード", segments: [.init(start: 0, end: 1000, label: "計算", color: busy)]),
                    .init(name: "クリック", segments: [waiting(until: 1000), .init(start: 1000, end: 1060, color: handled)]),
                ], result: "反応まで約900ミリ秒"),
                .init(title: "await null で区切る", lanes: [
                    .init(name: "コード", segments: chunks(0 ..< 20, width: 50)),
                    .init(name: "クリック", segments: [waiting(until: 1000), .init(start: 1000, end: 1060, color: handled)]),
                ], result: "反応まで約900ミリ秒"),
                .init(title: "setTimeout で区切る", lanes: [
                    .init(name: "コード", segments: chunks(0 ..< 20, width: 53)),
                    .init(name: "クリック", segments: [
                        .init(start: 100, end: 150, color: DiagramTone.waiting.color, style: .waiting),
                        .init(start: 150, end: 210, color: handled),
                    ]),
                ], result: "反応まで約50ミリ秒"),
            ],
            steps: [
                .init(caption: "1秒の計算を始めて、100ミリ秒後にボタンを押しました。計算が終わるまで、クリックの処理も画面の更新も動きません。", group: 0, until: 1060, motion: 3),
                .init(caption: "awaitで細かく区切っても、変わりません。続きはマイクロタスクに入り、クリックなどのタスクより先に動くためです。", group: 1, until: 1060, motion: 3),
                .init(caption: "setTimeoutで区切ると、続きもタスクになります。間に、クリックの処理と画面の更新が入ります。", group: 2, until: 1060, motion: 3),
            ],
            end: 1070,
            axisLabel: "経過時間（Chromeで測った例）"
        )
    }()

    private static let blockedServer = TimelineDiagram(
        groups: [
            .init(title: "pbkdf2Sync で計算する", lanes: [
                .init(name: "重い処理", segments: [.init(start: 0, end: 220, label: "同じスレッドで計算", color: busy)]),
                .init(name: "軽い処理", segments: [
                    .init(start: 20, end: 220, label: "待たされる", color: DiagramTone.waiting.color, style: .waiting),
                    .init(start: 220, end: 232, color: handled),
                ]),
            ], result: "軽い処理は約200ミリ秒"),
            .init(title: "pbkdf2 で別のスレッドに任せる", lanes: [
                .init(name: "重い処理", segments: [.init(start: 0, end: 220, label: "別のスレッドで計算", color: network)]),
                .init(name: "軽い処理", segments: [.init(start: 20, end: 32, color: handled)]),
            ], result: "軽い処理は約2ミリ秒"),
        ],
        steps: [
            .init(caption: "パスワードのハッシュのような重い計算を、名前がSyncで終わる関数で行います。後から届いた軽いリクエストは、終わるまで待たされます。", group: 0, until: 232, motion: 3),
            .init(caption: "同じ計算を非同期の関数で行うと、Node.jsが別のスレッドで計算します。その間に、軽いリクエストの応答を返せます。", group: 1, until: 232, motion: 3),
        ],
        end: 235,
        axisLabel: "経過時間（Node.jsで測った例）"
    )

    private static let parallel = TimelineDiagram(
        groups: [
            .init(title: "1つずつ await する", lanes: [
                .init(name: "ユーザー", segments: [.init(start: 0, end: 300, label: "300", color: network)]),
                .init(name: "注文", segments: [.init(start: 300, end: 500, label: "200", color: network)]),
                .init(name: "お知らせ", segments: [.init(start: 500, end: 600, label: "100", color: network)]),
            ], result: "600ミリ秒"),
            .init(title: "Promise.all でまとめて待つ", lanes: [
                .init(name: "ユーザー", segments: [.init(start: 0, end: 300, label: "300", color: network)]),
                .init(name: "注文", segments: [.init(start: 0, end: 200, label: "200", color: network)]),
                .init(name: "お知らせ", segments: [.init(start: 0, end: 100, label: "100", color: network)]),
            ], result: "300ミリ秒"),
        ],
        steps: [
            .init(caption: "1つずつawaitすると、前の応答が届いてから、次のリクエストを送ります。かかる時間は合計になります。", group: 0, until: 600, motion: 3),
            .init(caption: "3つとも先に送り、まとめて待つと、いちばん遅い応答の時間で済みます。結果は、渡した順に並びます。", group: 1, until: 300, motion: 2),
            .init(caption: "まとめられるのは、互いの結果を使わない通信だけです。注文の番号で明細を取るときは、順にawaitします。", group: 1, until: 600, motion: 1),
        ],
        end: 610,
        axisLabel: "経過時間"
    )

    private static let limit: TimelineDiagram = {
        func bar(_ number: Int, _ start: Double, _ end: Double) -> TimelineDiagram.Segment {
            .init(start: start, end: end, label: "\(number)件目", color: network)
        }
        return TimelineDiagram(
            groups: [
                .init(title: "6件を一度に送る", lanes: [
                    .init(name: "1件目", segments: [.init(start: 0, end: 200, color: network)]),
                    .init(name: "2件目", segments: [.init(start: 0, end: 100, color: network)]),
                ] + (3 ... 6).map {
                    .init(name: "\($0)件目", segments: [.init(start: 0, end: 30, color: DiagramTone.failure.color, style: .lost)])
                }, result: "4件が429"),
                .init(title: "同時に2件までにする", lanes: [
                    .init(name: "枠1", segments: [bar(1, 0, 200), bar(4, 200, 300), bar(6, 300, 450)]),
                    .init(name: "枠2", segments: [bar(2, 0, 100), bar(3, 100, 250), bar(5, 250, 350)]),
                ], result: "6件とも成功"),
            ],
            steps: [
                .init(caption: "同時に2件まで受け付けるサーバーに、6件を一度に送りました。残りの4件は、429（リクエストが多すぎる）で断られます。", group: 0, until: 200, motion: 2),
                .init(caption: "枠を2つ用意し、1件終わるたびに次を取り出します。同時に送る数は2を超えず、6件とも成功します。", group: 1, until: 450, motion: 4),
            ],
            end: 460,
            axisLabel: "経過時間"
        )
    }()

    private static let lostError = SequenceDiagram(
        participants: ["onClick()", "save()", "実行環境"],
        steps: [
            .init(caption: "awaitを付けずにsaveを呼びます。保存の結果を待たずに次の行へ進み、「保存しました」と表示します。", events: [
                .message(from: 0, to: 1, "save()", tone: .request),
                .message(from: 1, to: 0, "Promise", tone: .response),
                .note(at: 0, "「保存しました」", tone: .failure),
            ]),
            .init(caption: "その後で、保存に失敗しました。tryの範囲はもう終わっているため、catchは動きません。受け取る側のないエラーになります。", events: [
                .note(at: 1, "保存に失敗", tone: .failure),
                .message(from: 1, to: 2, "受け取り手なし", tone: .failure),
                .note(at: 2, "ブラウザ：コンソールに出る\nNode.js：プロセスが終わる", tone: .failure),
            ]),
            .init(caption: "awaitを付けると、結果が出るまでtryの中で待ちます。失敗は例外として届き、catchで「保存できません」と表示できます。", events: [
                .message(from: 0, to: 1, "await save()", tone: .request),
                .note(at: 0, "tryの中で待つ", tone: .waiting),
                .note(at: 1, "保存に失敗", tone: .failure),
                .message(from: 1, to: 0, "例外", tone: .failure),
                .note(at: 0, "catch：「保存できません」", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let staleResponse = SequenceDiagram(
        participants: ["検索画面", "サーバー"],
        steps: [
            .init(caption: "「to」と入力した時点で検索し、続けて「tokyo」でも検索します。リクエストは、入力した順に送られます。", events: [
                .message(from: 0, to: 1, "/search?q=to", tone: .request),
                .message(from: 0, to: 1, "/search?q=tokyo", tone: .request),
            ]),
            .init(caption: "応答が届く順は、送った順と同じとは限りません。先に「tokyo」の結果が届き、正しく表示されます。", events: [
                .message(from: 1, to: 0, "tokyo の結果", tone: .response),
                .note(at: 0, "表示：tokyo", tone: .response),
            ]),
            .init(caption: "遅れて「to」の結果が届き、表示を上書きします。入力欄は「tokyo」なのに、結果は「to」のものになります。", events: [
                .message(from: 1, to: 0, "to の結果", tone: .failure),
                .note(at: 0, "表示：to", tone: .failure),
            ]),
        ]
    )

    private static let abort = SequenceDiagram(
        participants: ["検索画面", "サーバー"],
        steps: [
            .init(caption: "次の検索を始めるときに、前の検索をabortで取り消します。前のfetchは、AbortErrorというエラーで終わります。", events: [
                .message(from: 0, to: 1, "/search?q=to", tone: .request),
                .note(at: 0, "abort()：to を取り消す"),
                .message(from: 0, to: 1, "/search?q=tokyo", tone: .request),
            ]),
            .init(caption: "「tokyo」の結果だけが届きます。古い結果で上書きされることはありません。", events: [
                .message(from: 1, to: 0, "tokyo の結果", tone: .response),
                .note(at: 0, "表示：tokyo", tone: .response),
            ]),
            .init(caption: "取り消しても、サーバーで始まった処理は続くことがあります。保存や決済をなかったことにはできません。", events: [
                .note(at: 1, "to の処理は続く", tone: .waiting),
            ]),
        ]
    )
}
