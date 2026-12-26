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
        func cell(_ row: String, _ index: Int) -> String { "\(row)\(index)" }
        func row(_ name: String, y: CGFloat, texts: [String]) -> [BlockDiagram.Block] {
            texts.indices.map { .init(id: cell(name, $0), text: texts[$0], x: 0.25 + Double($0) * 0.153, width: 0.135, y: y) }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "TCPを使わない場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "sentName", text: "送った順", x: 0, width: 0.24, y: 30, style: .label),
                .init(id: "arrivedName", text: "届いた順", x: 0, width: 0.24, y: 90, style: .label),
                .init(id: "readName", text: "アプリ", x: 0, width: 0.24, y: 150, style: .label),
            ] + row("sent", y: 30, texts: ["1", "2", "3", "4", ""])
                + row("arrived", y: 90, texts: ["", "", "", ""])
                + row("read", y: 150, texts: ["", "", "", ""]),
            steps: [
                .init(caption: "4つに分けて送ったデータのうち、2が途中で失われました。そのままアプリに渡すと、データの途中が欠けます。", events: [
                    .link(from: "sent0", to: "arrived0", .request), .text("arrived0", "1"),
                    .link(from: "sent1", to: "arrived1", .request, isBlocked: true),
                    .link(from: "sent2", to: "arrived1", .request), .text("arrived1", "3"),
                    .link(from: "sent3", to: "arrived2", .request), .text("arrived2", "4"),
                    .text("read0", "1"), .text("read1", "3"), .text("read2", "4"),
                    .mark(["read1", "read2"], .failure),
                ], secondsPerEvent: 0.45),
                .init(caption: "TCPでは、受け取った側のOSが番号を確かめます。2が届くまで、3と4をアプリに渡さずに持っておきます。", events: [
                    .text("title", "TCPを使う場合"),
                    .text("arrived0", "1"), .text("arrived1", "3"), .text("arrived2", "4"),
                    .text("read0", "1"), .mark(["read0"], .response),
                    .mark(["arrived1", "arrived2"], .note),
                ], startsNewPage: true, secondsPerEvent: 0.5),
                .init(caption: "送った側が2を送り直すと、OSが順番に並べて渡します。アプリは、途中で失われたことを知らずに済みます。", events: [
                    .text("sent4", "2"), .mark(["sent4"], .request),
                    .link(from: "sent4", to: "arrived3", .request), .text("arrived3", "2"),
                    .text("read1", "2"), .text("read2", "3"), .text("read3", "4"),
                    .mark(["read0", "read1", "read2", "read3"], .response),
                ], secondsPerEvent: 0.5),
            ]
        )
    }()

    private static let stream = BlockDiagram(
        blocks: [
            .init(id: "sendName", text: "sendで2回送る", x: 0, width: 1, y: 0, style: .label),
            .init(id: "send1", text: #"{"id":1}"#, x: 0.06, width: 0.4, y: 26),
            .init(id: "send2", text: #"{"id":2}"#, x: 0.54, width: 0.4, y: 26),
            .init(id: "bytes", text: "", x: 0.06, width: 0.88, y: 92),
            .init(id: "bytesName", text: "TCPが運ぶバイトの並び", x: 0, width: 1, y: 118, style: .label),
            .init(id: "receiveName", text: "", x: 0, width: 1, y: 162, style: .label),
            .init(id: "receive1", text: "", x: 0.06, width: 0.5, y: 188),
            .init(id: "receive2", text: "", x: 0.6, width: 0.34, y: 188),
        ],
        steps: [
            .init(caption: "送信する関数のsendを2回呼び、2件のデータを送りました。TCPは、区切りのない1つのバイトの並びとして運びます。", events: [
                .link(from: "send1", to: "bytes", .request),
                .link(from: "send2", to: "bytes", .request),
                .text("bytes", #"{"id":1}{"id":2}"#),
                .mark(["bytes"], .request),
            ]),
            .init(caption: "受け取る関数のrecvは、その時点で届いている分を返します。2件がつながったり、1件の途中で切れたりします。", events: [
                .text("receiveName", "recvで受け取る"),
                .text("receive1", #"{"id":1}{"i"#), .mark(["receive1"], .failure),
                .text("receive2", #"d":2}"#), .mark(["receive2"], .failure),
            ]),
            .init(caption: "1件の終わりを改行で示すと決めます。改行が届くまでためてから解析すれば、どこで切れても正しく読めます。", events: [
                .text("send1", #"{"id":1}\n"#), .text("send2", #"{"id":2}\n"#),
                .text("bytes", #"{"id":1}\n{"id":2}\n"#), .mark(["bytes"], .request),
                .text("receiveName", "改行までためて読む"),
                .text("receive1", #"{"id":1}"#), .mark(["receive1"], .response),
                .text("receive2", #"{"id":2}"#), .mark(["receive2"], .response),
            ], startsNewPage: true, secondsPerEvent: 0.4),
        ]
    )

    private static let handshake = SequenceDiagram(
        participants: ["クライアント", "サーバーのOS", "アプリ"],
        steps: [
            .init(caption: "クライアントが、接続を求めるSYNを送ります。これから送るデータの、最初の番号も伝えます。", events: [
                .message(from: 0, to: 1, "SYN", detail: "番号 1000", tone: .request),
            ]),
            .init(caption: "サーバーのOSが、SYN-ACKを返します。番号を受け取ったことを確認し、自分の最初の番号も伝えます。", events: [
                .message(from: 1, to: 0, "SYN-ACK", detail: "番号 5000", tone: .response),
            ]),
            .init(caption: "確認のACKが届くと、接続が完成します。OSが待ち行列に入れ、アプリがacceptという関数で受け取ります。", events: [
                .message(from: 0, to: 1, "ACK", tone: .request),
                .note(at: 1, "接続が完成", tone: .response),
                .message(from: 1, to: 2, "accept", tone: .response),
            ]),
            .init(caption: "接続を作るのはOSです。アプリが止まっていても接続は成功し、データを送った後の応答だけが返りません。", events: [
                .marker("アプリが止まっている場合"),
                .note(at: 2, "停止", tone: .failure),
                .message(from: 0, to: 1, "SYN", tone: .request),
                .message(from: 1, to: 0, "SYN-ACK", tone: .response),
                .message(from: 0, to: 1, "ACK、データ", tone: .request),
                .note(at: 0, "応答がない", tone: .waiting),
            ], startsNewPage: true, secondsPerEvent: 0.7),
        ]
    )

    private static let connectErrors = SequenceDiagram(
        participants: ["クライアント", "途中の機器", "サーバー"],
        steps: [
            .init(caption: "そのポートで待ち受けるプログラム（プロセス）がないと、サーバーのOSが拒否を示すRSTを返します。すぐに失敗します。", events: [
                .message(from: 0, to: 2, "SYN", tone: .request),
                .note(at: 2, "待ち受けなし", tone: .failure),
                .message(from: 2, to: 0, "RST", tone: .failure),
                .note(at: 0, "Connection refused", tone: .failure),
            ]),
            .init(caption: "通信を制限するファイアウォールが捨てたときや、サーバーが止まっているときは、返事がありません。1秒ほど待って、送り直します。", events: [
                .message(from: 0, to: 2, "SYN", tone: .request, isLost: true),
                .marker("1秒後"),
                .message(from: 0, to: 2, "SYN", tone: .request, isLost: true),
            ], startsNewPage: true),
            .init(caption: "何度か送り直し、返事がなければあきらめます。Linuxの初期設定では、2分以上かかります。", events: [
                .marker("131秒後"),
                .note(at: 0, "Connection timed out", tone: .failure),
            ]),
        ]
    )

    private static let retransmit = SequenceDiagram(
        participants: ["送る側", "受け取る側"],
        steps: [
            .init(caption: "1から1000番までのデータを送りました。受け取った側は、次に必要な番号の1001をACKで返します。", events: [
                .message(from: 0, to: 1, "1〜1000番", tone: .request),
                .message(from: 1, to: 0, "ACK 1001", tone: .response),
            ]),
            .init(caption: "続きが失われ、その後ろの3つは届きました。受け取った側は、そのたびに、次に必要な1001をACKで返します。", events: [
                .message(from: 0, to: 1, "1001〜2000番", tone: .request, isLost: true),
                .message(from: 0, to: 1, "2001〜5000番", detail: "3つに分けて送る", tone: .request),
                .message(from: 1, to: 0, "ACK 1001 を3回", tone: .note),
            ]),
            .init(caption: "同じACKが続くと、送る側は失われたと判断し、そこだけを送り直します。受け取り済みの分も合わせて、5001が返ります。", events: [
                .message(from: 0, to: 1, "1001〜2000番", detail: "再送", tone: .request),
                .message(from: 1, to: 0, "ACK 5001", tone: .response),
            ]),
            .init(caption: "最後のデータが失われると、後に続くものがなく、すぐには気付けません。返事を待つ時間が過ぎてから、送り直します。", events: [
                .message(from: 0, to: 1, "5001〜6000番", tone: .request, isLost: true),
                .marker("0.3秒待つ"),
                .message(from: 0, to: 1, "5001〜6000番", detail: "再送", tone: .request),
                .message(from: 1, to: 0, "ACK 6001", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let flowControl: BlockDiagram = {
        let cells = (0 ..< 4).map { "cell\($0)" }
        return BlockDiagram(
            blocks: [
                .init(id: "senderName", text: "送る側", x: 0, width: 0.24, y: 0, style: .label),
                .init(id: "bufferName", text: "受信バッファ", x: 0.34, width: 0.36, y: 0, style: .label),
                .init(id: "appName", text: "アプリ", x: 0.8, width: 0.2, y: 0, style: .label),
                .init(id: "sender", text: "送信中", x: 0, width: 0.24, y: 28),
                .init(id: "app", text: "読む", x: 0.8, width: 0.2, y: 28),
                .init(id: "window", text: "空き 4", x: 0.34, width: 0.36, y: 92),
            ] + cells.indices.map { .init(id: cells[$0], text: " ", x: 0.34 + Double($0) * 0.0925, width: 0.0825, y: 28) },
            steps: [
                .init(caption: "届いたデータは、アプリが読むまで、OSの受信バッファに置かれます。残りの空きを、ACKと一緒に知らせます。", events: [
                    .link(from: "sender", to: "cell0", .request),
                    .mark(["cell0"], .request), .mark(["cell1"], .request),
                    .text("window", "空き 2"),
                    .link(from: "window", to: "sender", .response),
                ]),
                .init(caption: "アプリの読み取りが遅いと、バッファが埋まります。空きが0になると、送る側は送るのをやめて待ちます。", events: [
                    .text("window", "空き 2"),
                    .mark(["cell0", "cell1"], .request),
                    .text("app", "遅い"), .mark(["app"], .failure),
                    .mark(["cell2"], .request), .mark(["cell3"], .request),
                    .text("window", "空き 0"), .mark(["window"], .failure),
                    .link(from: "window", to: "sender", .response),
                    .text("sender", "待つ"), .mark(["sender"], .waiting),
                ], startsNewPage: true, secondsPerEvent: 0.4),
                .init(caption: "アプリが読むと空きができ、送る側が再開します。遅い原因は、回線ではなく、受け取る側のアプリです。", events: [
                    .text("window", "空き 0"),
                    .mark(["cell2", "cell3"], .request),
                    .link(from: "cell3", to: "app", .response), .mark(["app"], .response),
                    .text("window", "空き 2"), .mark(["window"], .response),
                    .link(from: "window", to: "sender", .response),
                    .mark(["sender"], .request),
                ], startsNewPage: true, secondsPerEvent: 0.5),
            ]
        )
    }()

    /// 往復100ミリ秒で送り続け、5往復目に1つだけ捨てたときの輻輳ウィンドウ（`TCP_INFO` の `snd_cwnd`）
    private static let congestion = CongestionChart(
        windows: [10, 20, 40, 80, 160, 112, 114, 119, 120, 123, 126, 129],
        lostAt: 4,
        steps: [
            .init(caption: "新しい接続では、1往復あたり10個から送り始めます。ACKが返るたびに量を増やし、1往復ごとに2倍になります。", until: 5),
            .init(caption: "パケットが1つ失われました。ネットワークが混雑していると判断し、送る量を7割に減らします。", until: 6),
            .init(caption: "その後は、少しずつ増やします。7往復たっても、失われる前の160個には戻っていません。", until: 12),
        ]
    )

    private static let close = SequenceDiagram(
        participants: ["先に閉じる側", "閉じられる側"],
        steps: [
            .init(caption: "アプリが、接続を閉じるcloseを呼ぶと、これ以上送らないことを示すFINを送ります。相手のOSがACKを返します。", events: [
                .message(from: 0, to: 1, "FIN", tone: .request),
                .message(from: 1, to: 0, "ACK", tone: .response),
                .note(at: 1, "CLOSE_WAIT"),
            ]),
            .init(caption: "CLOSE_WAITは、閉じられた側のアプリがcloseを呼ぶのを待つ状態です。呼ばれると、逆向きも閉じます。", events: [
                .message(from: 1, to: 0, "FIN", tone: .request),
                .message(from: 0, to: 1, "ACK", tone: .response),
                .note(at: 1, "終了", tone: .response),
            ]),
            .init(caption: "先に閉じた側は、TIME_WAITで一定の時間待ちます。遅れて届いたパケットが、次の接続に混ざるのを防ぎます。", events: [
                .note(at: 0, "TIME_WAIT"),
                .marker("60秒（Linux）"),
                .note(at: 0, "終了", tone: .response),
            ]),
        ]
    )

    private static let remainingStates: TimelineDiagram = {
        func lanes(_ label: String, color: Color, length: Double) -> [TimelineDiagram.Lane] {
            (0 ..< 3).map { index in
                let start = Double(index) * 14
                return .init(name: "接続\(index + 1)", segments: [
                    .init(start: start, end: start + 16, label: "使用中", color: .blue),
                    .init(start: start + 16, end: min(start + 16 + length, 120), label: label, color: color),
                ])
            }
        }
        return TimelineDiagram(
            groups: [
                .init(title: "先に閉じた側", lanes: lanes("TIME_WAIT", color: DiagramTone.note.color, length: 60)),
                .init(title: "閉じられた後、closeを忘れた側", lanes: lanes("CLOSE_WAIT", color: DiagramTone.failure.color, length: 120)),
            ],
            steps: [
                .init(caption: "先に閉じた側に残るTIME_WAITは、Linuxでは60秒で消えます。多くても、それだけでは異常ではありません。", group: 0, until: 120, motion: 2.4),
                .init(caption: "closeを忘れた側に残るCLOSE_WAITは、待っても消えません。接続するたびに増えていきます。", group: 1, until: 80, motion: 1.6),
                .init(caption: "増え続けると、プロセスが開ける接続の数の上限に達し、新しい接続を受け取れなくなります。直すのは、アプリのコードです。", group: 1, until: 120, motion: 1.2),
            ],
            end: 120,
            axisLabel: "経過時間（右端は120秒）"
        )
    }()

    private static let pool = BlockDiagram(
        blocks: [
            .init(id: "workName", text: "処理", x: 0, width: 0.24, y: 0, style: .label),
            .init(id: "poolName", text: "プール", x: 0.38, width: 0.24, y: 0, style: .label),
            .init(id: "work1", text: "処理1", x: 0, width: 0.24, y: 28),
            .init(id: "work2", text: "処理2", x: 0, width: 0.24, y: 68),
            .init(id: "work3", text: "処理3", x: 0, width: 0.24, y: 108),
            .init(id: "a", text: "接続A", x: 0.38, width: 0.24, y: 48),
            .init(id: "b", text: "接続B", x: 0.38, width: 0.24, y: 88),
            .init(id: "database", text: "データベース", x: 0.72, width: 0.28, y: 68),
        ],
        lines: [("a", "database"), ("b", "database")],
        steps: [
            .init(caption: "プールは、作った接続を閉じずに持っておきます。処理は、空いている接続を借り、終わったら返します。", events: [
                .link(from: "work1", to: "a", .request), .mark(["a"], .request),
                .link(from: "work2", to: "b", .request), .mark(["b"], .request),
            ]),
            .init(caption: "2本とも使用中なので、処理3は待ちます。接続の数に上限があるため、データベースへの接続が増えすぎません。", events: [
                .text("work3", "待つ"), .mark(["work3"], .waiting),
            ]),
            .init(caption: "処理1が接続Aを返すと、処理3が借ります。つながったままなので、ハンドシェイクなしで使えます。", events: [
                .text("work1", "返した"), .mark(["work1"], .response),
                .link(from: "work2", to: "b", .request), .mark(["b"], .request),
                .link(from: "work3", to: "a", .request), .mark(["a"], .request),
            ], startsNewPage: true, secondsPerEvent: 0.5),
            .init(caption: "エラーの後に返し忘れると、使える接続が減ります。すべてなくなると、どの処理も待ったまま進みません。", events: [
                .text("a", "返却なし"), .text("b", "返却なし"), .mark(["a", "b"], .failure),
                .text("work1", "待つ"), .text("work2", "待つ"), .text("work3", "待つ"),
                .mark(["work1", "work2", "work3"], .waiting),
            ], startsNewPage: true, secondsPerEvent: 0.4),
        ]
    )

    private static let idle = SequenceDiagram(
        participants: ["アプリ", "NATなど", "データベース"],
        steps: [
            .init(caption: "NAT（アドレスの書き換え）やファイアウォールは、通す接続を記録しています。通信がない時間が続くと、その記録を消します。", events: [
                .message(from: 0, to: 2, "SQL", tone: .request),
                .message(from: 2, to: 0, "結果", tone: .response),
                .marker("通信のない時間が続く"),
                .note(at: 1, "記録を消す"),
            ]),
            .init(caption: "両端のOSは、記録が消えたことを知りません。次に送ると、RSTが返って失敗するか、捨てられて返事がありません。", events: [
                .message(from: 0, to: 1, "SQL", tone: .request),
                .message(from: 1, to: 0, "RST", tone: .failure),
                .note(at: 0, "Connection reset by peer", tone: .failure),
            ]),
            .init(caption: "keepaliveを有効にすると、使っていない間も、OSが確認のパケットを送ります。通信があるので、記録は残ります。", events: [
                .message(from: 0, to: 2, "SQL", tone: .request),
                .message(from: 2, to: 0, "結果", tone: .response),
                .marker("制限より短い間隔で送る"),
                .message(from: 0, to: 2, "keepalive", tone: .request),
                .message(from: 2, to: 0, "ACK", tone: .response),
                .note(at: 1, "記録が残る", tone: .response),
            ], startsNewPage: true, secondsPerEvent: 0.7),
        ]
    )

    private static let diagnosis = BlockDiagram(
        blocks: [
            .init(id: "start", text: "接続だけを試す", x: 0.29, width: 0.42, y: 0),
            .init(id: "refused", text: "すぐ拒否", x: 0, width: 0.3, y: 58),
            .init(id: "timedOut", text: "返事がない", x: 0.7, width: 0.3, y: 58),
            .init(id: "connected", text: "つながる", x: 0.32, width: 0.36, y: 58),
            .init(id: "refusedNext", text: "", x: 0, width: 0.3, y: 86, style: .label),
            .init(id: "timedOutNext", text: "", x: 0.7, width: 0.3, y: 86, style: .label),
            .init(id: "reset", text: "途中で切れる", x: 0, width: 0.3, y: 146),
            .init(id: "silent", text: "応答がない", x: 0.35, width: 0.3, y: 146),
            .init(id: "slow", text: "遅い", x: 0.675, width: 0.325, y: 146),
            .init(id: "resetNext", text: "", x: 0, width: 0.3, y: 174, style: .label),
            .init(id: "silentNext", text: "", x: 0.35, width: 0.3, y: 174, style: .label),
            .init(id: "slowNext", text: "", x: 0.675, width: 0.325, y: 174, style: .label),
        ],
        steps: [
            .init(caption: "最初に、接続だけを試します。すぐに拒否されたら、相手まで届いています。プロセスとポートを調べます。", events: [
                .mark(["start"], .request),
                .link(from: "start", to: "refused", .failure), .mark(["refused"], .failure),
                .text("refusedNext", "プロセス、ポート"),
            ]),
            .init(caption: "返事がなければ、途中で捨てられているか、相手が動いていません。IPアドレス、経路、ファイアウォールを調べます。", events: [
                .link(from: "start", to: "timedOut", .failure), .mark(["timedOut"], .failure),
                .text("timedOutNext", "経路と許可"),
            ]),
            .init(caption: "つながるなら、接続した後に起きることで分けます。途中で切れるときは、どちらが切ったかを調べます。", events: [
                .link(from: "start", to: "connected", .response), .mark(["connected"], .response),
                .link(from: "connected", to: "reset", .failure), .mark(["reset"], .failure),
                .text("resetNext", "切った側のログ"),
            ]),
            .init(caption: "応答がなければ、相手のアプリの処理を調べます。遅いときは、サーバーまでの距離と、再送の数を調べます。", events: [
                .link(from: "connected", to: "silent", .failure), .mark(["silent"], .failure),
                .text("silentNext", "相手のアプリ"),
                .link(from: "connected", to: "slow", .note), .mark(["slow"], .note),
                .text("slowNext", "距離と再送"),
            ]),
        ]
    )
}
