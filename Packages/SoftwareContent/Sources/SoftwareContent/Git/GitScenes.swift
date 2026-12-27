import KnowledgeUI
import SwiftUI

/// Git の記事に差し込むアニメーション。動作は、Git 2.37 の練習用リポジトリで確かめたもの
enum GitScenes {
    static let all: [KnowledgeScene] = [
        why.scene(id: "git-why"),
        snapshot.scene(id: "git-snapshot"),
        areas.scene(id: "git-areas"),
        branch.scene(id: "git-branch"),
        merge.scene(id: "git-merge"),
        rebase.scene(id: "git-rebase"),
        conflict.scene(id: "git-conflict"),
        undo.scene(id: "git-undo"),
        reflog.scene(id: "git-reflog"),
        push.scene(id: "git-push"),
        lease.scene(id: "git-lease"),
    ]

    private static let why = BlockDiagram(
        blocks: [
            .init(id: "title", text: "共有フォルダのファイルを、直接書き換える場合", x: 0, width: 1, y: 0, style: .label),
            .init(id: "a", text: "田中", x: 0, width: 0.45, y: 28, lines: 2),
            .init(id: "b", text: "鈴木", x: 0.55, width: 0.45, y: 28, lines: 2),
            .init(id: "file", text: "共有フォルダのapp.js\n元の内容", x: 0.18, width: 0.64, y: 118, lines: 2),
            .init(id: "note", text: "", x: 0, width: 1, y: 170, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "2人が、同じファイルを開いて直します。", events: [
                .together([.link(from: "file", to: "a", .request, label: "開く"), .link(from: "file", to: "b", .request, label: "開く")]),
                .text("a", "田中\n＋ログインの修正", .note),
                .text("b", "鈴木\n＋検索の追加", .note),
                .text("note", "2人とも、元の内容に書き足している"),
            ]),
            .init(caption: "後から保存した内容で、上書きされます。", events: [
                .text("a", "田中\n＋ログインの修正"), .text("b", "鈴木\n＋検索の追加"),
                .together([.link(from: "a", to: "file", .request, label: "保存"), .text("file", "共有フォルダのapp.js\nログインの修正入り", .request)]),
                .together([.link(from: "b", to: "file", .failure, label: "上書き"), .text("file", "共有フォルダのapp.js\n検索の追加だけ", .failure)]),
                .together([.mark(["a"], .failure), .text("note", "鈴木は、修正前の内容に書き足していた\n→ 田中の修正が消える", .failure)]),
            ], startsNewPage: true),
            .init(caption: "Gitでは、変更を1つずつ記録します。", events: [
                .text("title", "Gitに、変更を記録する場合"),
                .text("a", "田中\n＋ログインの修正"), .text("b", "鈴木\n＋検索の追加"), .text("file", "app.js\n元の内容"),
                .text("a", "田中のコミット\n＋ログインの修正", .request),
                .text("b", "鈴木のコミット\n＋検索の追加", .request),
                .text("note", "コミット＝変更の記録\n2人の変更が、別々に残る"),
            ], startsNewPage: true),
            .init(caption: "2つの記録を合わせると、両方が入ります。", events: [
                .together([
                    .link(from: "a", to: "file", .response, label: "合わせる"), .link(from: "b", to: "file", .response, label: "合わせる"),
                    .text("file", "app.js\nログインの修正と検索の追加", .response),
                ]),
                .text("note", "いつ、だれが、なぜ変えたかも残り\n前の状態にも戻せる", .response),
            ]),
        ]
    )

