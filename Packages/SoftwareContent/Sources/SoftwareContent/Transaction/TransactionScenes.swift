import KnowledgeUI
import SwiftUI

/// トランザクションの記事に差し込むアニメーション。動作は PostgreSQL 16 の READ COMMITTED で確かめたもの
enum TransactionScenes {
    static let all: [KnowledgeScene] = [
        atomicity.scene(id: "tx-atomicity"),
        isolation.scene(id: "tx-isolation"),
        lostUpdate.scene(id: "tx-lost-update"),
        rowLock.scene(id: "tx-row-lock"),
        optimistic.scene(id: "tx-optimistic"),
        uniqueness.scene(id: "tx-uniqueness"),
        deadlock.scene(id: "tx-deadlock"),
        deadlockPrevention.scene(id: "tx-deadlock-prevention"),
        longTransaction.scene(id: "tx-long"),
    ]

    private static let atomicity = SequenceDiagram(
        participants: ["アプリ", "データベース"],
        steps: [
            .init(caption: "口座1から300円を引き、口座2に足します。1つ目の更新の直後にアプリが止まると、300円が消えたままになります。", events: [
                .message(from: 0, to: 1, "口座1 - 300", tone: .request),
                .note(at: 1, "口座1: 700 / 口座2: 0"),
                .note(at: 0, "アプリが停止", tone: .failure),
                .note(at: 1, "300円が消えた", tone: .failure),
            ]),
            .init(caption: "2つの更新をトランザクションにまとめます。COMMITの前に接続が切れると、データベースが最初の更新も取り消します。", events: [
                .message(from: 0, to: 1, "BEGIN", tone: .request),
                .message(from: 0, to: 1, "口座1 - 300", tone: .request),
                .note(at: 0, "アプリが停止", tone: .failure),
                .note(at: 1, "取り消して 1000 / 0 に戻す", tone: .response),
            ], startsNewPage: true),
            .init(caption: "最後まで進んでCOMMITすると、2つの更新が同時に確定します。確定した内容は、直後にサーバーが落ちても失われません。", events: [
                .message(from: 0, to: 1, "BEGIN", tone: .request),
                .message(from: 0, to: 1, "口座1 - 300", tone: .request),
                .message(from: 0, to: 1, "口座2 + 300", tone: .request),
                .message(from: 0, to: 1, "COMMIT", tone: .request),
                .note(at: 1, "700 / 300 で確定", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let isolation = SequenceDiagram(
        participants: ["処理A", "データベース", "処理B"],
        steps: [
            .init(caption: "READ COMMITTEDで、処理Aが在庫を読みます。読んだ値は10でした。", events: [
                .message(from: 0, to: 1, "在庫を読む", tone: .request),
                .message(from: 1, to: 0, "10", tone: .response),
            ]),
            .init(caption: "処理Bが在庫を3に変えて確定しました。処理Aが同じトランザクションの中で読み直すと、今度は3が返ります。", events: [
                .message(from: 2, to: 1, "3に更新", tone: .request),
                .message(from: 2, to: 1, "COMMIT", tone: .request),
                .message(from: 0, to: 1, "もう一度読む", tone: .request),
                .message(from: 1, to: 0, "3", tone: .failure),
            ]),
            .init(caption: "REPEATABLE READでは、処理Aは最初に読んだ時点のデータを見続けます。処理Bが確定しても、読み直した値は10のままになります。", events: [
                .message(from: 0, to: 1, "在庫を読む", tone: .request),
                .message(from: 1, to: 0, "10", tone: .response),
                .message(from: 2, to: 1, "3に更新", tone: .request),
                .message(from: 2, to: 1, "COMMIT", tone: .request),
                .message(from: 0, to: 1, "もう一度読む", tone: .request),
                .message(from: 1, to: 0, "10", tone: .response),
            ], startsNewPage: true, secondsPerEvent: 0.8),
        ]
    )

    private static let lostUpdate = SequenceDiagram(
        participants: ["処理A", "データベース", "処理B"],
        steps: [
            .init(caption: "在庫が10個の商品を、2人が同時に1個ずつ買います。どちらの処理も、先に在庫を読み、10を受け取ります。", events: [
                .message(from: 0, to: 1, "在庫を読む", tone: .request),
                .message(from: 1, to: 0, "10", tone: .response),
                .message(from: 2, to: 1, "在庫を読む", tone: .request),
                .message(from: 1, to: 2, "10", tone: .response),
            ], secondsPerEvent: 0.7),
            .init(caption: "それぞれのアプリが10から1を引き、9を書き込みます。処理Bの書き込みが、処理Aの結果を上書きします。", events: [
                .message(from: 0, to: 1, "9に更新", tone: .request),
                .message(from: 2, to: 1, "9に更新", tone: .request),
                .note(at: 1, "在庫 9", tone: .failure),
            ]),
            .init(caption: "2個売れたのに、在庫は1個しか減っていません。どちらの処理にも、エラーは返りません。", events: [
                .note(at: 1, "正しい在庫は 8", tone: .response),
            ]),
        ]
    )

    private static let rowLock = SequenceDiagram(
        participants: ["処理A", "データベース", "処理B"],
        steps: [
            .init(caption: "処理Aは、FOR UPDATEを付けて在庫を読みます。この行はロックされ、処理Aが終わるまで、ほかの処理は更新もロックもできません。", events: [
                .message(from: 0, to: 1, "読んでロック", tone: .request),
                .message(from: 1, to: 0, "10", tone: .response),
            ]),
            .init(caption: "処理BもFOR UPDATEで読もうとすると、処理Aの終了を待ちます。", events: [
                .message(from: 2, to: 1, "読んでロック", tone: .request),
                .note(at: 2, "待つ", tone: .waiting),
            ]),
            .init(caption: "処理Aが9に更新して確定すると、処理Bが動き出します。処理Bが受け取るのは更新後の9なので、正しく8になります。", events: [
                .message(from: 0, to: 1, "9に更新", tone: .request),
                .message(from: 0, to: 1, "COMMIT", tone: .request),
                .message(from: 1, to: 2, "9", tone: .response),
                .message(from: 2, to: 1, "8に更新", tone: .request),
            ]),
        ]
    )

    private static let optimistic = SequenceDiagram(
        participants: ["担当者A", "データベース", "担当者B"],
        steps: [
            .init(caption: "2人が同じ商品の編集画面を開きました。画面には、内容と一緒に行のバージョン番号（version）を持たせておきます。", events: [
                .message(from: 1, to: 0, "version 1", tone: .response),
                .message(from: 1, to: 2, "version 1", tone: .response),
            ]),
            .init(caption: "担当者Aが保存します。versionが1のままなら更新し、2に進めます。条件に合う行が1件あり、保存できました。", events: [
                .message(from: 0, to: 1, "version=1なら", tone: .request),
                .note(at: 1, "更新 1件、version 2", tone: .response),
            ]),
            .init(caption: "担当者Bも、versionが1ならという条件で保存します。すでに2になっているため、更新は0件になります。アプリは競合を検出し、Bに知らせます。", events: [
                .message(from: 2, to: 1, "version=1なら", tone: .request),
                .note(at: 1, "更新 0件", tone: .failure),
                .message(from: 1, to: 2, "競合", tone: .failure),
            ]),
        ]
    )

    private static let uniqueness = SequenceDiagram(
        participants: ["処理A", "データベース", "処理B"],
        steps: [
            .init(caption: "1人1枚のクーポンを配ります。ボタンが2回押され、2つの処理が同時に「まだ持っていない」ことを確かめました。", events: [
                .message(from: 0, to: 1, "ある?", tone: .request),
                .message(from: 1, to: 0, "ない", tone: .response),
                .message(from: 2, to: 1, "ある?", tone: .request),
                .message(from: 1, to: 2, "ない", tone: .response),
            ], secondsPerEvent: 0.7),
            .init(caption: "どちらも追加に進むため、2枚になります。まだ存在しない行にはロックをかけられず、FOR UPDATEでは防げません。", events: [
                .message(from: 0, to: 1, "追加", tone: .request),
                .message(from: 2, to: 1, "追加", tone: .request),
                .note(at: 1, "クーポンが2枚", tone: .failure),
            ]),
            .init(caption: "利用者の列に一意制約を付けると、データベースが2件目を拒否します。確認と追加の間に割り込まれても、重複しません。", events: [
                .message(from: 0, to: 1, "追加", tone: .request),
                .note(at: 1, "1枚目を登録", tone: .response),
                .message(from: 2, to: 1, "追加", tone: .request),
                .message(from: 1, to: 2, "重複エラー", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let deadlock = SequenceDiagram(
        participants: ["処理A", "データベース", "処理B"],
        steps: [
            .init(caption: "処理Aは口座1から口座2へ、処理Bは口座2から口座1へ送金します。それぞれが、最初の口座の行をロックしました。", events: [
                .message(from: 0, to: 1, "口座1を更新", tone: .request),
                .message(from: 2, to: 1, "口座2を更新", tone: .request),
            ]),
            .init(caption: "次に、互いに相手がロックしている行を更新しようとします。どちらも相手が終わるのを待ち、先に進めません。", events: [
                .message(from: 0, to: 1, "口座2を更新", tone: .request),
                .note(at: 0, "Bを待つ", tone: .waiting),
                .message(from: 2, to: 1, "口座1を更新", tone: .request),
                .note(at: 2, "Aを待つ", tone: .waiting),
            ]),
            .init(caption: "データベースは、この状態を検出して片方を失敗させます。失敗した側のロックが外れ、もう片方は進めます。", events: [
                .message(from: 1, to: 0, "deadlock", tone: .failure),
                .message(from: 1, to: 2, "更新できた", tone: .response),
            ]),
        ]
    )

    private static let deadlockPrevention = SequenceDiagram(
        participants: ["処理A", "データベース", "処理B"],
        steps: [
            .init(caption: "どの処理も、口座の番号の小さい順にロックすると決めます。先に来た処理Aが、口座1をロックします。", events: [
                .message(from: 0, to: 1, "口座1をロック", tone: .request),
                .note(at: 1, "1 → 2 の順", tone: .response),
            ]),
            .init(caption: "口座2から1へ送金する処理Bも、口座1からロックします。最初の行で待つため、口座2はまだロックしていません。", events: [
                .message(from: 2, to: 1, "口座1をロック", tone: .request),
                .note(at: 2, "Aを待つ", tone: .waiting),
            ]),
            .init(caption: "処理Aは、だれにも邪魔されずに口座2もロックし、確定できます。", events: [
                .message(from: 0, to: 1, "口座2をロック", tone: .request),
                .message(from: 0, to: 1, "COMMIT", tone: .request),
            ]),
            .init(caption: "処理Aが終わると、処理Bが口座1、口座2の順にロックして進みます。待つ向きが1方向なので、互いに待つことはありません。", events: [
                .message(from: 1, to: 2, "口座1、口座2", tone: .response),
                .note(at: 2, "続きを実行", tone: .response),
            ]),
        ]
    )

    private static let longTransaction: TimelineDiagram = {
        let lock = Color.orange
        func waiting(_ start: Double, _ end: Double) -> TimelineDiagram.Segment {
            .init(start: start, end: end, label: "ロック待ち", color: DiagramTone.waiting.color, style: .waiting)
        }
        return TimelineDiagram(
            groups: [
                .init(title: "トランザクションの中でAPIを呼ぶ", lanes: [
                    .init(name: "処理A", segments: [
                        .init(start: 0, end: 6, label: "更新", color: lock),
                        .init(start: 6, end: 66, label: "決済APIの応答待ち（ロック中）", color: lock),
                        .init(start: 66, end: 72, label: "確定", color: lock),
                    ]),
                    .init(name: "処理B", segments: [waiting(10, 72), .init(start: 72, end: 80, label: "更新", color: .blue)]),
                ]),
                .init(title: "APIを呼ぶ前に確定する", lanes: [
                    .init(name: "処理A", segments: [
                        .init(start: 0, end: 10, label: "受付", color: lock),
                        .init(start: 10, end: 70, label: "決済APIの応答待ち", color: .green),
                        .init(start: 70, end: 80, label: "結果", color: lock),
                    ]),
                    .init(name: "処理B", segments: [.init(start: 10, end: 20, label: "更新", color: .blue)]),
                ]),
            ],
            steps: [
                .init(caption: "処理Aが行を更新し、確定しないまま決済のAPIを呼びます。応答を待つ間も、行のロックは続きます。", group: 0, until: 40, motion: 2),
                .init(caption: "同じ行を更新する処理Bは、APIの応答が返り、処理Aが確定するまで進めません。APIが遅れるほど、待つ処理が増えます。", group: 0, until: 80, motion: 2),
                .init(caption: "「受付済み」として先に確定し、APIはトランザクションの外で呼びます。ロックは短く済み、処理Bはすぐに更新できます。", group: 1, until: 80, motion: 3),
            ],
            end: 80,
            axisLabel: "経過時間（模式図）"
        )
    }()
}
