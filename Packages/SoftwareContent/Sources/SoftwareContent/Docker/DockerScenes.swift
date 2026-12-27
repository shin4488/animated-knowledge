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
        stop,
        memory.scene(id: "docker-memory"),
    ]

    private static let why = RegionDiagram(
        regions: [
            .init(title: "自分のPC", x: 0, width: 0.44, y: 30, height: 126),
            .init(title: "サーバー", x: 0.56, width: 0.44, y: 30, height: 126),
            .init(title: "イメージ", x: 0.02, width: 0.4, y: 52, height: 98, steps: 1 ... 2, tones: [1: .request, 2: .request]),
            .init(title: "同じイメージ", x: 0.58, width: 0.4, y: 52, height: 98, steps: 2 ... 2, tones: [2: .response]),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "state1", text: "", x: 0.04, width: 0.36, y: 50, style: .label),
                .init(id: "code1", text: "アプリのコード", x: 0.04, width: 0.36, y: 76),
                .init(id: "node1", text: "実行環境\nNode.js 24", x: 0.04, width: 0.36, y: 106, lines: 2),
                .init(id: "state2", text: "", x: 0.6, width: 0.36, y: 50, style: .label),
                .init(id: "code2", text: "", x: 0.6, width: 0.36, y: 76),
                .init(id: "node2", text: "", x: 0.6, width: 0.36, y: 106, lines: 2),
                // イメージの枠どうしを矢印で結ぶ
                .init(id: "image1", text: "", x: 0.02, width: 0.4, y: 88),
                .init(id: "image2", text: "", x: 0.58, width: 0.4, y: 88),
                .init(id: "result", text: "", x: 0, width: 1, y: 164, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "コードが同じでも、動かないことがあります。", events: [
                    .text("title", "コードだけを渡す場合"), .text("node2", "実行環境\nNode.js 22"),
                    .together([.mark(["code1", "node1"], .response), .text("state1", "動く", .response)]),
                    .together([.link(from: "code1", to: "code2", .request, label: "渡す"), .text("code2", "アプリのコード", .request)]),
                    .together([.mark(["node2"], .failure), .text("state2", "エラー", .failure)]),
                    .text("result", "サーバーのNode.jsが古く、使った関数がない\nRegExp.escape is not a function", .failure),
                ], startsNewPage: true),
                .init(caption: "動かすのに必要なものを、まとめて用意します。", events: [
                    .text("title", "イメージで渡す場合"),
                    .mark(["code1", "node1"], .request),
                    .text("result", "コード、実行環境、ライブラリ、OSのファイルを\n1つのイメージにまとめる", .request),
                ], startsNewPage: true),
                .init(caption: "渡した先でも、同じ環境で動きます。", events: [
                    .together([
                        .link(from: "image1", to: "image2", .request, label: "渡す"),
                        .text("code2", "アプリのコード", .response), .text("node2", "実行環境\nNode.js 24", .response),
                    ]),
                    .text("result", "PCと同じように動く\n（サーバーに、Node.jsを入れなくてよい）", .response),
                ]),
            ]
        )
    )

    private static let image = RegionDiagram(
        regions: [
            .init(title: "イメージ（起動の元）", x: 0, width: 0.56, y: 0, height: 116),
            .init(title: "コンテナ1", x: 0, width: 0.47, y: 160, height: 146, steps: 1 ... 2),
            .init(title: "コンテナ2", x: 0.53, width: 0.47, y: 160, height: 146, steps: 2 ... 2),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "app", text: "", x: 0.03, width: 0.5, y: 24),
                .init(id: "node", text: "", x: 0.03, width: 0.5, y: 53),
                .init(id: "os", text: "", x: 0.03, width: 0.5, y: 82),
                .init(id: "imageNote", text: "", x: 0.6, width: 0.4, y: 37, style: .note, lines: 3),
                .init(id: "from1", text: "", x: 0.1, width: 0.27, y: 90),
                .init(id: "to1", text: "", x: 0.1, width: 0.27, y: 160),
                // 矢印の先が「コンテナ2」の文字に重ならないよう、右へ広げる
                .init(id: "from2", text: "", x: 0.3, width: 0.24, y: 90),
                .init(id: "to2", text: "", x: 0.53, width: 0.6, y: 160),
                .init(id: "result", text: "", x: 0, width: 1, y: 314, style: .note, lines: 2),
            ] + ["1", "2"].flatMap { index -> [BlockDiagram.Block] in
                let x = index == "1" ? 0.03 : 0.56
                return [
                    .init(id: "process\(index)", text: "", x: x, width: 0.41, y: 184),
                    .init(id: "layer\(index)", text: "", x: x, width: 0.41, y: 244),
                    .init(id: "shared\(index)", text: "", x: x, width: 0.41, y: 273),
                ]
            },
            steps: [
                .init(caption: "イメージは、必要なファイルのまとまりです。", events: [
                    .text("os", "OSのファイル", .request), .text("node", "Node.js", .request), .text("app", "アプリ", .request),
                    .text("imageNote", "3つの層を\n下から重ねたもの\n後から変更できない"),
                ]),
                .init(caption: "書き込めるのは、コンテナごとの層だけです。", events: [
                    .together([
                        .link(from: "from1", to: "to1", .request, label: "起動"),
                        .text("process1", "動いているアプリ", .response), .text("shared1", "イメージの層"),
                    ]),
                    .text("layer1", "書き込み層：空", .note),
                    .together([.link(from: "process1", to: "layer1", .note, label: "log.txtを書く"), .text("layer1", "書き込み層：log.txt", .note)]),
                ]),
                .init(caption: "同じイメージから、いくつでも起動できます。", events: [
                    .together([
                        .link(from: "from2", to: "to2", .request, label: "起動"),
                        .text("process2", "動いているアプリ", .response), .text("shared2", "イメージの層"),
                    ]),
                    .text("layer2", "書き込み層：空", .note),
                    .text("result", "コンテナ1が書いたlog.txtは\nイメージにも、コンテナ2にもない"),
                ]),
            ]
        )
    )

    private static let process = RegionDiagram(
        regions: [
            .init(title: "ホスト（コンテナを動かすLinuxのマシン）", x: 0, width: 1, y: 0, height: 222),
            .init(title: "コンテナ1", x: 0.03, width: 0.455, y: 26, height: 86, tones: [2: .failure]),
            .init(title: "コンテナ2", x: 0.515, width: 0.455, y: 26, height: 86, tones: [2: .response]),
        ],
        blocks: BlockDiagram(
            blocks: ["1", "2"].flatMap { index -> [BlockDiagram.Block] in
                let x = index == "1" ? 0.03 : 0.515
                return [
                    .init(id: "p\(index)", text: index == "1" ? "node server.js" : "postgres", x: x + 0.03, width: 0.395, y: 50),
                    .init(id: "in\(index)", text: "", x: x + 0.01, width: 0.435, y: 80, style: .label),
                    .init(id: "from\(index)", text: "", x: x + 0.04, width: 0.02, y: 86),
                    .init(id: "to\(index)", text: "", x: x + 0.04, width: 0.02, y: 186),
                    .init(id: "out\(index)", text: "", x: x + 0.08, width: 0.375, y: 128, style: .label, lines: 2),
                ]
            } + [
                .init(id: "kernel", text: "カーネル（OSの中核）", x: 0.03, width: 0.94, y: 186),
                .init(id: "result", text: "", x: 0, width: 1, y: 230, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "コンテナは、ホストの中で動くプロセスです。", events: [
                    .together([.mark(["p1", "p2"], .response), .text("in1", "ホストのプロセス", .response), .text("in2", "ホストのプロセス", .response)]),
                    .together([
                        .link(from: "from1", to: "to1", .request), .link(from: "from2", to: "to2", .request),
                        .text("kernel", "1つのカーネル（OSの中核）を、一緒に使う", .request),
                    ]),
                    .text("result", "OSごと動かす仮想マシンと違い\nホストのカーネルをそのまま使う", .request),
                ]),
                .init(caption: "ただし、見える範囲は分けられています。", events: [
                    .text("out1", "ホストから見ると\nPID 10032"),
                    .text("in1", "中から見ると PID 1", .note),
                    .text("out2", "ホストから見ると\nPID 9955"),
                    .text("in2", "中から見ると PID 1", .note),
                    .text("result", "PID（プロセスの番号）も、ファイルも\nネットワークも、コンテナごとに別", .note),
                ]),
                .init(caption: "コンテナは、PID 1と一緒に止まります。", events: [
                    .together([.mark(["p1"], .failure), .text("in1", "PID 1 が終了", .failure)]),
                    .text("out1", "→ コンテナ1も\n止まる", .failure),
                    .together([.mark(["p2"], .response), .text("in2", "動き続ける", .response)]),
                    .text("result", "PID 1が動いている間だけ\nコンテナも動く", .note),
                ]),
            ]
        )
    )

    private static let cache: BlockDiagram = {
        let width = 0.56
        func run(_ index: Int, _ status: String, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.mark(["line\(index)"], tone), .text("status\(index)", status, tone)])
        }
        func title(_ order: String, _ build: String) -> BlockDiagram.Event { .text("title", "\(order)\n\(build)") }
        let lines = [
            "FROM node:24-slim\n元にするイメージ", "COPY package*.json ./\nパッケージの一覧だけ", "RUN npm ci\nパッケージを入れる", "COPY . .\nコードを全部コピー",
        ]
        let codeFirst: [BlockDiagram.Event] = [.text("line0", lines[0]), .text("line1", lines[3]), .text("line2", lines[2])]
        let listFirst = lines.indices.map { BlockDiagram.Event.text("line\($0)", lines[$0]) }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label, lines: 2),
                .init(id: "resultA", text: "", x: 0, width: 1, y: 188, style: .note),
                .init(id: "resultB", text: "", x: 0, width: 1, y: 234, style: .note),
            ] + lines.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 48 + CGFloat(index) * 46
                return [
                    .init(id: "line\(index)", text: "", x: 0, width: width, y: y, lines: 2),
                    .init(id: "status\(index)", text: "", x: width + 0.01, width: 0.43, y: y, style: .label, lines: 2),
                ]
            },
            steps: [
                .init(caption: "上から順に実行し、結果を1行ごとに残します。", events: [
                    title("先にコードをコピーするDockerfile（作る手順）", "1回目のビルド（イメージを作る）")] + codeFirst + [
                    run(0, "実行した結果を\n層として残す", .request), run(1, "実行した結果を\n層として残す", .request), run(2, "実行した結果を\n層として残す", .request),
                ], startsNewPage: true),
                .init(caption: "変わった行から下は、全部やり直しです。", events: [
                    title("先にコードをコピーするDockerfile（作る手順）", "コードを1行直して、もう一度ビルド")] + codeFirst + [
                    run(0, "前回の結果を使う\n（キャッシュ）", .response),
                    run(1, "コードが変わった\n→ やり直し", .failure),
                    run(2, "上が変わったので\nここもやり直し", .failure),
                    .text("resultA", "直すたびに、パッケージを全部入れ直す", .failure),
                ], startsNewPage: true),
                .init(caption: "よく変わるコードを、最後にコピーします。", events: [
                    title("コードを最後にコピーするDockerfile（作る手順）", "1回目のビルド（イメージを作る）")] + listFirst + [
                    .together(lines.indices.map { run($0, "実行した結果を\n層として残す", .request) }),
                ], startsNewPage: true),
                .init(caption: "変わった行が下にあるので、やり直しが減ります。", events: [
                    title("コードを最後にコピーするDockerfile（作る手順）", "コードを1行直して、もう一度ビルド")] + listFirst + [
                    run(0, "前回の結果を使う", .response),
                    run(1, "一覧は同じ\n→ 前回の結果を使う", .response),
                    run(2, "上も同じ\n→ 前回の結果を使う", .response),
                    run(3, "コードが変わった\n→ やり直し", .request),
                    .text("resultB", "最後のコピーだけで終わる", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let publish = RegionDiagram(
        regions: [
            .init(title: "ホスト（自分のPC）", x: 0, width: 0.43, y: 30, height: 140),
            .init(title: "コンテナ", x: 0.57, width: 0.43, y: 30, height: 140),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "browser", text: "ブラウザ", x: 0.02, width: 0.39, y: 54),
                .init(id: "hostPort", text: "", x: 0.02, width: 0.39, y: 124, lines: 2),
                .init(id: "containerPort", text: "", x: 0.59, width: 0.39, y: 124, lines: 2),
                .init(id: "app", text: "", x: 0.59, width: 0.39, y: 54, lines: 2),
                .init(id: "result", text: "", x: 0, width: 1, y: 178, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "コンテナのネットワークは、ホストと別です。", events: [
                    .text("title", "ポートを公開しない場合"),
                    .text("app", "アプリ\n3000番で待つ"), .text("hostPort", "localhost\n3000番"), .text("containerPort", "コンテナの\n3000番"),
                    .mark(["app"], .response),
                    .together([.link(from: "browser", to: "hostPort", .request, label: "開く"), .mark(["hostPort"], .request)]),
                    .link(from: "hostPort", to: "containerPort", .failure, isBlocked: true),
                    .text("result", "ネットワークが別なので、コンテナに届かない\nConnection refused（接続を拒否）", .failure),
                ], startsNewPage: true),
                .init(caption: "公開すると、ホストのポートから転送されます。", events: [
                    .text("title", "-p 8080:3000 を付けて起動した場合"),
                    .text("app", "アプリ\n3000番で待つ"), .text("hostPort", "localhost\n8080番"), .text("containerPort", "コンテナの\n3000番"),
                    .together([.link(from: "browser", to: "hostPort", .request, label: "開く"), .mark(["hostPort"], .request)]),
                    .together([.link(from: "hostPort", to: "containerPort", .request, label: "転送"), .mark(["containerPort"], .request)]),
                    .together([.link(from: "containerPort", to: "app", .response), .mark(["app"], .response)]),
                    .text("result", "接続できる\n-p は「ホストの番号:コンテナの番号」の順", .response),
                ], startsNewPage: true),
                .init(caption: "転送は届いても、アプリが受け取れません。", events: [
                    .text("title", "アプリが127.0.0.1で待っている場合"),
                    .text("app", "アプリ\n127.0.0.1で待つ"), .text("hostPort", "localhost\n8080番"), .text("containerPort", "コンテナのIP\n172.17.0.2:3000"),
                    .link(from: "browser", to: "hostPort", .request, label: "開く"),
                    .together([.link(from: "hostPort", to: "containerPort", .request, label: "転送"), .mark(["containerPort"], .request)]),
                    .together([.link(from: "containerPort", to: "app", .failure, isBlocked: true), .mark(["app"], .failure)]),
                    .text("result", "127.0.0.1は、コンテナの中からしか届かない\nConnection reset by peer（切断）", .failure),
                ], startsNewPage: true),
                .init(caption: "0.0.0.0は、すべてのアドレスで待つ指定です。", events: [
                    .text("title", "アプリが0.0.0.0で待っている場合"),
                    .text("app", "アプリ\n0.0.0.0で待つ"), .text("hostPort", "localhost\n8080番"), .text("containerPort", "コンテナのIP\n172.17.0.2:3000"),
                    .link(from: "browser", to: "hostPort", .request, label: "開く"),
                    .link(from: "hostPort", to: "containerPort", .request, label: "転送"),
                    .together([.link(from: "containerPort", to: "app", .response), .mark(["app"], .response)]),
                    .text("result", "どのアドレスに届いた通信も受け取り\n接続できる", .response),
                ], startsNewPage: true),
            ]
        )
    )

    private static let localhost = RegionDiagram(
        regions: [
            .init(title: "作ったネットワーク（初期設定とは別）", x: 0, width: 1, y: 28, height: 172, steps: 0 ... 2),
            .init(title: "初期設定のネットワーク", x: 0, width: 1, y: 28, height: 172, steps: 3 ... 3, tones: [3: .failure]),
            .init(title: "appコンテナ", x: 0.02, width: 0.42, y: 52, height: 142),
            .init(title: "dbコンテナ", x: 0.56, width: 0.42, y: 52, height: 142),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "app", text: "アプリ", x: 0.04, width: 0.38, y: 76, lines: 2),
                .init(id: "self", text: "", x: 0.04, width: 0.38, y: 148, lines: 2),
                .init(id: "db", text: "PostgreSQL\n5432番で待つ", x: 0.58, width: 0.38, y: 76, lines: 2),
                .init(id: "docker", text: "", x: 0.02, width: 0.42, y: 218, lines: 2),
                .init(id: "dockerNote", text: "", x: 0.47, width: 0.53, y: 218, style: .note, lines: 2),
                .init(id: "resultA", text: "", x: 0, width: 1, y: 208, style: .note, lines: 2),
                .init(id: "resultB", text: "", x: 0, width: 1, y: 266, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "localhostは、アプリがいるコンテナを指します。", events: [
                    .text("title", "localhostにつなぐ場合"), .text("app", "アプリ\n接続先はlocalhost"), .text("self", "自分の\n5432番"),
                    .mark(["db"], .response),
                    .link(from: "app", to: "self", .request, label: "自分につなぐ"),
                    .text("self", "5432番で\n待つものがない", .failure),
                    .text("resultA", "自分の中を探すので、dbコンテナに届かない\nECONNREFUSED（接続を拒否）", .failure),
                ], startsNewPage: true),
                .init(caption: "コンテナの名前を、接続先に書きます。", events: [
                    .text("title", "名前 db でつなぐ場合"), .text("app", "アプリ\n接続先はdb"),
                    .together([.link(from: "app", to: "docker", .request, label: "dbはどこ？"), .text("docker", "Docker", .request)]),
                    .together([.text("docker", "Docker\ndb → 172.23.0.2", .response), .text("dockerNote", "このネットワークでは\n名前をIPアドレスに変える", .response)]),
                    .together([.link(from: "app", to: "db", .response, label: "接続"), .mark(["db"], .response)]),
                ], startsNewPage: true),
                .init(caption: "ポートの公開は、ホストから使うときだけです。", events: [
                    .text("resultB", "同じネットワークのコンテナどうしなら\n-p（ポートの公開）は要らない", .response),
                ]),
                .init(caption: "初期設定のままでは、名前を使えません。", events: [
                    .text("title", "docker runで、別々に起動した場合"), .text("app", "アプリ\n接続先はdb"),
                    .together([.link(from: "app", to: "docker", .request, label: "dbはどこ？"), .text("docker", "Docker", .request)]),
                    .together([.text("docker", "Docker\n分からない", .failure), .text("dockerNote", "初期設定のネットワークは\n名前を扱わない", .failure)]),
                    .text("resultB", "docker network createで作ったネットワークを\n両方のコンテナに指定すると、名前を使える", .response),
                ], startsNewPage: true),
            ]
        )
    )

    private static let volume = RegionDiagram(
        regions: [
            .init(title: "コンテナ", x: 0, width: 0.45, y: 30, height: 126, steps: 0 ... 0),
            .init(title: "古いコンテナ", x: 0, width: 0.45, y: 30, height: 126, steps: 1 ... 1, tones: [1: .failure]),
            .init(title: "新しいコンテナ", x: 0.55, width: 0.45, y: 30, height: 126, steps: 1 ... 1),
            .init(title: "コンテナ", x: 0, width: 0.45, y: 30, height: 56, steps: 2 ... 2),
            .init(title: "古いコンテナ", x: 0, width: 0.45, y: 30, height: 56, steps: 3 ... 3, tones: [3: .failure]),
            .init(title: "新しいコンテナ", x: 0.55, width: 0.45, y: 30, height: 56, steps: 3 ... 3, tones: [3: .response]),
            .init(title: "ボリューム（コンテナの外の保存場所）", x: 0, width: 1, y: 126, height: 60, steps: 2 ... 3, isTitleAtBottom: true),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "title", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "db1", text: "", x: 0.03, width: 0.39, y: 54),
                .init(id: "layer1", text: "", x: 0.03, width: 0.39, y: 110, lines: 2),
                .init(id: "db2", text: "", x: 0.58, width: 0.39, y: 54),
                .init(id: "layer2", text: "", x: 0.58, width: 0.39, y: 110, lines: 2),
                .init(id: "data", text: "", x: 0.03, width: 0.94, y: 134),
                .init(id: "slot1", text: "", x: 0.03, width: 0.39, y: 134),
                .init(id: "slot2", text: "", x: 0.58, width: 0.39, y: 134),
                .init(id: "result", text: "", x: 0, width: 1, y: 194, style: .note, lines: 2),
            ],
            steps: [
                .init(caption: "データは、コンテナの書き込み層に入ります。", events: [
                    .text("title", "コンテナの中に保存する場合"), .text("db1", "アプリ"), .text("layer1", "書き込み層\n空"),
                    .together([.link(from: "db1", to: "layer1", .request, label: "保存する"), .text("layer1", "書き込み層\n注文100件", .note)]),
                    .text("result", "止めて、もう一度起動しても残る", .response),
                ], startsNewPage: true),
                .init(caption: "コンテナを作り直すと、データは消えます。", events: [
                    .text("title", "新しいバージョンのコンテナに作り直すと"), .text("db1", "アプリ"), .text("layer1", "書き込み層\n注文100件"),
                    .together([.text("db1", "削除", .failure), .text("layer1", "書き込み層\n一緒に消える", .failure)]),
                    .together([.text("db2", "アプリ", .request), .text("layer2", "書き込み層\n空", .failure)]),
                    .text("result", "注文100件がなくなる", .failure),
                ], startsNewPage: true),
                .init(caption: "データの保存先を、コンテナの外にします。", events: [
                    .text("title", "ボリュームに保存する場合"), .text("db1", "アプリ"), .text("data", " "),
                    .together([.link(from: "db1", to: "slot1", .request, label: "保存する"), .text("data", "注文100件", .note)]),
                ], startsNewPage: true),
                .init(caption: "作り直しても、続きから使えます。", events: [
                    .text("title", "新しいバージョンのコンテナに作り直しても"), .text("db1", "アプリ"), .text("data", "注文100件"),
                    .text("db1", "削除", .failure),
                    .text("data", "注文100件（残る）", .response),
                    .together([.link(from: "slot2", to: "db2", .response, label: "同じものを割り当てる"), .text("db2", "アプリ", .response)]),
                    .text("result", "注文100件を、そのまま使える", .response),
                ], startsNewPage: true),
            ]
        )
    )

    /// 書き方によって、`SIGTERM` を受け取るプロセスが変わるため、参加者の違う2つの図を続けて見せる
    private static let stop = KnowledgeScene.joined(id: "docker-stop", [
        SequenceDiagram(
            participants: ["docker stop\n止めるコマンド", "シェル（PID 1）\nコマンドを動かす", "アプリ\nリクエストを処理中"],
            steps: [
                .init(caption: "シェルは、終了の通知をアプリに伝えません。", events: [
                    .marker("CMD node server.js と書いた場合"),
                    .note(at: 1, "シェルが先に動き\nアプリを起動する"),
                    .message(from: 0, to: 1, "SIGTERM", detail: "終了してほしい", tone: .request),
                    .note(at: 1, "アプリに伝えない", tone: .failure),
                    .note(at: 2, "知らずに動き続ける", tone: .waiting),
                ]),
                .init(caption: "待っても終わらないので、強制的に止められます。", events: [
                    .marker("10秒（初期値）待っても終わらない"),
                    .message(from: 0, to: 1, "SIGKILL", detail: "強制終了", tone: .failure),
                    .note(at: 2, "一緒に強制終了\n処理中のリクエストが切れる", tone: .failure),
                    .note(at: 1, "終了コード 137", tone: .failure),
                ]),
            ]
        ),
        SequenceDiagram(
            participants: ["docker stop\n止めるコマンド", "アプリ（PID 1）\nリクエストを処理中"],
            steps: [
                .init(caption: "通知が届くので、アプリが自分で終われます。", events: [
                    .marker(#"CMD ["node", "server.js"] と書いた場合"#),
                    .note(at: 1, "シェルを通さず、直接動く\nSIGTERMの処理を書いてある"),
                    .message(from: 0, to: 1, "SIGTERM", detail: "終了してほしい", tone: .request),
                    .note(at: 1, "新しい接続を断り\n処理中のリクエストを終える", tone: .response),
                    .note(at: 1, "自分で終了\n終了コード 0", tone: .response),
                ]),
            ]
        ),
    ].map { $0.scene(id: "docker-stop") })

    private static let memory: BlockDiagram = {
        // 1秒に20MBずつ確保するプログラムを、上限200MB・スワップなしで動かしたときの、コンテナのメモリ使用量
        let samples = [("1秒", 32), ("4秒", 93), ("7秒", 153), ("9秒", 193)]
        let left = 0.32, limit = 0.5
        func row(_ index: Int) -> CGFloat { 88 + CGFloat(index) * 32 }
        func show(_ index: Int) -> BlockDiagram.Event {
            .together([.text("name\(index)", "\(samples[index].0)後 \(samples[index].1)MB"), .text("bar\(index)", " ", .request)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "docker run -m 200m --memory-swap 200m\n上限200MB、ディスクでの代用（スワップ）なし\nアプリの使用量は、1秒に20MBずつ増える", x: 0, width: 1, y: 0, style: .label, lines: 3),
                .init(id: "head", text: "メモリの使用量", x: 0, width: 0.36, y: 60, style: .label),
                .init(id: "limit", text: "上限 200MB", x: left + limit - 0.15, width: 0.3, y: 60, style: .label),
                .init(id: "limitEnd", text: "", x: left + limit - 0.15, width: 0.3, y: row(5) - 4),
                .init(id: "result", text: "", x: 0, width: 1, y: row(5) - 2, style: .note, lines: 3),
                .init(id: "name4", text: "", x: 0, width: 0.31, y: row(4), style: .label),
                .init(id: "bar4", text: "", x: left, width: limit, y: row(4)),
            ] + samples.indices.flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "name\(index)", text: "", x: 0, width: 0.31, y: row(index), style: .label),
                    .init(id: "bar\(index)", text: "", x: left, width: limit * Double(samples[index].1) / 200, y: row(index)),
                ]
            },
            lines: [("limit", "limitEnd")],
            steps: [
                .init(caption: "コンテナが使えるメモリに、上限を付けました。", events: [
                    .together([.mark(["limit"], .note), .text("result", "上限がないと、1つがメモリを使い切って\nほかを止めることがある", .note)]), show(0), show(1),
                ]),
                .init(caption: "上限に近づいても、アプリは気付きません。", events: [
                    show(2), show(3), .text("result", "アプリのログには、まだ異常が出ない"),
                ]),
                .init(caption: "上限を超えようとすると、カーネルが止めます。", events: [
                    .together([.text("name4", "10秒後", .failure), .text("bar4", "カーネルがSIGKILLで止める", .failure), .mark(["limit"], .failure)]),
                    .text("result", "エラーの記録も、後始末もできない\n終了コード 137（128＋SIGKILLの番号9）\nOOMKilled = true（メモリ不足で停止）", .failure),
                ]),
            ]
        )
    }()
}