    private static let snapshot: BlockDiagram = {
        let x = [0.0, 0.37, 0.74]
        func column(_ index: Int) -> [BlockDiagram.Block] {
            ["commit", "app", "readme"].enumerated().map { row, name in
                .init(id: "\(name)\(index)", text: "", x: x[index], width: 0.26, y: [10, 50, 82][row])
            }
        }
        return BlockDiagram(
            blocks: (0 ..< 3).flatMap(column) + [
                .init(id: "note", text: "", x: 0, width: 1, y: 120, style: .note, lines: 2),
                .init(id: "files", text: "", x: 0.22, width: 0.56, y: 146, lines: 2),
                .init(id: "filesNote", text: "", x: 0, width: 1, y: 192, style: .note),
            ],
            steps: [
                .init(caption: "最初のコミットを作ります。", events: [
                    .text("commit0", "コミットA"),
                    .together([.text("app0", "app.js v1", .request), .text("readme0", "README v1", .request)]),
                    .text("note", "その時点の全ファイルを記録し\n内容から計算した、40桁のIDを付ける"),
                ]),
                .init(caption: "app.jsを直して、コミットします。", events: [
                    .text("commit1", "コミットB"),
                    .text("app1", "app.js v2", .request),
                    .together([.link(from: "readme1", to: "readme0", .waiting, label: "同じ"), .text("readme1", "README v1", .waiting)]),
                    .text("note", "直したのは、app.jsだけ\nREADMEは、Aと同じ内容を指すだけで済む"),
                ]),
                .init(caption: "READMEを直して、またコミットします。", events: [
                    .text("commit2", "コミットC"),
                    .together([.link(from: "app2", to: "app1", .waiting, label: "同じ"), .text("app2", "app.js v2", .waiting)]),
                    .text("readme2", "README v2", .request),
                    .text("note", "直したのは、READMEだけ\napp.jsは、Bと同じ内容を指す"),
                ]),
                .init(caption: "コミットは、1つ前のコミットも記録します。", events: [
                    .link(from: "commit1", to: "commit0", .request, label: "親"),
                    .link(from: "commit2", to: "commit1", .request, label: "親"),
                    .text("note", "親＝1つ前のコミット\n順にたどると、変更の履歴になる"),
                ]),
                .init(caption: "過去のどの時点の内容も、取り出せます。", events: [
                    .together([.text("note", ""), .mark(["commit1", "app1", "readme1"], .response)]),
                    .together([
                        .link(from: "readme1", to: "files", .response, label: "Bの時点を取り出す"),
                        .text("files", "取り出した内容\napp.js v2 と README v1", .response),
                    ]),
                    .text("filesNote", "どのコミットからも、全体を取り出せる", .response),
                ]),
            ]
        )
    }()

    private static let areas = BlockDiagram(
        blocks: [
            .init(id: "work", text: "作業ツリー\n編集する場所", x: 0, width: 0.28, y: 0, style: .label, lines: 2),
            .init(id: "stage", text: "ステージ\n次に記録する分", x: 0.35, width: 0.3, y: 0, style: .label, lines: 2),
            .init(id: "repo", text: "リポジトリ\n記録を残す場所", x: 0.71, width: 0.29, y: 0, style: .label, lines: 2),
            .init(id: "w1", text: "login.js", x: 0.01, width: 0.26, y: 46, lines: 2),
            .init(id: "w2", text: "debug.js", x: 0.01, width: 0.26, y: 100, lines: 2),
            .init(id: "s1", text: " ", x: 0.37, width: 0.26, y: 46, lines: 2),
            .init(id: "r1", text: " ", x: 0.73, width: 0.26, y: 46, lines: 2),
            .init(id: "command", text: "", x: 0.34, width: 0.66, y: 100, style: .note, lines: 2),
            .init(id: "result", text: "", x: 0, width: 1, y: 154, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "2つのファイルを変えたところです。", events: [
                .text("w1", "login.js\nログイン修正", .note),
                .text("w2", "debug.js\n調査用コード", .note),
                .text("result", "変えただけでは、まだ記録されない", .waiting),
            ]),
            .init(caption: "次に記録する変更を、ステージに置きます。", events: [
                .text("command", "git add login.js\n記録したいファイルだけを置く", .request),
                .together([.link(from: "w1", to: "s1", .request, label: "add"), .text("s1", "login.js\nログイン修正", .request)]),
                .text("result", "debug.jsは、置いていない", .waiting),
            ]),
            .init(caption: "ステージの内容が、コミットになります。", events: [
                .text("command", "git commit\nステージにある分だけを記録する", .response),
                .together([.link(from: "s1", to: "r1", .response), .text("r1", "コミット\nログイン修正", .response)]),
                .together([
                    .mark(["w2"], .waiting),
                    .text("result", "調査用コードは、コミットに入らず\n作業ツリーに残る", .response),
                ]),
            ]),
        ]
    )

