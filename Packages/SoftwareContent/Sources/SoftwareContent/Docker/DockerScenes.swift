import KnowledgeUI
import SwiftUI

/// コンテナの記事に差し込むアニメーション。動作と数値は、Docker 29.8.1 と Node.js 24 で動かして確かめたもの
enum DockerScenes {
    static let all: [KnowledgeScene] = [
        why.scene(id: "docker-why"),
        image.scene(id: "docker-image"),
        process.scene(id: "docker-process"),
        cache.scene(id: "docker-cache"),
        publish.scene(id: "docker-publish"),
        localhost.scene(id: "docker-localhost"),
        volume.scene(id: "docker-volume"),
        stop.scene(id: "docker-stop"),
        memory.scene(id: "docker-memory"),
    ]

    private static let why = RegionDiagram(
        regions: [
            .init(title: "自分のPC", x: 0, width: 0.44, y: 0, height: 118),
            .init(title: "サーバー", x: 0.56, width: 0.44, y: 0, height: 118, tones: [0: .failure, 2: .response]),
            .init(title: "イメージ", x: 0.02, width: 0.4, y: 24, height: 88, steps: 1 ... 2, tones: [1: .request]),
            .init(title: "同じイメージ", x: 0.58, width: 0.4, y: 24, height: 88, steps: 2 ... 2),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "code1", text: "アプリ", x: 0.04, width: 0.36, y: 48),
                .init(id: "node1", text: "Node.js 24", x: 0.04, width: 0.36, y: 80),
                .init(id: "code2", text: "", x: 0.6, width: 0.36, y: 48),
                .init(id: "node2", text: "Node.js 22", x: 0.6, width: 0.36, y: 80),
                .init(id: "result", text: "", x: 0, width: 1, y: 124, style: .label),
            ],
            steps: [
                .init(caption: "コードだけをサーバーに渡します。サーバーのNode.jsが古いと、PCでは動いた関数がなく、エラーになります。", events: [
                    .link(from: "code1", to: "code2", .request),
                    .text("code2", "アプリ"),
                    .mark(["node2"], .failure),
                    .text("result", "RegExp.escape is not a function"),
                    .mark(["result"], .failure),
                ]),
                .init(caption: "コンテナを使うときは、アプリと、動かすのに必要なものを、イメージという1つのまとまりにします。", events: [
                    .text("node2", ""),
                    .mark(["code1", "node1"], .request),
                ], startsNewPage: true),
                .init(caption: "サーバーは、同じイメージからアプリを動かします。Node.jsのバージョンもPCと同じになり、サーバーに入れておく必要もありません。", events: [
                    .link(from: "code1", to: "code2", .request),
                    .text("code2", "アプリ"),
                    .text("node2", "Node.js 24"),
                    .mark(["code2", "node2"], .response),
                    .text("result", "PCと同じ動作になる"),
                    .mark(["result"], .response),
                ], secondsPerEvent: 0.5),
            ]
        )
    )

    private static let image = RegionDiagram(
        regions: [
            .init(title: "イメージ（変更できない）", x: 0.2, width: 0.6, y: 114, height: 116),
            .init(title: "コンテナ1", x: 0, width: 0.47, y: 0, height: 84, steps: 1 ... 2),
            .init(title: "コンテナ2", x: 0.53, width: 0.47, y: 0, height: 84, steps: 2 ... 2),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "app", text: "アプリ", x: 0.23, width: 0.54, y: 138),
                .init(id: "node", text: "Node.js", x: 0.23, width: 0.54, y: 167),
                .init(id: "os", text: "OSのファイル", x: 0.23, width: 0.54, y: 196),
                .init(id: "from1", text: "", x: 0.22, width: 0.03, y: 114),
                .init(id: "to1", text: "", x: 0.22, width: 0.03, y: 58),
                .init(id: "from2", text: "", x: 0.75, width: 0.03, y: 114),
                .init(id: "to2", text: "", x: 0.75, width: 0.03, y: 58),
                .init(id: "process1", text: "", x: 0.03, width: 0.41, y: 22),
                .init(id: "layer1", text: "", x: 0.03, width: 0.41, y: 52),
                .init(id: "process2", text: "", x: 0.56, width: 0.41, y: 22),
                .init(id: "layer2", text: "", x: 0.56, width: 0.41, y: 52),
            ],
            steps: [
                .init(caption: "イメージは、読み取り専用の層を重ねたものです。OSのファイル、Node.js、アプリの順に積み重なっています。", events: [
                    .mark(["os"], .request), .mark(["node"], .request), .mark(["app"], .request),
                ]),
                .init(caption: "起動すると、イメージの上に、そのコンテナだけの書き込み層が1枚足されます。アプリが書いたファイルは、ここに入ります。", events: [
                    .link(from: "from1", to: "to1", .request),
                    .text("process1", "node server.js"),
                    .mark(["process1"], .response),
                    .text("layer1", "書き込み層：空"),
                    .text("layer1", "書き込み層：log.txt"),
                    .mark(["layer1"], .note),
                ]),
                .init(caption: "同じイメージから、いくつでも起動できます。コンテナ1が書いたファイルは、イメージにも、コンテナ2にもありません。", events: [
                    .link(from: "from2", to: "to2", .request),
                    .text("process2", "node server.js"),
                    .mark(["process2"], .response),
                    .text("layer2", "書き込み層：空"),
                ]),
            ]
        )
    )

    private static let process = RegionDiagram(
        regions: [
            .init(title: "ホスト（Linux）", x: 0, width: 1, y: 0, height: 206),
            .init(title: "コンテナ1", x: 0.03, width: 0.455, y: 24, height: 116, tones: [2: .waiting]),
            .init(title: "コンテナ2", x: 0.515, width: 0.455, y: 24, height: 116),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "p1", text: "node server.js", x: 0.06, width: 0.395, y: 48),
                .init(id: "in1", text: "", x: 0.04, width: 0.435, y: 78, style: .label),
                .init(id: "out1", text: "", x: 0.04, width: 0.435, y: 104, style: .label),
                .init(id: "p2", text: "postgres", x: 0.545, width: 0.395, y: 48),
                .init(id: "in2", text: "", x: 0.525, width: 0.435, y: 78, style: .label),
                .init(id: "out2", text: "", x: 0.525, width: 0.435, y: 104, style: .label),
                .init(id: "kernel", text: "カーネル（共有する）", x: 0.03, width: 0.94, y: 168),
                .init(id: "k1", text: "", x: 0.03, width: 0.455, y: 168),
                .init(id: "k2", text: "", x: 0.515, width: 0.455, y: 168),
                .init(id: "c1", text: "", x: 0.03, width: 0.455, y: 114),
                .init(id: "c2", text: "", x: 0.515, width: 0.455, y: 114),
            ],
            steps: [
                .init(caption: "コンテナで動くのは、ホスト（動かす側のマシン）のプロセスです。OSごと動かす仮想マシンと違い、カーネル（OSの中核）を共有します。", events: [
                    .mark(["p1", "p2"], .response),
                    .link(from: "c1", to: "k1", .request),
                    .link(from: "c2", to: "k2", .request),
                    .mark(["kernel"], .request),
                ]),
                .init(caption: "ただし、見える範囲が分けられています。プロセスの番号（PID）は、ホストでは10032でも、中から見ると1です。ファイルとネットワークも別です。", events: [
                    .text("out1", "ホストでは PID 10032"),
                    .text("in1", "中では PID 1"),
                    .mark(["in1"], .note),
                    .text("out2", "ホストでは PID 9955"),
                    .text("in2", "中では PID 1"),
                    .mark(["in2"], .note),
                ], secondsPerEvent: 0.5),
                .init(caption: "PID 1のプロセスが終わると、コンテナも止まります。コンテナが動いている時間は、このプロセスが動いている時間と同じです。", events: [
                    .text("in1", "PID 1 が終了"),
                    .mark(["p1", "in1"], .failure),
                    .text("out1", "コンテナも停止"),
                ]),
            ]
        )
    )

    private static let cache: BlockDiagram = {
        func row(_ index: Int) -> CGFloat { 28 + CGFloat(index) * 32 }
        func run(_ index: Int, _ status: String, _ tone: DiagramTone) -> [BlockDiagram.Event] {
            [.text("status\(index)", status), .mark(["line\(index)", "status\(index)"], tone)]
        }
        let ordered: [BlockDiagram.Event] = [
            .text("line1", "COPY package*.json ./"), .text("line2", "RUN npm ci"), .text("line3", "COPY . ."),
        ]
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "1回目のビルド", x: 0, width: 1, y: 0, style: .label),
                .init(id: "line0", text: "FROM node:24-slim", x: 0, width: 0.66, y: row(0)),
                .init(id: "line1", text: "COPY . .", x: 0, width: 0.66, y: row(1)),
                .init(id: "line2", text: "RUN npm ci", x: 0, width: 0.66, y: row(2)),
                .init(id: "line3", text: "", x: 0, width: 0.66, y: row(3)),
            ] + (0 ..< 4).map {
                .init(id: "status\($0)", text: "", x: 0.68, width: 0.32, y: row($0), style: .label)
            },
            steps: [
                .init(caption: "命令は上から順に実行され、結果が層として残ります。この例は、全体をコピーしてから、npm ciでパッケージを入れます。", events:
                    run(0, "実行", .request) + run(1, "実行", .request) + run(2, "実行", .request),
                    secondsPerEvent: 0.45),
                .init(caption: "コードを1行直して、もう一度ビルドします。COPYの対象が変わったので、その下もすべてやり直しになり、パッケージを入れ直します。", events:
                    [.text("title", "コードを1行直した後")]
                        + run(0, "キャッシュ", .response) + run(1, "変わった", .failure) + run(2, "やり直し", .failure),
                    secondsPerEvent: 0.45),
                .init(caption: "順序を変えます。先に、パッケージの一覧だけをコピーして入れます。よく変わるコードは、最後にコピーします。", events:
                    [.text("title", "順序を変えて、1回目のビルド")] + ordered + run(0, "実行", .request)
                        + run(1, "実行", .request) + run(2, "実行", .request) + run(3, "実行", .request),
                    startsNewPage: true, secondsPerEvent: 0.35),
                .init(caption: "同じようにコードを直しても、一覧は変わらないため、npm ciまではキャッシュを使います。最後のコピーだけで終わります。", events:
                    [.text("title", "コードを1行直した後")]
                        + run(0, "キャッシュ", .response) + run(1, "キャッシュ", .response)
                        + run(2, "キャッシュ", .response) + run(3, "実行", .request),
                    secondsPerEvent: 0.4),
            ]
        )
    }()

    private static let publish = RegionDiagram(
        regions: [
            .init(title: "ホスト", x: 0, width: 0.45, y: 0, height: 112),
            .init(title: "コンテナ", x: 0.55, width: 0.45, y: 0, height: 112),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "browser", text: "ブラウザ", x: 0.03, width: 0.39, y: 24),
                .init(id: "hostPort", text: "localhost:3000", x: 0.03, width: 0.39, y: 78),
                .init(id: "containerPort", text: "3000番", x: 0.58, width: 0.39, y: 78),
                .init(id: "app", text: "アプリ", x: 0.58, width: 0.39, y: 24),
                .init(id: "result", text: "", x: 0, width: 1, y: 118, style: .label),
            ],
            steps: [
                .init(caption: "アプリが3000番で待っていても、そのままではPCのlocalhostから接続できません。コンテナのネットワークは、ホストと別だからです。", events: [
                    .mark(["app", "containerPort"], .response),
                    .link(from: "browser", to: "hostPort", .request),
                    .link(from: "hostPort", to: "containerPort", .request, isBlocked: true),
                    .text("result", "Connection refused"),
                    .mark(["result"], .failure),
                ]),
                .init(caption: "起動するときに -p 8080:3000 を付けると、ホストの8080番に届いた通信が、コンテナの3000番へ転送されます。左がホストです。", events: [
                    .text("hostPort", "localhost:8080"),
                    .link(from: "browser", to: "hostPort", .request),
                    .link(from: "hostPort", to: "containerPort", .request),
                    .link(from: "containerPort", to: "app", .request),
                    .mark(["app"], .response),
                    .text("result", "-p 8080:3000 で接続できる"),
                    .mark(["result"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.5),
                .init(caption: "転送された通信は、コンテナのIPアドレスに届きます。アプリが127.0.0.1（自分自身）だけで待っていると、受け取れません。", events: [
                    .text("hostPort", "localhost:8080"), .text("containerPort", "172.17.0.2:3000"), .text("app", "127.0.0.1:3000"),
                    .link(from: "browser", to: "hostPort", .request),
                    .link(from: "hostPort", to: "containerPort", .request),
                    .link(from: "containerPort", to: "app", .request, isBlocked: true),
                    .text("result", "Connection reset by peer"),
                    .mark(["result", "app"], .failure),
                ], startsNewPage: true, secondsPerEvent: 0.5),
                .init(caption: "アプリが待ち受けるアドレスを0.0.0.0にすると、どのIPアドレスに届いた通信も受け取れます。", events: [
                    .text("hostPort", "localhost:8080"), .text("containerPort", "172.17.0.2:3000"), .text("app", "0.0.0.0:3000"),
                    .link(from: "browser", to: "hostPort", .request),
                    .link(from: "hostPort", to: "containerPort", .request),
                    .link(from: "containerPort", to: "app", .request),
                    .mark(["app"], .response),
                    .text("result", "接続できる"),
                    .mark(["result"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.5),
            ]
        )
    )

    private static let localhost = RegionDiagram(
        regions: [
            .init(title: "appコンテナ", x: 0, width: 0.45, y: 0, height: 112),
            .init(title: "dbコンテナ", x: 0.55, width: 0.45, y: 0, height: 112),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "app", text: "アプリ", x: 0.03, width: 0.39, y: 24),
                .init(id: "self", text: "localhost:5432", x: 0.03, width: 0.39, y: 78),
                .init(id: "db", text: "PostgreSQL", x: 0.58, width: 0.39, y: 24),
                .init(id: "port", text: "5432番", x: 0.58, width: 0.39, y: 78),
                .init(id: "result", text: "", x: 0, width: 1, y: 118, style: .label),
            ],
            steps: [
                .init(caption: "コンテナの中のlocalhostは、そのコンテナ自身です。アプリがlocalhostの5432番につなぐと、自分の中を探し、接続を拒否されます。", events: [
                    .mark(["db", "port"], .response),
                    .link(from: "app", to: "self", .request),
                    .mark(["self"], .failure),
                    .text("result", "ECONNREFUSED"),
                    .mark(["result"], .failure),
                ], secondsPerEvent: 0.6),
                .init(caption: "同じネットワークに置いたコンテナには、名前で接続できます。Dockerが、dbという名前を、そのコンテナのIPアドレスに変えます。", events: [
                    .text("self", "db:5432"),
                    .mark(["db", "port"], .response),
                    .link(from: "app", to: "self", .request),
                    .link(from: "self", to: "port", .request),
                    .text("result", "db → 172.23.0.2 に接続できる"),
                    .mark(["result"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.6),
                .init(caption: "コンテナどうしの接続に、-p は要りません。-p は、ホストから接続するポートにだけ付けます。", events: [
                    .mark(["self"], .response),
                    .text("result", "db は公開しなくてよい"),
                ]),
            ]
        )
    )

    private static let volume = RegionDiagram(
        regions: [
            .init(title: "コンテナ", x: 0, width: 0.45, y: 0, height: 102, steps: 0 ... 0),
            .init(title: "新しいコンテナ", x: 0.55, width: 0.45, y: 0, height: 102, steps: 1 ... 1, tones: [1: .failure]),
            .init(title: "コンテナ", x: 0, width: 0.45, y: 0, height: 102, steps: 2 ... 2),
            .init(title: "新しいコンテナ", x: 0.55, width: 0.45, y: 0, height: 102, steps: 3 ... 3, tones: [3: .response]),
            .init(title: "ボリューム db-data", x: 0, width: 1, y: 134, height: 58, steps: 2 ... 3),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "db1", text: "PostgreSQL", x: 0.03, width: 0.39, y: 24),
                .init(id: "layer1", text: "書き込み層：空", x: 0.03, width: 0.39, y: 70),
                .init(id: "db2", text: "", x: 0.58, width: 0.39, y: 24),
                .init(id: "layer2", text: "", x: 0.58, width: 0.39, y: 70),
                .init(id: "data", text: "", x: 0.03, width: 0.94, y: 159),
                .init(id: "bottom1", text: "", x: 0.195, width: 0.06, y: 76),
                .init(id: "bottom2", text: "", x: 0.745, width: 0.06, y: 76),
                .init(id: "top1", text: "", x: 0.195, width: 0.06, y: 134),
                .init(id: "top2", text: "", x: 0.745, width: 0.06, y: 134),
                .init(id: "result", text: "", x: 0, width: 1, y: 134, style: .label),
            ],
            steps: [
                .init(caption: "コンテナの中に保存したデータは、書き込み層に入ります。コンテナを止めて、もう一度起動しても、データは残ります。", events: [
                    .link(from: "db1", to: "layer1", .request),
                    .text("layer1", "注文100件"),
                    .mark(["layer1"], .note),
                    .text("result", "止めて、再起動しても残る"),
                ]),
                .init(caption: "バージョンを上げるときは、新しいイメージでコンテナを作り直します。古いコンテナと一緒に書き込み層も消え、データは空になります。", events: [
                    .text("db1", ""), .text("layer1", ""), .text("db2", "PostgreSQL"), .text("layer2", "書き込み層：空"),
                    .mark(["layer2"], .failure),
                    .text("result", "注文100件が消えた"),
                    .mark(["result"], .failure),
                ], startsNewPage: true, secondsPerEvent: 0.5),
                .init(caption: "ボリュームは、コンテナの外に置く保存場所です。データベースの保存先に割り当てると、書いたデータはボリュームに入ります。", events: [
                    .link(from: "bottom1", to: "top1", .request),
                    .text("data", "注文100件"),
                    .mark(["data"], .note),
                ], startsNewPage: true),
                .init(caption: "コンテナを消しても、ボリュームは残ります。新しいコンテナに同じボリュームを割り当てると、続きから使えます。", events: [
                    .text("db1", ""), .text("layer1", ""), .text("db2", "PostgreSQL"), .text("layer2", "書き込み層：空"),
                    .text("data", "注文100件"),
                    .link(from: "bottom2", to: "top2", .response),
                    .mark(["data"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.6),
            ]
        )
    )

    private static let stop = SequenceDiagram(
        participants: ["docker stop", "PID 1のプロセス"],
        steps: [
            .init(caption: "CMD node server.js と書くと、シェル（コマンドを受け付けるプログラム）がPID 1になり、SIGTERMをアプリに伝えません。", events: [
                .note(at: 1, "シェル（下でアプリが動く）"),
                .message(from: 0, to: 1, "SIGTERM", tone: .request),
                .note(at: 1, "アプリに伝えない", tone: .failure),
            ]),
            .init(caption: "アプリは動き続け、10秒後にSIGKILLで強制終了されます。処理中のリクエストは切れ、終わり方を示す終了コードは137です。", events: [
                .marker("10秒"),
                .message(from: 0, to: 1, "SIGKILL", tone: .failure),
                .note(at: 1, "強制終了（終了コード 137）", tone: .failure),
            ]),
            .init(caption: "CMD [\"node\", \"server.js\"] と書くと、アプリがPID 1になり、SIGTERMが直接届きます。処理中のリクエストを終えてから、自分で終了できます。", events: [
                .note(at: 1, "アプリ"),
                .message(from: 0, to: 1, "SIGTERM", tone: .request),
                .note(at: 1, "新しい接続を断り、残りを処理", tone: .response),
                .note(at: 1, "終了（終了コード 0）", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let memory: BlockDiagram = {
        // 1秒に20MBずつ確保するプログラムを、上限200MB・スワップなしで動かしたときの、コンテナのメモリ使用量
        let samples = [("1秒", 32), ("4秒", 93), ("7秒", 153), ("9秒", 193)]
        let left = 0.32, limit = 0.5
        func row(_ index: Int) -> CGFloat { 30 + CGFloat(index) * 32 }
        func show(_ index: Int) -> [BlockDiagram.Event] {
            [.text("name\(index)", "\(samples[index].0)  \(samples[index].1)MB"), .text("bar\(index)", " "), .mark(["bar\(index)"], .request)]
        }
        return BlockDiagram(
            blocks: [
                .init(id: "head", text: "経過時間と使用量", x: 0, width: 0.36, y: 0, style: .label),
                .init(id: "limit", text: "上限 200MB", x: left + limit - 0.15, width: 0.3, y: 0, style: .label),
                .init(id: "limitEnd", text: "", x: left + limit - 0.15, width: 0.3, y: row(5) - 6),
                .init(id: "result", text: "", x: 0, width: 1, y: row(5) - 4, style: .label),
                .init(id: "name4", text: "", x: 0, width: 0.3, y: row(4), style: .label),
                .init(id: "bar4", text: "", x: left, width: limit, y: row(4)),
            ] + samples.indices.flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "name\(index)", text: "", x: 0, width: 0.3, y: row(index), style: .label),
                    .init(id: "bar\(index)", text: "", x: left, width: limit * Double(samples[index].1) / 200, y: row(index)),
                ]
            },
            lines: [("limit", "limitEnd")],
            steps: [
                .init(caption: "docker run -m 200m で、メモリの上限を200MBにしました。動かすのは、1秒に20MBずつ使用量が増えるプログラムです。", events: show(0) + show(1), secondsPerEvent: 0.4),
                .init(caption: "使用量は増え続け、9秒で193MBになりました。アプリのログには、まだ何の異常も出ていません。", events: show(2) + show(3), secondsPerEvent: 0.4),
                .init(caption: "上限を超えようとすると、カーネルが強制終了します（OOMKilled：メモリ不足）。アプリは、エラーの記録も後始末もできません。", events: [
                    .text("name4", "10秒"),
                    .text("bar4", "SIGKILL"),
                    .mark(["name4", "bar4", "limit"], .failure),
                    .text("result", "終了コード 137、OOMKilled = true"),
                    .mark(["result"], .failure),
                ]),
            ]
        )
    }()
}
