import KnowledgeUI
import SwiftUI

/// TCP の記事に差し込むアニメーション。動作と数値は、Linux（カーネル 7.0）の初期設定で、往復100ミリ秒の遅延とパケットの破棄を再現して確かめたもの
enum TCPScenes {
    static let all: [KnowledgeScene] = [
        order.scene(id: "tcp-order"),
        stream.scene(id: "tcp-stream"),
        handshake.scene(id: "tcp-handshake"),
        connectErrors.scene(id: "tcp-connect-errors"),
        retransmit.scene(id: "tcp-retransmit"),
        flowControl.scene(id: "tcp-flow-control"),
        congestion.scene(id: "tcp-congestion"),
        close.scene(id: "tcp-close"),
        remainingStates.scene(id: "tcp-remaining-states"),
        pool.scene(id: "tcp-pool"),
        idle.scene(id: "tcp-idle"),
        diagnosis.scene(id: "tcp-diagnosis"),
    ]

    private static let order: BlockDiagram = {
        func title(_ condition: String) -> String { "パケット（小さく分けたデータ）を、4つ送る\n\(condition)" }
        func row(_ name: String, y: CGFloat, texts: [String]) -> [BlockDiagram.Block] {
            texts.indices.map { .init(id: "\(name)\($0 + 1)", text: texts[$0], x: 0.28 + Double($0) * 0.18, width: 0.15, y: y) }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: title("TCPを使わない場合"), x: 0, width: 1, y: 0, style: .label, lines: 2),
                .init(id: "sentName", text: "送る側の\nパケット", x: 0, width: 0.26, y: 41, style: .label, lines: 2),
                .init(id: "heldName", text: "", x: 0, width: 0.26, y: 117, style: .label, lines: 2),
                .init(id: "readName", text: "受け取る側の\nアプリ", x: 0, width: 0.26, y: 183, style: .label, lines: 2),
                .init(id: "result", text: "", x: 0.28, width: 0.69, y: 224, style: .note),
            ] + row("sent", y: 48, texts: ["1", "2", "3", "4"])
                + row("held", y: 124, texts: ["", "", "", ""])
                + row("read", y: 190, texts: [" ", " ", " ", " "]),
            steps: [
                .init(caption: "途中で消えたり、順序が変わったりします。", events: [
                    .link(from: "sent1", to: "read1", .request), .text("read1", "1", .request),
                    .link(from: "sent2", to: "read2", .failure, label: "消える", isBlocked: true),
                    .link(from: "sent4", to: "read2", .request), .text("read2", "4", .failure),
                    .link(from: "sent3", to: "read3", .request), .text("read3", "3", .failure),
                    .text("result", "2が抜け、4が3より先に届いた", .failure),
                ]),
                .init(caption: "TCPは、抜けた所より先をアプリに渡しません。", events: [
                    .text("title", title("TCPを使う場合")),
                    .text("heldName", "受け取る側の\nOS"),
                    .text("held1", " "), .text("held2", " "), .text("held3", " "), .text("held4", " "),
                    .together([.link(from: "sent1", to: "held1", .request), .text("held1", "1", .request)]),
                    .together([.link(from: "held1", to: "read1", .response), .text("read1", "1", .response)]),
                    .link(from: "sent2", to: "held2", .failure, label: "消える", isBlocked: true),
                    .together([.link(from: "sent4", to: "held4", .request), .text("held4", "4", .note)]),
                    .together([.link(from: "sent3", to: "held3", .request), .text("held3", "3", .note)]),
                    .text("result", "3と4は、2が届くまでOSで待つ", .note),
                ], startsNewPage: true),
                .init(caption: "送り直しが届くと、順番どおりに渡します。", events: [
                    .together([.link(from: "sent2", to: "held2", .request, label: "もう一度送る"), .text("held2", "2", .request)]),
                    .together([.link(from: "held2", to: "read2", .response), .text("read2", "2", .response), .text("result", "")]),
                    .together([.link(from: "held3", to: "read3", .response), .text("read3", "3", .response)]),
                    .together([.link(from: "held4", to: "read4", .response), .text("read4", "4", .response)]),
                    .text("result", "アプリは、1から4を順番どおりに読める", .response),
                ]),
            ]
        )
    }()

    private static let stream: BlockDiagram = {
        func bytes(_ content: String) -> String { "TCPが運ぶバイトの並び\n" + content }
        return BlockDiagram(
            blocks: [
                .init(id: "sendName", text: "送る側：2件を別々に送る", x: 0, width: 1, y: 0, style: .label),
                .init(id: "send1", text: #"{"id":1}"#, x: 0.06, width: 0.42, y: 28),
                .init(id: "send2", text: #"{"id":2}"#, x: 0.52, width: 0.42, y: 28),
                .init(id: "bytes", text: bytes(" "), x: 0.06, width: 0.88, y: 92, lines: 2),
                .init(id: "bytesNote", text: "", x: 0.06, width: 0.88, y: 138, style: .note),
                .init(id: "receiveName", text: "", x: 0, width: 0.26, y: 166, style: .label),
                .init(id: "receive1", text: "", x: 0.06, width: 0.52, y: 200),
                .init(id: "receive2", text: "", x: 0.62, width: 0.32, y: 200),
                .init(id: "receive1Note", text: "", x: 0.06, width: 0.52, y: 232, style: .note, lines: 2),
                .init(id: "receive2Note", text: "", x: 0.62, width: 0.32, y: 232, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "どこまでが1件かを、TCPは伝えません。", events: [
                    .together([.link(from: "send1", to: "bytes", .request), .text("bytes", bytes(#"{"id":1}"#), .request)]),
                    .together([.link(from: "send2", to: "bytes", .request), .text("bytes", bytes(#"{"id":1}{"id":2}"#), .request)]),
                    .text("bytesNote", "つながって、2件の区切りが残らない"),
                ]),
                .init(caption: "受け取る側は、届いた分だけを読みます。", events: [
                    .together([.text("bytesNote", ""), .text("receiveName", "受け取る側")]),
                    .together([.link(from: "bytes", to: "receive1", .request, label: "届いた分を読む"), .text("receive1", #"{"id":1}{"i"#, .failure)]),
                    .text("receive1Note", "2件目の途中まで\n読んでしまう", .failure),
                    .together([.link(from: "bytes", to: "receive2", .request), .text("receive2", #"d":2}"#, .failure)]),
                    .text("receive2Note", "続きだけでは\n解析できない", .failure),
                ]),
                .init(caption: "区切りは、アプリが決めて付けます。", events: [
                    .text("send1", #"{"id":1}\n"#), .text("send2", #"{"id":2}\n"#),
                    .text("sendName", "送る側：1件の終わりに改行(\\n)を付ける"),
                    .mark(["send1", "send2"], .request),
                    .together([
                        .link(from: "send1", to: "bytes", .request), .link(from: "send2", to: "bytes", .request),
                        .text("bytes", bytes(#"{"id":1}\n{"id":2}\n"#), .request),
                    ]),
                    .text("receiveName", "受け取る側"),
                    .together([.link(from: "bytes", to: "receive1", .response, label: "改行までためて読む"), .text("receive1", #"{"id":1}"#, .response)]),
                    .together([.link(from: "bytes", to: "receive2", .response), .text("receive2", #"{"id":2}"#, .response)]),
                    .text("receive1Note", "どこで切れても\n1件ずつ読める", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let handshake = SequenceDiagram(
        participants: ["クライアント", "OS\nサーバー側", "アプリ\nサーバー側"],
        steps: [
            .init(caption: "接続したいことを、相手に伝えます。", events: [
                .message(from: 0, to: 1, "SYN", detail: "接続したい\n順番を示す\n番号は1000から", tone: .request),
            ]),
            .init(caption: "サーバーのOSが、受け入れます。", events: [
                .message(from: 1, to: 0, "SYN-ACK", detail: "受け入れる\n順番を示す\n番号は5000から", tone: .response),
            ]),
            .init(caption: "3回目の合図で、接続が完成します。", events: [
                .message(from: 0, to: 1, "ACK", detail: "確認した", tone: .request),
                .note(at: 1, "接続が完成\n待ち行列に入れる", tone: .response),
                .message(from: 1, to: 2, "accept", detail: "接続を順に渡す", tone: .response),
            ]),
            .init(caption: "アプリの処理が止まっていても、接続できます。", events: [
                .marker("アプリの処理が止まっている場合"),
                .note(at: 2, "待ち受けたまま\n処理が進まない", tone: .failure),
                .message(from: 0, to: 1, "SYN", tone: .request),
                .message(from: 1, to: 0, "SYN-ACK", tone: .response),
                .message(from: 0, to: 1, "ACK", tone: .request),
                .note(at: 1, "OSだけで接続が完成", tone: .response),
                .message(from: 0, to: 1, "データ", tone: .request),
                .note(at: 1, "アプリが読まない", tone: .failure),
                .note(at: 0, "応答がないまま待つ", tone: .waiting),
            ], startsNewPage: true),
        ]
    )

    private static let connectErrors = SequenceDiagram(
        participants: ["クライアント", "途中の機器\nファイアウォール", "サーバー"],
        steps: [
            .init(caption: "断られると、すぐに失敗します。", events: [
                .marker("断られる場合"),
                .message(from: 0, to: 2, "SYN", detail: "接続したい", tone: .request),
                .note(at: 2, "このポートで待つ\nプログラムがない", tone: .failure),
                .message(from: 2, to: 0, "RST", detail: "拒否", tone: .failure),
                .note(at: 0, "Connection refused\n（すぐに失敗）", tone: .failure),
            ]),
            .init(caption: "途中で捨てられると、返事が来ません。", events: [
                .marker("返事がない場合（サーバー停止中にも起こる）"),
                .message(from: 0, to: 1, "SYN", detail: "接続したい", tone: .request),
                .note(at: 1, "通さずに捨てる", tone: .failure),
                .note(at: 0, "返事を待つ", tone: .waiting),
                .marker("約1秒後"),
                .message(from: 0, to: 1, "SYN", detail: "もう一度送る", tone: .request),
                .note(at: 1, "また捨てる", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "あきらめるまでに、2分以上かかります。", events: [
                .marker("送り直しを繰り返し、131秒後（Linux）"),
                .note(at: 0, "Connection timed out\n（待たされて失敗）", tone: .failure),
            ]),
        ]
    )

    private static let retransmit = SequenceDiagram(
        participants: ["送る側", "受け取る側"],
        steps: [
            .init(caption: "受け取ると、次に欲しい番号を返します。", events: [
                .message(from: 0, to: 1, "1〜1000番のデータ", detail: "番号は1バイトごとに付ける\n（図では、1番から）", tone: .request),
                .message(from: 1, to: 0, "ACK 1001", detail: "届いた知らせ（確認応答）\n次は1001番が欲しい", tone: .response),
            ]),
            .init(caption: "途中が失われると、同じ番号を返し続けます。", events: [
                .message(from: 0, to: 1, "1001番から", tone: .request, isLost: true),
                .message(from: 0, to: 1, "2001番から", tone: .request),
                .message(from: 1, to: 0, "ACK 1001", detail: "まだ1001番が欲しい", tone: .note),
                .message(from: 0, to: 1, "3001番から、4001番から", tone: .request),
                .message(from: 1, to: 0, "ACK 1001 を2回", detail: "まだ1001番が欲しい", tone: .note),
            ], startsNewPage: true),
            .init(caption: "失われた分だけを送り直します。", events: [
                .note(at: 0, "同じACKが3回続いた\n→ 1001番が失われた", tone: .note),
                .message(from: 0, to: 1, "1001番から", detail: "再送", tone: .request),
                .message(from: 1, to: 0, "ACK 5001", detail: "5000番まで全部そろった", tone: .response),
            ]),
            .init(caption: "最後が失われると、待ってから送り直します。", events: [
                .message(from: 0, to: 1, "最後のデータ", tone: .request, isLost: true),
                .note(at: 1, "後に続くデータがなく\n失われたと気付けない", tone: .waiting),
                .note(at: 0, "ACKが来ない\n往復の時間から決めた分だけ待つ", tone: .waiting),
                .marker("0.3秒後（Linuxで、往復0.1秒の場合）"),
                .message(from: 0, to: 1, "最後のデータ", detail: "再送", tone: .request),
                .message(from: 1, to: 0, "ACK", detail: "届いた", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let flowControl: BlockDiagram = {
        let cells = (0 ..< 4).map { "cell\($0)" }
        return BlockDiagram(
            blocks: [
                .init(id: "senderName", text: "送る側", x: 0, width: 0.24, y: 0, style: .label),
                .init(id: "bufferName", text: "受け取る側のOSの\n一時置き場(バッファ)", x: 0.3, width: 0.44, y: 0, style: .label, lines: 2),
                .init(id: "appName", text: "受け取る側の\nアプリ", x: 0.77, width: 0.23, y: 0, style: .label, lines: 2),
                .init(id: "sender", text: "送る", x: 0, width: 0.24, y: 46),
                .init(id: "app", text: "読む", x: 0.8, width: 0.2, y: 46),
                .init(id: "window", text: "空き 4", x: 0.34, width: 0.36, y: 118),
                .init(id: "result", text: "", x: 0, width: 1, y: 160, style: .note),
            ] + cells.indices.map { .init(id: cells[$0], text: " ", x: 0.34 + Double($0) * 0.0925, width: 0.0825, y: 46) },
            steps: [
                .init(caption: "残りの空きは、ACKと一緒に知らせます。", events: [
                    .together([.link(from: "sender", to: "cell0", .request), .text("cell3", "■", .request)]),
                    .text("cell2", "■", .request),
                    .text("result", "■（届いたデータ）は、読まれるまで残る", .request),
                    .text("window", "空き 2", .note),
                    .link(from: "window", to: "sender", .response, label: "あと2つ送れる"),
                ]),
                .init(caption: "アプリが遅いと、空きがなくなります。", events: [
                    .text("window", "空き 2"), .text("cell3", "■"), .text("cell2", "■"),
                    .text("app", "遅い", .failure),
                    .together([.link(from: "sender", to: "cell0", .request), .text("cell1", "■", .request)]),
                    .text("cell0", "■", .request),
                    .text("window", "空き 0", .failure),
                    .link(from: "window", to: "sender", .failure, label: "もう送れない"),
                    .text("sender", "止まる", .waiting),
                    .text("result", "回線が速くても、送る側は止まる", .failure),
                ], startsNewPage: true),
                .init(caption: "アプリが読むと、送る側が再開します。", events: [
                    .text("window", "空き 0"), .text("sender", "止まる"),
                    .text("cell0", "■"), .text("cell1", "■"), .text("cell2", "■"), .text("cell3", "■"),
                    .together([.link(from: "cell3", to: "app", .response), .text("app", "読む", .response), .text("cell3", " ")]),
                    .text("cell2", " "),
                    .text("window", "空き 2", .response),
                    .link(from: "window", to: "sender", .response, label: "あと2つ送れる"),
                    .text("sender", "送る", .request),
                    .text("result", "速くするには、読むアプリを直す", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    /// 往復100ミリ秒で送り続け、5往復目に1つだけ捨てたときの輻輳ウィンドウ（`TCP_INFO` の `snd_cwnd`）
    private static let congestion = CongestionChart(
        windows: [10, 20, 40, 80, 160, 112, 114, 119, 120, 123, 126, 129],
        lostAt: 4,
        steps: [
            .init(caption: "新しい接続は、少ない量から送り始めます。", note: "1往復ごとに\n2倍に増やす", until: 5),
            .init(caption: "送りすぎて、混雑がひどくなるのを防ぎます。", note: "1つ失われた\n→ 混雑と判断し、7割に減らす", until: 6),
            .init(caption: "減らした量は、すぐには戻りません。", note: "少しずつ増やす\n→ 7往復しても160に戻らない", until: 12),
        ]
    )

    private static let close = SequenceDiagram(
        participants: ["先に閉じる側", "閉じられる側"],
        steps: [
            .init(caption: "片方が、もう送らないことを伝えます。", events: [
                .note(at: 0, "アプリがcloseを呼ぶ", tone: .request),
                .message(from: 0, to: 1, "FIN", detail: "もう送らない\n（この向きだけを閉じる）", tone: .request),
                .message(from: 1, to: 0, "ACK", detail: "分かった", tone: .response),
                .note(at: 1, "CLOSE_WAIT\n自分のcloseを待つ状態"),
            ]),
            .init(caption: "もう片方も閉じると、終わります。", events: [
                .note(at: 1, "アプリがcloseを呼ぶ", tone: .request),
                .message(from: 1, to: 0, "FIN", detail: "逆の向きも閉じる", tone: .request),
                .message(from: 0, to: 1, "ACK", detail: "分かった", tone: .response),
                .note(at: 1, "終了", tone: .response),
            ]),
            .init(caption: "先に閉じた側だけ、しばらく残ります。", events: [
                .marker("両方が閉じた後"),
                .note(at: 1, "何も残らない", tone: .response),
                .note(at: 0, "TIME_WAIT\n遅れて届くデータが次の接続に\n混ざらないよう、待つ状態"),
                .marker("60秒（Linux）"),
                .note(at: 0, "終了", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let remainingStates: TimelineDiagram = {
        func lanes(_ label: String, color: Color, length: Double, after: String? = nil) -> [TimelineDiagram.Lane] {
            (0 ..< 3).map { index in
                let start = Double(index) * 14, end = min(start + 16 + length, 120)
                return .init(name: "接続\(index + 1)", segments: [
                    .init(start: start, end: start + 16, label: "使用中", color: .blue),
                    .init(start: start + 16, end: end, label: label, color: color),
                ] + (after.map { [.init(start: end, end: 120, label: $0, color: DiagramTone.response.color, style: .text)] } ?? []))
            }
        }
        return TimelineDiagram(
            groups: [
                .init(title: "先に閉じた側：多いだけなら、異常ではない", lanes: lanes("TIME_WAIT", color: DiagramTone.note.color, length: 60, after: "消える")),
                .init(title: "閉じられた後、closeを忘れた側", lanes: lanes("CLOSE_WAIT のまま消えない", color: DiagramTone.failure.color, length: 120) + [
                    .init(name: "次の接続", segments: [.init(start: 30, end: 120, label: "プロセスの接続数が上限で、受け取れない", color: DiagramTone.failure.color, style: .text)]),
                ]),
            ],
            steps: [
                .init(caption: "TIME_WAITは、60秒で自然に消えます。", group: 0, until: 120),
                .init(caption: "CLOSE_WAITは、接続するたびに増えます。", group: 1, until: 120),
            ],
            end: 120,
            axisLabel: "経過時間（右端は120秒）"
        )
    }()

    private static let pool = BlockDiagram(
        blocks: [
            .init(id: "workName", text: "処理", x: 0, width: 0.24, y: 0, style: .label),
            .init(id: "poolName", text: "コネクションプール\n作った接続の置き場", x: 0.33, width: 0.38, y: 0, style: .label, lines: 2),
            .init(id: "work1", text: "処理1", x: 0, width: 0.24, y: 48),
            .init(id: "work2", text: "処理2", x: 0, width: 0.24, y: 92),
            .init(id: "work3", text: "処理3", x: 0, width: 0.24, y: 136),
            .init(id: "a", text: "接続A", x: 0.42, width: 0.2, y: 70),
            .init(id: "b", text: "接続B", x: 0.42, width: 0.2, y: 114),
            .init(id: "database", text: "データベース", x: 0.72, width: 0.28, y: 92),
            .init(id: "result", text: "", x: 0, width: 1, y: 178, style: .note),
        ],
        lines: [("a", "database"), ("b", "database")],
        steps: [
            .init(caption: "処理は、空いている接続を借ります。", events: [
                .text("result", "データベースとは、つないだままにしておく"),
                .together([.link(from: "work1", to: "a", .request, label: "借りる"), .text("a", "使用中", .request)]),
                .together([.link(from: "work2", to: "b", .request, label: "借りる"), .text("b", "使用中", .request)]),
                .text("work3", "空きを待つ", .waiting),
                .text("result", "上限の2本までなので、接続が増えすぎない", .response),
            ]),
            .init(caption: "返された接続を、次の処理が使います。", events: [
                .text("b", "使用中"), .text("a", "使用中"), .text("work3", "空きを待つ"),
                .text("work1", "終わった", .response),
                .together([.link(from: "work1", to: "a", .response, label: "返す"), .text("a", "接続A", .response)]),
                .together([.link(from: "work3", to: "a", .request, label: "借りる"), .text("a", "使用中", .request), .text("work3", "処理3")]),
                .text("result", "つなぎ直さないので、すぐに使える", .response),
            ], startsNewPage: true),
            .init(caption: "使える接続がなくなり、全体が止まります。", events: [
                .text("a", "使用中"), .text("b", "使用中"),
                .text("work1", "エラーで終了", .failure),
                .text("a", "返却なし", .failure),
                .text("work2", "エラーで終了", .failure),
                .text("b", "返却なし", .failure),
                .text("work3", "空きを待つ", .waiting),
                .text("result", "接続を返し忘れると、空きをずっと待つ", .failure),
            ], startsNewPage: true),
        ]
    )

    private static let idle = SequenceDiagram(
        participants: ["アプリ", "途中の機器\nNATなど", "データベース"],
        steps: [
            .init(caption: "途中の機器は、通す接続を記録しています。", events: [
                .message(from: 0, to: 2, "SQL", tone: .request),
                .note(at: 1, "NATは、アドレスを\n書き換えるため\n接続を記録する", tone: .response),
                .message(from: 2, to: 0, "結果", tone: .response),
                .marker("通信のない時間が続く"),
                .note(at: 1, "使っていないとみなし\n記録を消す", tone: .failure),
            ]),
            .init(caption: "記録がないので、次の通信が失敗します。", events: [
                .marker("記録が消えた後"),
                .message(from: 0, to: 1, "SQL", tone: .request),
                .note(at: 1, "知らない接続", tone: .failure),
                .message(from: 1, to: 0, "RST", detail: "拒否", tone: .failure),
                .note(at: 0, "Connection reset by peer\n（接続が切れた）", tone: .failure),
                .marker("返事をせずに捨てる機器の場合"),
                .message(from: 0, to: 1, "SQL", tone: .request, isLost: true),
                .note(at: 0, "返事がないまま待つ", tone: .waiting),
            ], startsNewPage: true),
            .init(caption: "確認の通信を続けると、記録が残ります。", events: [
                .marker("keepaliveを有効にした場合"),
                .message(from: 0, to: 2, "SQL", tone: .request),
                .message(from: 2, to: 0, "結果", tone: .response),
                .marker("SQLを送らない間も、OSが送る"),
                .message(from: 0, to: 2, "keepalive", detail: "記録が消える前に、接続を確認", tone: .request),
                .message(from: 2, to: 0, "ACK", tone: .response),
                .note(at: 1, "使っている\n→ 記録を残す", tone: .response),
                .message(from: 0, to: 2, "SQL", detail: "そのまま使える", tone: .request),
            ], startsNewPage: true),
        ]
    )

    private static let diagnosis = BlockDiagram(
        blocks: [
            .init(id: "start", text: "1. 接続だけを試す", x: 0.25, width: 0.5, y: 0),
            .init(id: "refused", text: "すぐ拒否", x: 0, width: 0.3, y: 58),
            .init(id: "connected", text: "つながる", x: 0.35, width: 0.3, y: 58),
            .init(id: "timedOut", text: "返事がない", x: 0.7, width: 0.3, y: 58),
            .init(id: "refusedNext", text: "", x: 0, width: 0.3, y: 90, style: .note, lines: 3),
            .init(id: "timedOutNext", text: "", x: 0.7, width: 0.3, y: 90, style: .note, lines: 4),
            .init(id: "request", text: "", x: 0.25, width: 0.5, y: 172),
            .init(id: "reset", text: "", x: 0, width: 0.31, y: 230),
            .init(id: "silent", text: "", x: 0.345, width: 0.31, y: 230),
            .init(id: "slow", text: "", x: 0.69, width: 0.31, y: 230),
            .init(id: "resetNext", text: "", x: 0, width: 0.31, y: 262, style: .note, lines: 3),
            .init(id: "silentNext", text: "", x: 0.345, width: 0.31, y: 262, style: .note, lines: 3),
            .init(id: "slowNext", text: "", x: 0.69, width: 0.31, y: 262, style: .note, lines: 3),
        ],
        steps: [
            .init(caption: "どこまで進むかで、調べる場所を絞ります。", events: [
                .mark(["start"], .request),
                .together([.link(from: "start", to: "refused", .failure), .mark(["refused"], .failure)]),
                .text("refusedNext", "相手には届いた\nプロセスと\nポートを見る", .failure),
                .together([.link(from: "start", to: "timedOut", .failure), .mark(["timedOut"], .failure)]),
                .text("timedOutNext", "途中で消えたか\n相手が停止中\n宛先と経路と\n許可を見る", .failure),
                .together([.link(from: "start", to: "connected", .response), .mark(["connected"], .response)]),
            ]),
            .init(caption: "つながるなら、その後の動きで分けます。", events: [
                .together([.link(from: "connected", to: "request", .response), .text("request", "2. データを送る", .request)]),
                .together([.link(from: "request", to: "reset", .failure), .text("reset", "途中で切れる", .failure)]),
                .text("resetNext", "相手か途中の機器\n相手のログと\n制限時間を見る", .failure),
                .together([.link(from: "request", to: "silent", .failure), .text("silent", "応答がない", .failure)]),
                .text("silentNext", "接続はできている\n相手のアプリの\n処理を見る", .failure),
                .together([.link(from: "request", to: "slow", .note), .text("slow", "遅い", .note)]),
                .text("slowNext", "届いてはいる\n距離と再送の\n数を見る", .note),
            ]),
        ]
    )
}