    private static let branch = CommitGraphDiagram(
        commits: [
            .init(id: "A", text: "A", x: 0.08, y: 92),
            .init(id: "B", text: "B", x: 0.34, y: 92, parents: ["A"]),
            .init(id: "C", text: "C", x: 0.6, y: 92, parents: ["B"]),
            .init(id: "D", text: "D", x: 0.88, y: 92, parents: ["C"]),
        ],
        refs: [
            .init(id: "main", text: "main", isAbove: false),
            .init(id: "feature", text: "feature"),
            .init(id: "HEAD", text: "HEAD", isHead: true),
        ],
        labels: [
            .init(id: "command", y: 0, alignment: .leading, style: .command),
            .init(id: "edgeNote", y: 55, alignment: .leading),
            .init(id: "featureNote", width: 0.48, y: 55, alignment: .trailing),
            .init(id: "mainNote", width: 0.52, y: 111, alignment: .trailing),
            .init(id: "headNote", width: 0.52, y: 130, alignment: .trailing),
            .init(id: "note", y: 158, lines: 2, style: .note),
        ],
        height: 198,
        steps: [
            .init(caption: "ブランチは、コミットを指す名前です。", events: [
                .together([.commit("A"), .commit("B"), .commit("C"), .text("edgeNote", "丸＝コミット　矢印の先＝1つ前のコミット(親)")]),
                .together([.point(["main"], to: "C"), .text("mainNote", "ブランチ＝コミットを指す名前")]),
                .together([.point(["HEAD"], to: "main"), .text("headNote", "今いるブランチの印")]),
                .text("note", "mainが指すCから、親をたどった\nA・B・Cが、mainの履歴になる"),
            ]),
            .init(caption: "ブランチを作ると、名前が1つ増えます。", events: [
                .together([
                    .text("command", "git switch -c feature\nブランチを作って移る"),
                    .text("edgeNote", ""), .text("mainNote", ""), .text("headNote", ""), .text("note", ""),
                ]),
                .together([.point(["feature"], to: "C"), .text("featureNote", "同じCを指す名前が増える")]),
                .point(["HEAD"], to: "feature"),
                .text("note", "ファイルはコピーしないので、すぐに終わる"),
            ]),
            .init(caption: "コミットすると、今いるブランチが進みます。", events: [
                .together([.text("command", "git commit\n変更を記録する"), .text("featureNote", ""), .text("note", "")]),
                .together([.commit("D"), .mark(["D"], .request)]),
                .point(["feature"], to: "D"),
                .together([.text("mainNote", "mainは動かない"), .text("note", "今いるブランチの名前だけが\n新しいコミットへ進む")]),
            ]),
            .init(caption: "ブランチを消しても、コミットは残ります。", events: [
                .together([.text("command", "git switch main\nmainへ移る"), .text("mainNote", ""), .text("note", ""), .point(["HEAD"], to: "main")]),
                .together([.text("command", "git branch -D feature\n名前を消す"), .remove("feature"), .fade(["D"])]),
                .text("note", "消えたのは名前だけで、Dはすぐには消えない\nコミットのIDが分かれば、名前を付けて戻せる"),
            ]),
        ]
    )

