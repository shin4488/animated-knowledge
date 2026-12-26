import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// JavaScriptの非同期処理の記事に差し込むアニメーション。実行の順番と時間は、Node.js 24 と Chrome で動かした結果に合わせている
enum AsyncJSScenes {
    static let all: [KnowledgeScene] = [
        benefit.scene(id: "async-benefit"),
        order.scene(id: "async-order"),
        awaiting.scene(id: "async-await"),
        interleaving.scene(id: "async-interleaving"),
        blocking,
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

    private static let benefit: TimelineDiagram = {
        let push = TimelineDiagram.Segment(start: 16, end: 28, label: "押す", color: .primary, style: .text)
        return TimelineDiagram(
            groups: [
                .init(title: "1つのスレッドを、止めて待つ", lanes: [
                    .init(name: "スレッド", segments: [
                        .init(start: 0, end: 8, label: "送る", color: busy),
                        .init(start: 8, end: 68, label: "応答が届くまで止まる", color: DiagramTone.waiting.color, style: .waiting),
                        .init(start: 68, end: 78, label: "表示", color: busy),
                        .init(start: 78, end: 88, label: "反応", color: handled),
                    ]),
                    .init(name: "通信", segments: [.init(start: 8, end: 68, label: "サーバーの応答を待つ", color: network)]),
                    .init(name: "クリック", segments: [
                        push,
                        .init(start: 28, end: 78, label: "スレッドが空くまで待つ", color: DiagramTone.waiting.color, style: .waiting),
                        .init(start: 78, end: 88, label: "反応", color: handled),
                    ]),
                ], result: "クリックの反応が遅れる"),
                .init(title: "1つのスレッドを、空けて待つ", lanes: [
                    .init(name: "スレッド", segments: [
                        .init(start: 0, end: 8, label: "送る", color: busy),
                        .init(start: 8, end: 28, label: "空き", color: DiagramTone.waiting.color, style: .text),
                        .init(start: 28, end: 38, label: "反応", color: handled),
                        .init(start: 38, end: 68, label: "空き", color: DiagramTone.waiting.color, style: .text),
                        .init(start: 68, end: 78, label: "表示", color: busy),
                    ]),
                    .init(name: "通信", segments: [.init(start: 8, end: 68, label: "サーバーの応答を待つ", color: network)]),
                    .init(name: "クリック", segments: [
                        push,
                        .init(start: 28, end: 38, label: "反応", color: handled),
                        .init(start: 38, end: 66, label: "待たされない", color: handled, style: .text),
                    ]),
                ], result: "すぐに反応する"),
            ],
            steps: [
                .init(caption: "応答を待つ間、ほかのことが何もできません。", group: 0, until: 88),
                .init(caption: "非同期処理では、待つ間に別の処理が動きます。", group: 1, until: 67),
                .init(caption: "応答が届いたら、続きを動かします。", group: 1, until: 88),
            ],
            end: 90,
            axisLabel: "経過時間（模式図）"
        )
    }()

    private static let order: EventLoopDiagram = {
        let logA = "log(\"A\")", logB = "log(\"B\")", logC = "log(\"C\")", logD = "log(\"D\")"
        return EventLoopDiagram(
            code: [
                "log(\"A\");",
                "setTimeout(() => log(\"B\"), 0);",
                "Promise.resolve().then(() => log(\"C\"));",
                "log(\"D\");",
            ],
            laneNames: ["実行中\n1つずつ動く", "マイクロタスク\n先に動く待ち行列", "タスク\n後で動く待ち行列"],
            steps: [
                .init(caption: "0ミリ秒でも、すぐには動きません。", frames: [
                    .init(line: 0, lanes: [[logA], [], []], output: "A", note: "上の行から順に動かす"),
                    .init(line: 1, lanes: [["setTimeout"], [], []], note: "0ミリ秒後に動かす処理を渡す"),
                    .init(line: 1, lanes: [["setTimeout"], [], [logB]], note: "Bの処理は、タスクの待ち行列に入るだけ\nまだ動かない", tone: .note),
                ]),
                .init(caption: "待ち行列より先に、残りの行が動きます。", frames: [
                    .init(line: 2, lanes: [["then"], [], [logB]], note: "結果が出た後に動かす処理を渡す"),
                    .init(line: 2, lanes: [["then"], [logC], [logB]], note: "Cの処理は、マイクロタスクの待ち行列に入る\nまだ動かない", tone: .note),
                    .init(line: 3, lanes: [[logD], [logC], [logB]], output: "D", note: "最後の行まで動かす"),
                ]),
                .init(caption: "動くコードがなくなると、待ち行列に進みます。", frames: [
                    .init(lanes: [[], [logC], [logB]], note: "動いているコードがなくなった\n→ 待ち行列から取り出す", tone: .waiting),
                    .init(line: 2, lanes: [[logC], [], [logB]], output: "C", note: "先に、マイクロタスクを\n空になるまで動かす"),
                ]),
                .init(caption: "マイクロタスクの後で、タスクが動きます。", frames: [
                    .init(lanes: [[], [], [logB]], note: "マイクロタスクが空になった", tone: .waiting),
                    .init(line: 1, lanes: [[logB], [], []], output: "B", note: "タスクを1つ動かす\n先に渡したBが、Cより後になった"),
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
        laneNames: ["実行中\n上が今の関数", "中断中\n応答を待つ", "マイクロタスク\n続きの待ち行列"],
        steps: [
            .init(caption: "最初のawaitまでは、ふつうの関数と同じです。", frames: [
                .init(line: 5, lanes: [["load"], [], []], note: "loadを呼ぶ"),
                .init(line: 1, lanes: [["log(\"1\")", "load"], [], []], output: "1", note: "その場で、loadの中を動かす"),
                .init(line: 2, lanes: [["getUser", "load"], [], []], note: "サーバーにユーザーを問い合わせる"),
            ]),
            .init(caption: "awaitで、loadだけが中断します。", frames: [
                .init(line: 2, lanes: [[], ["load"], []], note: "応答が届くまで、loadを中断する\n呼び出した側に戻る", tone: .waiting),
                .init(line: 6, lanes: [["log(\"2\")"], ["load"], []], output: "2", note: "応答を待たずに、次の行が動く"),
            ]),
            .init(caption: "応答が届くと、続きから動きます。", frames: [
                .init(lanes: [[], [], ["load"]], note: "応答が届いた\n→ loadの続きが、待ち行列に入る", tone: .response),
                .init(line: 3, lanes: [["log(\"3\")", "load"], [], []], output: "3", note: "ほかに動いているコードがないので\nawaitの続きから動く"),
            ]),
        ]
    )

    private static let interleaving = SequenceDiagram(
        participants: ["送信1回目\nボタンを押す", "sending\n送信中かの変数", "送信2回目\n続けて押す"],
        steps: [
            .init(caption: "1回目が待つ間に、2回目が動きます。", events: [
                .marker("awaitの後で、trueにする場合"),
                .message(from: 1, to: 0, "false", detail: "送信中ではない", tone: .response),
                .note(at: 0, "在庫の確認をawait\n→ ここで中断", tone: .waiting),
                .message(from: 1, to: 2, "false", detail: "まだfalseのまま", tone: .failure),
                .note(at: 2, "在庫の確認をawait", tone: .waiting),
            ]),
            .init(caption: "どちらも、送信に進んでしまいます。", events: [
                .message(from: 0, to: 1, "trueにする", tone: .failure),
                .message(from: 2, to: 1, "trueにする", tone: .failure),
                .note(at: 1, "変えるのが遅く、2回とも送信\n→ 注文が2件になる", tone: .failure),
            ]),
            .init(caption: "awaitまでの間には、割り込まれません。", events: [
                .marker("awaitの前に、trueにする場合"),
                .message(from: 1, to: 0, "false", detail: "送信中ではない", tone: .response),
                .message(from: 0, to: 1, "trueにする", detail: "確かめた直後", tone: .request),
                .note(at: 0, "在庫の確認をawait\n→ ここで中断", tone: .waiting),
                .message(from: 1, to: 2, "true", detail: "もう送信中", tone: .response),
                .note(at: 2, "送信をやめる", tone: .response),
                .note(at: 0, "続きを動かして送信\n→ 注文は1件", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let blocking: KnowledgeScene = {
        let end = 1090.0
        func reaction(at start: Double) -> TimelineDiagram.Segment {
            .init(start: start, end: start + 80, label: "反応", color: handled)
        }
        func click(waiting: TimelineDiagram.Segment..., handledAt start: Double, after: String? = nil) -> TimelineDiagram.Lane {
            let push = TimelineDiagram.Segment(start: 0, end: 100, label: "押す", color: .primary, style: .text)
            return .init(name: "クリック", segments: [push] + waiting + [reaction(at: start)] + (after.map {
                [.init(start: start + 80, end: 1070, label: $0, color: DiagramTone.response.color, style: .text)]
            } ?? []))
        }
        func waiting(_ label: String, until end: Double) -> TimelineDiagram.Segment {
            .init(start: 100, end: end, label: label, color: DiagramTone.waiting.color, style: .waiting)
        }
        func chunks(_ count: Int, from start: Double, to end: Double) -> [TimelineDiagram.Segment] {
            let width = (end - start) / Double(count)
            return (0 ..< count).map { .init(start: start + Double($0) * width, end: start + Double($0 + 1) * width, color: busy) }
        }
        return TimelineDiagram(
            groups: [
                .init(title: "続けて計算する", lanes: [
                    .init(name: "スレッド", segments: [.init(start: 0, end: 1000, label: "1秒の計算", color: busy), reaction(at: 1000)]),
                    click(waiting: waiting("計算が終わるまで、画面も止まる", until: 1000), handledAt: 1000),
                ], result: "反応まで約900ミリ秒"),
                .init(title: "await null で区切る", lanes: [
                    .init(name: "スレッド", segments: chunks(20, from: 0, to: 1000) + [reaction(at: 1000)]),
                    click(waiting: waiting("続きはマイクロタスクで、先に動く", until: 1000), handledAt: 1000),
                ], result: "反応まで約900ミリ秒"),
                .init(title: "setTimeout で区切る", lanes: [
                    .init(name: "スレッド", segments: chunks(3, from: 0, to: 150) + [reaction(at: 150)] + chunks(17, from: 230, to: 1070)),
                    click(waiting: waiting("", until: 150), handledAt: 150, after: "続きもタスクになり、間にクリックが動く"),
                ], result: "反応まで約50ミリ秒"),
            ],
            steps: [
                .init(caption: "計算が終わるまで、クリックに反応しません。", group: 0, until: end),
                .init(caption: "クリックはタスクなので、後になります。", group: 1, until: end),
                .init(caption: "タスクの合間には、画面の更新も入ります。", group: 2, until: end),
            ],
            end: end,
            axisLabel: "経過時間（Chromeで測った例）"
        ).scene(id: "async-blocking", motion: 11)
    }()

    private static let blockedServer = TimelineDiagram(
        groups: [
            .init(title: "pbkdf2Sync：終わるまで戻らない関数", lanes: [
                .init(name: "利用者A", segments: [.init(start: 0, end: 220, label: "パスワードのハッシュを、同じスレッドで計算", color: busy)]),
                .init(name: "利用者B", segments: [
                    .init(start: 20, end: 220, label: "軽い処理も、スレッドが空くまで約200ミリ秒待つ", color: DiagramTone.waiting.color, style: .waiting),
                    .init(start: 220, end: 232, color: handled),
                ]),
            ]),
            .init(title: "pbkdf2：別のスレッドに任せる関数", lanes: [
                .init(name: "利用者A", segments: [.init(start: 0, end: 220, label: "パスワードのハッシュを、別のスレッドで計算", color: network)]),
                .init(name: "利用者B", segments: [
                    .init(start: 20, end: 32, color: handled),
                    .init(start: 32, end: 232, label: "元のスレッドは空いていて、約2ミリ秒で返る", color: handled, style: .text),
                ]),
            ]),
        ],
        steps: [
            .init(caption: "後から届いた軽いリクエストまで、待たされます。", group: 0, until: 232),
            .init(caption: "重い計算の途中でも、軽い応答を返せます。", group: 1, until: 232),
        ],
        end: 235,
        axisLabel: "経過時間（Node.jsのサーバーで測った例）"
    )

    private static let parallel: TimelineDiagram = {
        func waiting(_ start: Double, _ end: Double, _ label: String) -> TimelineDiagram.Segment {
            .init(start: start, end: end, label: label, color: DiagramTone.waiting.color, style: .waiting)
        }
        return TimelineDiagram(
            groups: [
                .init(title: "1つずつ await する", lanes: [
                    .init(name: "ユーザー", segments: [.init(start: 0, end: 300, label: "300ミリ秒", color: network)]),
                    .init(name: "注文", segments: [waiting(0, 300, "前の応答を待つ"), .init(start: 300, end: 500, label: "200ミリ秒", color: network)]),
                    .init(name: "お知らせ", segments: [waiting(0, 500, "前の2つの応答を待つ"), .init(start: 500, end: 600, label: "100", color: network)]),
                ], result: "合計の600ミリ秒かかる"),
                .init(title: "Promise.all でまとめて待つ", lanes: [
                    .init(name: "ユーザー", segments: [.init(start: 0, end: 300, label: "いちばん遅い：300ミリ秒", color: network)]),
                    .init(name: "注文", segments: [.init(start: 0, end: 200, label: "200ミリ秒", color: network), waiting(200, 300, "")]),
                    .init(name: "お知らせ", segments: [.init(start: 0, end: 100, label: "100", color: network), waiting(100, 300, "残りの応答を待つ")]),
                ], result: "300ミリ秒で済む"),
                .init(title: "前の結果を使う通信は、まとめられない", lanes: [
                    .init(name: "注文", segments: [.init(start: 0, end: 200, label: "注文の番号を取る", color: network)]),
                    .init(name: "明細", segments: [waiting(0, 200, "番号を待つ"), .init(start: 200, end: 400, label: "番号で明細を取る", color: network)]),
                ]),
            ],
            steps: [
                .init(caption: "前の応答が届くまで、次を送りません。", group: 0, until: 600),
                .init(caption: "3つを同時に送り、全部がそろうのを待ちます。", group: 1, until: 300),
                .init(caption: "順番が必要な通信は、1つずつawaitします。", group: 2, until: 400),
            ],
            end: 610,
            axisLabel: "経過時間（例）"
        )
    }()

    private static let limit: TimelineDiagram = {
        func bar(_ number: Int, _ start: Double, _ end: Double) -> TimelineDiagram.Segment {
            .init(start: start, end: end, label: "\(number)件目", color: network)
        }
        return TimelineDiagram(
            groups: [
                .init(title: "同時に2件までのサーバーに、6件送る", lanes: [
                    .init(name: "1件目", segments: [.init(start: 0, end: 200, label: "受け付ける", color: network)]),
                    .init(name: "2件目", segments: [.init(start: 0, end: 100, label: "受け付ける", color: network)]),
                ] + (3 ... 6).map {
                    .init(name: "\($0)件目", segments: [
                        .init(start: 0, end: 30, color: DiagramTone.failure.color, style: .lost),
                        .init(
                            start: 30, end: 300, label: $0 == 3 ? "断られる：429（多すぎる）" : "断られる",
                            color: DiagramTone.failure.color, style: .text
                        ),
                    ])
                }, result: "4件が失敗"),
                .init(title: "送る枠を2つにし、空いたら次を送る", lanes: [
                    .init(name: "枠1", segments: [bar(1, 0, 200), bar(4, 200, 300), bar(6, 300, 450)]),
                    .init(name: "枠2", segments: [bar(2, 0, 100), bar(3, 100, 250), bar(5, 250, 350)]),
                ], result: "6件とも成功"),
            ],
            steps: [
                .init(caption: "サーバーの上限を超えた分は、断られます。", group: 0, until: 300),
                .init(caption: "送る側で数を抑えると、断られません。", group: 1, until: 450),
            ],
            end: 460,
            axisLabel: "経過時間"
        )
    }()

    private static let lostError = SequenceDiagram(
        participants: ["onClick()\n保存ボタンの処理", "save()\n保存する関数", "実行環境\nブラウザなど"],
        steps: [
            .init(caption: "awaitがないと、結果を待たずに進みます。", events: [
                .marker("tryの中で、awaitを付けない場合"),
                .message(from: 0, to: 1, "save()", detail: "保存を始める", tone: .request),
                .message(from: 1, to: 0, "Promise", detail: "結果は後で届く", tone: .response),
                .note(at: 0, "待たずに「保存しました」と表示\n→ tryの範囲が終わる", tone: .failure),
            ]),
            .init(caption: "後から起きた失敗を、だれも受け取りません。", events: [
                .note(at: 1, "保存に失敗", tone: .failure),
                .message(from: 1, to: 0, "失敗", detail: "catchに\n届かない", tone: .failure, isLost: true),
                .message(from: 1, to: 2, "受け取り手なし", tone: .failure),
                .note(at: 2, "ブラウザ：コンソールに出る\nNode.js：プロセスが終わる", tone: .failure),
            ]),
            .init(caption: "awaitを付けると、失敗がcatchに届きます。", events: [
                .marker("tryの中で、awaitを付ける場合"),
                .message(from: 0, to: 1, "await save()", detail: "保存を始める", tone: .request),
                .note(at: 0, "tryの中で\n結果を待つ", tone: .waiting),
                .note(at: 1, "保存に失敗", tone: .failure),
                .message(from: 1, to: 0, "例外", detail: "失敗が届く", tone: .failure),
                .note(at: 0, "catchが動く\n→「保存できません」と表示", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let staleResponse = SequenceDiagram(
        participants: ["検索画面\n入力欄と結果", "サーバー"],
        steps: [
            .init(caption: "入力するたびに、検索を送ります。", events: [
                .note(at: 0, "入力欄：to", tone: .request),
                .message(from: 0, to: 1, "/search?q=to", detail: "1番目に送る", tone: .request),
                .note(at: 0, "入力欄：tokyo", tone: .request),
                .message(from: 0, to: 1, "/search?q=tokyo", detail: "2番目に送る", tone: .request),
            ]),
            .init(caption: "後から送った検索の結果が、先に届きました。", events: [
                .message(from: 1, to: 0, "tokyo の結果", detail: "2番目の結果が、先に届く", tone: .response),
                .note(at: 0, "表示：tokyo の結果", tone: .response),
            ]),
            .init(caption: "遅れて届いた古い結果が、上書きします。", events: [
                .message(from: 1, to: 0, "to の結果", detail: "1番目の結果が、遅れて届く", tone: .failure),
                .note(at: 0, "表示：to の結果\n入力欄はtokyoなのに、合わない", tone: .failure),
            ]),
        ]
    )

    private static let abort = SequenceDiagram(
        participants: ["検索画面\n入力欄と結果", "サーバー"],
        steps: [
            .init(caption: "次の検索の前に、前の検索を取り消します。", events: [
                .message(from: 0, to: 1, "/search?q=to", tone: .request),
                .note(at: 0, "入力欄：tokyo", tone: .request),
                .note(at: 0, "abort()で、to を取り消す\n→ 前のfetchは、AbortErrorで終わる"),
                .message(from: 0, to: 1, "/search?q=tokyo", tone: .request),
            ]),
            .init(caption: "最新の検索の結果だけが届きます。", events: [
                .message(from: 1, to: 0, "tokyo の結果", tone: .response),
                .message(from: 1, to: 0, "to の結果", detail: "画面には届かない", tone: .waiting, isLost: true),
                .note(at: 0, "表示：tokyo の結果\n上書きされない", tone: .response),
            ]),
            .init(caption: "取り消せるのは、応答を待つことだけです。", events: [
                .note(at: 1, "始まった処理は続くことがある\n→ 保存や決済は、なかったことにできない", tone: .failure),
            ]),
        ]
    )
}

private extension TimelineDiagram {
    /// 細かい帯が多い段階でも長くなりすぎないよう、1段階を描く秒数を指定する
    func scene(id: String, motion: TimeInterval) -> KnowledgeScene {
        let scene = scene(id: id)
        return KnowledgeScene(
            id: id,
            height: scene.height,
            steps: scene.timeline.steps.map { step in
                SceneStep(step.caption, motion: motion, text: String(step.narration.dropFirst(step.caption.count + 1)))
            },
            captionPositions: scene.captionPositions
        ) { moment in
            scene.stage(at: moment)
        }
    }
}