    private static let merge = CommitGraphDiagram(
        commits: [
            .init(id: "A", text: "A", x: 0.07, y: 64),
            .init(id: "B", text: "B", x: 0.27, y: 64, parents: ["A"]),
            .init(id: "E", text: "E", x: 0.6, y: 64, parents: ["B"]),
            .init(id: "C", text: "C", x: 0.47, y: 128, parents: ["B"]),
            .init(id: "D", text: "D", x: 0.67, y: 128, parents: ["C"]),
            .init(id: "M", text: "M", x: 0.9, y: 64, parents: ["E", "D"]),
        ],
        refs: [
            .init(id: "main", text: "main"),
            .init(id: "feature", text: "feature", isAbove: false),
        ],
        labels: [
            .init(id: "title", text: "git merge feature：mainが進んでいない場合", y: 0),
            .init(id: "mine", text: "自分の変更", x: 0.34, width: 0.24, y: 146),
            .init(id: "theirs", x: 0.42, width: 0.36, y: 80),
            .init(id: "note", y: 176, lines: 2, style: .note),
        ],
        height: 216,
        steps: [
            .init(caption: "featureを、mainに取り込みます。", setup: [
                .commit("A"), .commit("B"), .commit("C"), .commit("D"), .point(["main"], to: "B"), .point(["feature"], to: "D"),
            ], events: [
                .text("note", "featureで作ったCとDを、mainに入れたい"),
                .point(["main"], to: "D"),
                .text("note", "mainという名前を、Dへ動かすだけで済む\n→ CとDが、mainの履歴に入る", .response),
            ]),
            .init(caption: "mainにも、別の変更がある場合です。", setup: [
                .text("title", "git merge feature：mainも進んでいる場合"),
                .commit("A"), .commit("B"), .commit("C"), .commit("D"), .point(["main"], to: "B"), .point(["feature"], to: "D"),
            ], events: [
                .together([.commit("E"), .mark(["E"], .note), .point(["main"], to: "E"), .text("theirs", "mainに入った変更")]),
                .together([.point(["main"], to: "D"), .fade(["E"]), .text("theirs", "")]),
                .text("note", "名前を動かすだけでは\nEが、mainの履歴から外れてしまう", .failure),
            ], startsNewPage: true),
            .init(caption: "両方を合わせたコミットを作ります。", events: [
                .together([.point(["main"], to: "E"), .restore(["E"]), .text("theirs", "mainに入った変更"), .text("note", "")]),
                .together([.commit("M"), .mark(["M"], .response)]),
                .point(["main"], to: "M"),
                .text("note", "M＝2つの変更を合わせたコミット\n親はEとDの2つで、元のコミットは変わらない", .response),
            ]),
        ]
    )

    private static let rebase = CommitGraphDiagram(
        commits: [
            .init(id: "A", text: "A", x: 0.07, y: 74),
            .init(id: "B", text: "B", x: 0.27, y: 74, parents: ["A"]),
            .init(id: "E", text: "E", x: 0.47, y: 74, parents: ["B"]),
            .init(id: "C", text: "C", x: 0.47, y: 138, parents: ["B"]),
            .init(id: "D", text: "D", x: 0.67, y: 138, parents: ["C"]),
            .init(id: "C2", text: "C′", x: 0.69, y: 74, parents: ["E"]),
            .init(id: "D2", text: "D′", x: 0.91, y: 74, parents: ["C2"]),
        ],
        refs: [
            .init(id: "main", text: "main"),
            .init(id: "feature", text: "feature", isAbove: false),
            .init(id: "colleague", text: "同僚のfeature", isAbove: false),
        ],
        labels: [
            .init(id: "command", y: 0, alignment: .leading, style: .command),
            .init(id: "oldParent", x: 0.36, width: 0.22, y: 154),
            .init(id: "newParent", x: 0.58, width: 0.22, y: 90),
            .init(id: "note", y: 186, lines: 2, style: .note),
        ],
        height: 226,
        steps: [
            .init(caption: "自分のコミットを、mainの先に作り直します。", setup: [
                .commit("A"), .commit("B"), .commit("C"), .commit("D"), .commit("E"), .point(["main"], to: "E"), .point(["feature"], to: "D"),
            ], events: [
                .text("note", "mainに入った変更Eを、featureにも入れたい"),
                .text("command", "git rebase main\nfeatureで実行する"),
                .together([.mark(["C", "D"], .request), .text("note", "featureだけにあるCとDを\nmainの先に、1つずつ作り直す")]),
                .together([.commit("C2", copiedFrom: "C"), .mark(["C2"], .response)]),
                .together([.commit("D2", copiedFrom: "D"), .mark(["D2"], .response)]),
            ]),
            .init(caption: "名前が、新しいコミットへ移ります。", events: [
                .together([.point(["feature"], to: "D2"), .fade(["C", "D"])]),
                .text("note", "枝分かれのない、1本の履歴になる", .response),
            ]),
            .init(caption: "作り直したコミットは、元とは別のものです。", events: [
                .text("oldParent", "親はB", .note),
                .text("newParent", "親はE", .note),
                .text("note", "変更の内容は同じでも、親が違う\n→ 別のIDを持つ、別のコミットになる"),
            ]),
            .init(caption: "ほかの人が使うコミットには、向きません。", events: [
                .together([.point(["colleague"], to: "D"), .mark(["colleague"], .failure), .restore(["C", "D"]), .text("oldParent", ""), .text("newParent", "")]),
                .text("note", "共有した後だと、同僚の手元は元のCとDのまま\n→ 履歴が食い違う", .failure),
            ]),
        ]
    )

    private static let conflict: BlockDiagram = {
        let columns = [("分かれる前", 0.0), ("main", 0.255), ("feature", 0.51), ("結果", 0.765)]
        let rows = [
            ["size=20", "size=20", "size=50"],
            ["color=blue", "color=red", "color=blue"],
            ["wait=30", "wait=10", "wait=60"],
        ]
        func y(_ index: Int) -> CGFloat { 72 + CGFloat(index) * 64 }
        return BlockDiagram(
            blocks: [.init(id: "title", text: "同じファイルの、離れた3つの行を合わせる\n分かれる前の値と比べて、変えた側を見つける", x: 0, width: 1, y: 0, style: .label, lines: 2)]
                + columns.indices.map {
                    .init(id: "head\($0)", text: columns[$0].0, x: columns[$0].1, width: 0.235, y: 46, style: .label)
                } + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                    (0 ..< 4).map { column in
                        .init(id: "cell\(index)\(column)", text: column < 3 ? rows[index][column] : " ", x: columns[column].1, width: 0.235, y: y(index))
                    } + [.init(id: "note\(index)", text: "", x: 0, width: 1, y: y(index) + 30, style: .note, lines: index == 2 ? 2 : 1)]
                },
            steps: [
                .init(caption: "片方だけが変えた行は、自動で決まります。", events: [
                    .mark(["cell02"], .request),
                    .text("note0", "変えたのは、featureだけ → 50を使う", .response),
                    .text("cell03", "size=50", .response),
                ]),
                .init(caption: "mainだけが変えた行も、同じです。", events: [
                    .mark(["cell11"], .request),
                    .text("note1", "変えたのは、mainだけ → redを使う", .response),
                    .text("cell13", "color=red", .response),
                ]),
                .init(caption: "両方が変えた行は、競合になります。", events: [
                    .mark(["cell21", "cell22"], .failure),
                    .text("cell23", "競合", .failure),
                    .text("note2", "両方が違う値に変えたので、Gitには決められない\n→ 人が正しい値を決めて、書き直す", .failure),
                ]),
            ]
        )
    }()

    private static let undo = CommitGraphDiagram(
        commits: [
            .init(id: "A1", text: "A", x: 0.1, y: 104),
            .init(id: "B1", text: "B", x: 0.36, y: 104, parents: ["A1"]),
            .init(id: "C1", text: "C", x: 0.62, y: 104, parents: ["B1"]),
            .init(id: "R1", text: "-C", x: 0.88, y: 104, parents: ["C1"]),
            .init(id: "A2", text: "A", x: 0.1, y: 188),
            .init(id: "B2", text: "B", x: 0.36, y: 188, parents: ["A2"]),
            .init(id: "C2", text: "C", x: 0.62, y: 188, parents: ["B2"]),
            .init(id: "R2", text: "-C", x: 0.88, y: 188, parents: ["C2"]),
        ],
        refs: [.init(id: "remote", text: "main"), .init(id: "local", text: "main")],
        labels: [
            .init(id: "title", text: "共有する前：Cは、手元だけにある", y: 0),
            .init(id: "command", y: 24, alignment: .leading, style: .command),
            .init(id: "target", x: 0.44, width: 0.36, y: 204),
            .init(id: "reverse", x: 0.72, width: 0.28, y: 204),
            .init(id: "note", y: 236, lines: 2, style: .note),
        ],
        bands: [.init(title: "GitHub", y: 58, height: 68), .init(title: "手元", y: 134, height: 92)],
        height: 276,
        steps: [
            .init(caption: "共有する前なら、resetで取り消せます。", setup: [
                .commit("A1"), .commit("B1"), .commit("A2"), .commit("B2"), .commit("C2"),
                .point(["remote"], to: "B1"), .point(["local"], to: "C2"),
            ], events: [
                .together([.mark(["C2"], .failure), .text("target", "取り消したい", .failure)]),
                .text("command", "git reset HEAD~1\n名前を1つ前へ戻す"),
                .together([.point(["local"], to: "B2"), .fade(["C2"]), .text("target", "")]),
                .text("note", "Cは、まだほかの人に渡っていない\n→ 履歴から外すだけで済む", .response),
            ]),
            .init(caption: "共有した後は、戻しても取り消せません。", setup: [
                .text("title", "共有した後：Cは、GitHubにもある"),
                .commit("A1"), .commit("B1"), .commit("C1"), .commit("A2"), .commit("B2"), .commit("C2"),
                .point(["remote"], to: "C1"), .point(["local"], to: "C2"), .mark(["C1", "C2"], .failure),
            ], events: [
                .text("command", "git reset --hard HEAD~1\nファイルも1つ前へ戻す"),
                .together([.point(["local"], to: "B2"), .fade(["C2"])]),
                .text("command", "git pull\nGitHubから取り込む"),
                .together([.point(["local"], to: "C2"), .restore(["C2"]), .text("target", "Cがまた入る", .failure)]),
                .text("note", "GitHubとほかの人の手元に、Cが残っている\n→ 手元だけ戻しても、取り消せない", .failure),
            ], startsNewPage: true),
            .init(caption: "代わりに、逆の変更をコミットします。", setup: [
                .text("title", "共有した後：Cは、GitHubにもある"),
                .commit("A1"), .commit("B1"), .commit("C1"), .commit("A2"), .commit("B2"), .commit("C2"),
                .point(["remote"], to: "C1"), .point(["local"], to: "C2"), .mark(["C1", "C2"], .failure),
            ], events: [
                .text("command", "git revert HEAD\n逆の変更を足す"),
                .together([.commit("R2"), .mark(["R2"], .response), .point(["local"], to: "R2"), .text("reverse", "Cと逆の変更", .response)]),
                .text("command", "git push\nGitHubへ送る"),
                .together([.commit("R1", copiedFrom: "R2"), .mark(["R1"], .response), .point(["remote"], to: "R1")]),
                .text("note", "Cを消さず、先へ進むだけなので\nそのまま共有できる", .response),
            ], startsNewPage: true),
        ]
    )

    private static let reflog = CommitGraphDiagram(
        commits: [
            .init(id: "A", text: "A", x: 0.1, y: 72),
            .init(id: "B", text: "B", x: 0.36, y: 72, parents: ["A"]),
            .init(id: "C", text: "C", x: 0.62, y: 72, parents: ["B"]),
            .init(id: "D", text: "D", x: 0.88, y: 72, parents: ["C"]),
        ],
        refs: [
            .init(id: "main", text: "main"),
            .init(id: "rescue", text: "rescue", isAbove: false),
        ],
        labels: [
            .init(id: "command", y: 0, alignment: .leading, style: .command),
            .init(id: "lost", y: 118, lines: 2, style: .note),
            .init(id: "log0", x: 0.04, width: 0.9, y: 116, alignment: .leading),
            .init(id: "log1", x: 0.04, width: 0.9, y: 138, alignment: .leading),
            .init(id: "log2", x: 0.04, width: 0.9, y: 160, alignment: .leading),
            .init(id: "note", y: 188, lines: 2, style: .note),
        ],
        height: 228,
        steps: [
            .init(caption: "戻しすぎて、コミットをたどれなくなりました。", setup: [
                .commit("A"), .commit("B"), .commit("C"), .commit("D"), .point(["main"], to: "D"),
            ], events: [
                .text("command", "git reset --hard HEAD~2\n2つ前へ戻す"),
                .together([.point(["main"], to: "B"), .fade(["C", "D"])]),
                .text("lost", "1つ戻すつもりが、2つ戻してしまった\n→ git logに出ないが、CとDは残っている", .failure),
            ]),
            .init(caption: "コミットは残っていて、記録から探せます。", events: [
                .together([.text("command", "git reflog\nHEADの移動の記録（手元だけ）"), .text("lost", "")]),
                .text("log0", "HEAD@{0}　B　reset（今）"),
                .text("log1", "HEAD@{1}　D　commit（1つ前）"),
                .text("log2", "HEAD@{2}　C　commit（2つ前）"),
                .together([.mark(["log1", "D"], .response), .text("note", "失敗する前は、Dにいた", .response)]),
            ]),
            .init(caption: "名前を付けると、またたどれます。", events: [
                .text("command", "git branch rescue HEAD@{1}\n名前を付ける"),
                .together([.point(["rescue"], to: "D"), .restore(["C", "D"]), .mark(["rescue", "C", "D"], .response)]),
                .text("note", "rescueという名前がDを指す\n→ 親をたどって、CとDが履歴に戻る", .response),
            ]),
        ]
    )

    private static let push = CommitGraphDiagram(
        commits: [
            .init(id: "A1", text: "A", x: 0.1, y: 79),
            .init(id: "B1", text: "B", x: 0.34, y: 79, parents: ["A1"]),
            .init(id: "D1", text: "D", x: 0.58, y: 79, parents: ["B1"]),
            .init(id: "C1", text: "C′", x: 0.82, y: 79, parents: ["D1"]),
            .init(id: "A2", text: "A", x: 0.1, y: 158),
            .init(id: "B2", text: "B", x: 0.34, y: 158, parents: ["A2"]),
            .init(id: "D3", text: "D", x: 0.58, y: 158, parents: ["B2"]),
            .init(id: "C3", text: "C′", x: 0.82, y: 158, parents: ["D3"]),
            .init(id: "C2", text: "C", x: 0.58, y: 208, parents: ["B2"]),
        ],
        refs: [
            .init(id: "remote", text: "main"),
            .init(id: "local", text: "main", isAbove: false),
        ],
        labels: [
            .init(id: "command", y: 0, alignment: .leading, style: .command),
            .init(id: "theirs", x: 0.65, width: 0.32, y: 70, alignment: .leading),
            .init(id: "mine", x: 0.65, width: 0.32, y: 199, alignment: .leading),
            .init(id: "note", y: 260, lines: 2, style: .note),
        ],
        bands: [.init(title: "GitHub", y: 34, height: 68), .init(title: "手元", y: 110, height: 142)],
        height: 300,
        steps: [
            .init(caption: "自分と同僚が、別々にコミットしました。", setup: [
                .commit("A1"), .commit("B1"), .commit("A2"), .commit("B2"), .point(["remote"], to: "B1"), .point(["local"], to: "B2"),
            ], events: [
                .together([.commit("C2"), .mark(["C2"], .request), .point(["local"], to: "C2"), .text("mine", "自分の変更", .request)]),
                .together([.commit("D1"), .mark(["D1"], .note), .point(["remote"], to: "D1"), .text("theirs", "同僚が先にpush", .note)]),
            ]),
            .init(caption: "同僚の変更を消すpushは、断られます。", events: [
                .text("command", "git push\nGitHubのmainをCへ動かす"),
                .together([.fade(["D1"]), .text("theirs", "Dが外れる", .failure)]),
                .together([.restore(["D1"]), .text("theirs", ""), .text("command", "git push\n拒否される (rejected)", .failure)]),
                .text("note", "GitHubのmainをCへ動かすと\n同僚のDが、履歴から外れてしまうため", .failure),
            ]),
            .init(caption: "先に、同僚の変更を取り込みます。", setup: [
                .commit("A1"), .commit("B1"), .commit("D1"), .commit("A2"), .commit("B2"), .commit("C2"),
                .point(["remote"], to: "D1"), .point(["local"], to: "C2"), .mark(["D1"], .note), .mark(["C2"], .request),
            ], events: [
                .text("command", "git pull --rebase\n取り込んで、作り直す"),
                .together([.commit("D3", copiedFrom: "D1"), .mark(["D3"], .note)]),
                .together([.commit("C3", copiedFrom: "C2"), .mark(["C3"], .request), .point(["local"], to: "C3"), .fade(["C2"])]),
                .text("note", "自分のCを、Dの先に作り直した"),
            ], startsNewPage: true),
            .init(caption: "今度は、pushできます。", events: [
                .together([.text("command", "git push\nGitHubのmainをC′へ動かす"), .text("note", "")]),
                .together([.commit("C1", copiedFrom: "C3"), .mark(["C1", "C3"], .response), .point(["remote"], to: "C1")]),
                .text("note", "Dから先へ進むだけで、どれも外れない\n→ 受け付けられる", .response),
            ]),
        ]
    )

    private static let lease = BlockDiagram(
        blocks: [
            .init(id: "title", text: "pushしたブランチを、rebaseした後", x: 0, width: 1, y: 0, style: .label),
            .init(id: "mineName", text: "自分の手元", x: 0, width: 0.38, y: 26, style: .label),
            .init(id: "hubName", text: "GitHubのブランチ", x: 0.62, width: 0.38, y: 26, style: .label),
            .init(id: "mine", text: "C　D", x: 0, width: 0.38, y: 50, lines: 2),
            .init(id: "hub", text: "C　D", x: 0.62, width: 0.38, y: 50, lines: 2),
            .init(id: "seen", text: "", x: 0, width: 0.38, y: 118, lines: 2),
            .init(id: "colleague", text: "", x: 0.62, width: 0.38, y: 132),
            .init(id: "note", text: "", x: 0, width: 1, y: 170, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "rebaseすると、上書きが必要になります。", events: [
                .text("mine", "C′　D′\nrebaseで作り直した", .request),
                .text("note", "GitHubのCとDとは、別のコミット\n→ 送るには、上書きが必要"),
                .text("colleague", "同僚"),
                .together([.link(from: "colleague", to: "hub", .note, label: "修正をpush"), .text("hub", "C　D　修正", .note)]),
                .text("note", "その間に、同僚が修正を足していた"),
            ]),
            .init(caption: "確かめない上書きは、修正を消します。", events: [
                .text("title", "git push --force の場合"), .text("mine", "C′　D′"), .text("hub", "C　D　修正"),
                .together([.link(from: "mine", to: "hub", .failure, label: "上書き"), .text("hub", "C′　D′", .failure)]),
                .text("note", "GitHubの今の内容を、確かめない\n→ 同僚の修正が消え、エラーも出ない", .failure),
            ], startsNewPage: true),
            .init(caption: "変わっていれば、上書きを止めます。", events: [
                .text("title", "git push --force-with-lease の場合"), .text("mine", "C′　D′"), .text("hub", "C　D　修正"),
                .text("seen", "最後に取得した内容\nC　D", .request),
                .link(from: "seen", to: "hub", .request, label: "同じか？"),
                .text("note", "取得した後に、修正が増えている\n（エラー：stale info＝情報が古い）"),
                .together([.link(from: "mine", to: "hub", .failure, label: "拒否", isBlocked: true), .mark(["hub"], .response)]),
                .text("note", "取得した後に変わっているので、断られる\n→ 同僚の修正は、消えずに残る", .response),
            ], startsNewPage: true),
        ]
    )
}
