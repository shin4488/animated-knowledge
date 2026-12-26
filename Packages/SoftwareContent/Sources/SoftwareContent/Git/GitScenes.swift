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
            .init(id: "title1", text: "共有フォルダのファイルを、直接書き換える", x: 0, width: 1, y: 0, style: .label),
            .init(id: "a1", text: "田中：ログインを修正", x: 0, width: 0.47, y: 28),
            .init(id: "b1", text: "鈴木：検索を追加", x: 0.53, width: 0.47, y: 28),
            .init(id: "file1", text: "app.js", x: 0.2, width: 0.6, y: 86),
            .init(id: "title2", text: "Gitに、変更を1つずつ記録する", x: 0, width: 1, y: 134, style: .label),
            .init(id: "a2", text: "田中：ログインを修正", x: 0, width: 0.47, y: 162),
            .init(id: "b2", text: "鈴木：検索を追加", x: 0.53, width: 0.47, y: 162),
            .init(id: "file2", text: "app.js", x: 0.2, width: 0.6, y: 220),
        ],
        steps: [
            .init(caption: "2人が、同じファイルを開いて直しています。先に田中さんが、続けて鈴木さんが保存すると、田中さんの修正は消えます。", events: [
                .link(from: "a1", to: "file1", .request),
                .text("file1", "ログインの修正"),
                .link(from: "b1", to: "file1", .failure),
                .text("file1", "検索だけ（修正が消えた）"),
                .mark(["file1", "a1"], .failure),
            ]),
            .init(caption: "Gitでは、それぞれが自分の変更を記録します。2人の変更は、別の記録として残ります。", events: [
                .mark(["a2"], .request),
                .mark(["b2"], .request),
            ]),
            .init(caption: "2つの記録を合わせると、両方の変更が入ります。いつ、だれが、なぜ変えたかも残り、前の状態にも戻せます。", events: [
                .link(from: "a2", to: "file2", .request),
                .link(from: "b2", to: "file2", .request),
                .text("file2", "ログインの修正と検索"),
                .mark(["file2"], .response),
            ]),
        ]
    )

    private static let snapshot: BlockDiagram = {
        let x = [0.0, 0.35, 0.7]
        func cell(_ row: String, _ column: Int, y: CGFloat) -> BlockDiagram.Block {
            .init(id: "\(row)\(column)", text: "", x: x[column], width: 0.3, y: y)
        }
        func show(_ column: Int, parent: String, app: String, readme: String) -> [BlockDiagram.Event] {
            [
                .text("commit\(column)", "コミット\(["A", "B", "C"][column])"),
                .text("parent\(column)", "親：\(parent)"),
                .text("app\(column)", "app.js \(app)"),
                .text("readme\(column)", "README \(readme)"),
            ]
        }
        return BlockDiagram(
            blocks: (0 ..< 3).flatMap { column -> [BlockDiagram.Block] in
                [
                    .init(id: "commit\(column)", text: "", x: x[column], width: 0.3, y: 0, style: .label),
                    cell("parent", column, y: 26), cell("app", column, y: 58), cell("readme", column, y: 90),
                ]
            },
            steps: [
                .init(caption: "コミットAは、その時点のすべてのファイルを記録します。最初のコミットなので、親はありません。", events:
                    show(0, parent: "なし", app: "v1", readme: "v1") + [.mark(["app0", "readme0"], .request)],
                    secondsPerEvent: 0.4),
                .init(caption: "app.jsを直して、コミットBを作ります。Bは、1つ前のAを親として記録します。変えていないREADMEは、Aと同じ内容を指すだけです。", events:
                    show(1, parent: "A", app: "v2", readme: "v1")
                        + [.link(from: "parent1", to: "parent0", .request), .mark(["app1"], .request)],
                    secondsPerEvent: 0.4),
                .init(caption: "コミットCも同じです。親を順にたどると、変更の履歴になります。どのコミットからでも、その時点の全体を取り出せます。", events:
                    show(2, parent: "B", app: "v2", readme: "v2")
                        + [.link(from: "parent2", to: "parent1", .request), .mark(["readme2"], .request)],
                    secondsPerEvent: 0.4),
            ]
        )
    }()

    private static let areas = BlockDiagram(
        blocks: [
            .init(id: "work", text: "作業ツリー", x: 0, width: 0.29, y: 0, style: .label),
            .init(id: "stage", text: "ステージ", x: 0.355, width: 0.29, y: 0, style: .label),
            .init(id: "repo", text: "リポジトリ", x: 0.71, width: 0.29, y: 0, style: .label),
            .init(id: "w1", text: "login.js", x: 0, width: 0.29, y: 28),
            .init(id: "w2", text: "debug.js", x: 0, width: 0.29, y: 66),
            .init(id: "s1", text: "", x: 0.355, width: 0.29, y: 28),
            .init(id: "r1", text: "", x: 0.71, width: 0.29, y: 28),
            .init(id: "command", text: "", x: 0, width: 1, y: 104, style: .label),
        ],
        steps: [
            .init(caption: "作業ツリーは、編集しているファイルです。ログインの修正と、調査用のコードの、2つを変えました。まだ、何も記録されていません。", events: [
                .mark(["w1"], .note), .mark(["w2"], .note),
            ]),
            .init(caption: "次のコミットに入れる変更だけを、git addでステージに置きます。調査用のコードは、置きません。", events: [
                .text("command", "git add login.js"),
                .link(from: "w1", to: "s1", .request),
                .text("s1", "login.js"),
                .mark(["s1"], .request),
            ], secondsPerEvent: 0.6),
            .init(caption: "git commitは、ステージの内容をコミットとして記録します。調査用のコードは入らず、作業ツリーに残ります。", events: [
                .text("command", "git commit"),
                .link(from: "s1", to: "r1", .request),
                .text("r1", "login.js"),
                .mark(["r1", "s1", "w1"], .response),
            ], secondsPerEvent: 0.6),
        ]
    )

    private static let branch = CommitGraphDiagram(
        commits: [
            .init(id: "A", text: "A", x: 0.08, y: 60),
            .init(id: "B", text: "B", x: 0.34, y: 60, parents: ["A"]),
            .init(id: "C", text: "C", x: 0.6, y: 60, parents: ["B"]),
            .init(id: "D", text: "D", x: 0.88, y: 60, parents: ["C"]),
        ],
        refs: [
            .init(id: "main", text: "main", isAbove: false),
            .init(id: "feature", text: "feature"),
            .init(id: "HEAD", text: "HEAD", row: 1, isHead: true),
            .init(id: "HEAD2", text: "HEAD", isAbove: false, row: 1, isHead: true),
        ],
        labels: [.init(id: "command", text: "", y: 124)],
        height: 144,
        steps: [
            .init(caption: "ブランチは、1つのコミットを指す名前です。mainは、最新のCを指しています。HEADは、今いるブランチを示します。", events: [
                .commit("A"), .commit("B"), .commit("C"), .point(["main"], to: "C"), .point(["HEAD2"], to: "C"),
            ], secondsPerEvent: 0.5),
            .init(caption: "新しいブランチを作ると、同じCを指す名前が1つ増えます。ファイルはコピーされないので、すぐに終わります。", events: [
                .text("command", "git switch -c feature"),
                .point(["feature"], to: "C"),
                .remove("HEAD2"),
                .point(["HEAD"], to: "C"),
            ], secondsPerEvent: 0.6),
            .init(caption: "コミットすると、今いるブランチの名前だけが、新しいコミットへ進みます。mainは動きません。", events: [
                .text("command", "git commit"),
                .commit("D"),
                .mark(["D"], .request),
                .point(["feature", "HEAD"], to: "D"),
            ]),
            .init(caption: "ブランチを消しても、消えるのは名前だけです。コミットDは、すぐには消えません。IDが分かれば、また名前を付けて戻せます。", events: [
                .text("command", "git switch main、git branch -D feature"),
                .remove("HEAD"),
                .point(["HEAD2"], to: "C"),
                .remove("feature"),
                .fade(["D"]),
            ], secondsPerEvent: 0.6),
        ]
    )

    private static let merge = CommitGraphDiagram(
        commits: [
            .init(id: "A", text: "A", x: 0.07, y: 62),
            .init(id: "B", text: "B", x: 0.27, y: 62, parents: ["A"]),
            .init(id: "E", text: "E", x: 0.6, y: 62, parents: ["B"]),
            .init(id: "C", text: "C", x: 0.47, y: 122, parents: ["B"]),
            .init(id: "D", text: "D", x: 0.67, y: 122, parents: ["C"]),
            .init(id: "M", text: "M", x: 0.9, y: 62, parents: ["E", "D"]),
        ],
        refs: [
            .init(id: "main", text: "main"),
            .init(id: "feature", text: "feature", isAbove: false),
        ],
        labels: [.init(id: "title", text: "mainが進んでいない場合", y: 0, alignment: .leading)],
        height: 164,
        steps: [
            .init(caption: "featureを作った後、mainは進んでいません。この場合のmergeは、mainという名前をDへ動かすだけです。", setup: [
                .commit("A"), .commit("B"), .commit("C"), .commit("D"), .point(["main"], to: "B"), .point(["feature"], to: "D"),
            ], events: [
                .mark(["main"], .request),
                .point(["main"], to: "D"),
                .mark(["main"], .response),
            ]),
            .init(caption: "featureで作業している間に、mainにもEが追加されました。名前を動かすだけでは、Eがmainから外れてしまいます。", setup: [
                .text("title", "mainも進んでいる場合"),
                .commit("A"), .commit("B"), .commit("C"), .commit("D"), .point(["main"], to: "B"), .point(["feature"], to: "D"),
            ], events: [
                .commit("E"),
                .mark(["E"], .note),
                .point(["main"], to: "E"),
            ], startsNewPage: true),
            .init(caption: "そこで、2つの変更を合わせたコミットMを作ります。Mの親は、EとDの2つです。元のコミットは、どれも変わりません。", events: [
                .commit("M"),
                .mark(["M"], .response),
                .point(["main"], to: "M"),
            ]),
        ]
    )

    private static let rebase = CommitGraphDiagram(
        commits: [
            .init(id: "A", text: "A", x: 0.07, y: 52),
            .init(id: "B", text: "B", x: 0.27, y: 52, parents: ["A"]),
            .init(id: "E", text: "E", x: 0.47, y: 52, parents: ["B"]),
            .init(id: "C", text: "C", x: 0.47, y: 112, parents: ["B"]),
            .init(id: "D", text: "D", x: 0.67, y: 112, parents: ["C"]),
            .init(id: "C2", text: "C′", x: 0.69, y: 52, parents: ["E"]),
            .init(id: "D2", text: "D′", x: 0.91, y: 52, parents: ["C2"]),
        ],
        refs: [
            .init(id: "main", text: "main"),
            .init(id: "feature", text: "feature", isAbove: false),
        ],
        height: 154,
        steps: [
            .init(caption: "先ほどと同じ状態です。featureで git rebase main を実行すると、分かれた後のCとDを、mainの先に作り直します。", setup: [
                .commit("A"), .commit("B"), .commit("C"), .commit("D"), .commit("E"), .point(["main"], to: "E"), .point(["feature"], to: "D"),
            ], events: [
                .mark(["C", "D"], .request),
                .commit("C2"),
                .mark(["C2"], .response),
                .commit("D2"),
                .mark(["D2"], .response),
            ], secondsPerEvent: 0.6),
            .init(caption: "featureという名前が、新しいD′へ移ります。履歴は、枝分かれのない1本になりました。", events: [
                .point(["feature"], to: "D2"),
                .fade(["C", "D"]),
            ]),
            .init(caption: "C′とD′は、変更の内容は同じでも、親が違うため、別のIDを持つ別のコミットです。元のCとDを使っている人とは、履歴が食い違います。", events: [
                .mark(["C", "C2"], .note),
                .mark(["D", "D2"], .note),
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
        func row(_ index: Int) -> CGFloat { 28 + CGFloat(index) * 36 }
        return BlockDiagram(
            blocks: columns.indices.map {
                .init(id: "head\($0)", text: columns[$0].0, x: columns[$0].1, width: 0.235, y: 0, style: .label)
            } + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                (0 ..< 4).map { column in
                    .init(id: "cell\(index)\(column)", text: column < 3 ? rows[index][column] : "", x: columns[column].1, width: 0.235, y: row(index))
                }
            },
            steps: [
                .init(caption: "Gitは、2つのブランチと、分かれる前のコミットの、3つを比べます。sizeは、featureだけが変えたので、featureの値を使います。", events: [
                    .mark(["cell02"], .request),
                    .text("cell03", "size=50"),
                    .mark(["cell03"], .response),
                ]),
                .init(caption: "colorは、mainだけが変えたので、mainの値を使います。ここまでは、自動で合わせられます。", events: [
                    .mark(["cell11"], .request),
                    .text("cell13", "color=red"),
                    .mark(["cell13"], .response),
                ]),
                .init(caption: "waitは、両方が違う値に変えています。どちらが正しいかは、Gitには決められません。これが競合です。人が決めて、書き直します。", events: [
                    .mark(["cell21", "cell22"], .failure),
                    .text("cell23", "競合"),
                    .mark(["cell23"], .failure),
                ]),
            ]
        )
    }()

    private static let undo = CommitGraphDiagram(
        commits: [
            .init(id: "A", text: "A", x: 0.1, y: 58),
            .init(id: "B", text: "B", x: 0.36, y: 58, parents: ["A"]),
            .init(id: "C", text: "C", x: 0.62, y: 58, parents: ["B"]),
            .init(id: "R", text: "-C", x: 0.88, y: 58, parents: ["C"]),
        ],
        refs: [
            .init(id: "main", text: "main"),
            .init(id: "origin", text: "origin/main", isAbove: false),
        ],
        labels: [.init(id: "command", text: "", y: 0, alignment: .leading)],
        height: 100,
        steps: [
            .init(caption: "Cを取り消します。まだ共有していなければ、git resetで、mainという名前をBへ戻します。履歴から、Cがなくなります。", setup: [
                .commit("A"), .commit("B"), .commit("C"), .point(["main"], to: "C"), .mark(["C"], .failure),
            ], events: [
                .text("command", "git reset HEAD~1"),
                .point(["main"], to: "B"),
                .fade(["C"]),
            ]),
            .init(caption: "Cを共有した後は、名前を戻しても取り消せません。GitHubとほかの人の手元にCが残り、次にpullすると、また入ってきます。", setup: [
                .commit("A"), .commit("B"), .commit("C"), .point(["main"], to: "C"), .mark(["C"], .failure),
            ], events: [
                .point(["origin"], to: "C"),
                .mark(["origin"], .note),
            ], startsNewPage: true),
            .init(caption: "代わりに、git revertで、Cと逆の変更をするコミットを足します。履歴は進むだけなので、そのまま共有できます。", events: [
                .text("command", "git revert HEAD"),
                .commit("R"),
                .mark(["R"], .response),
                .point(["main"], to: "R"),
            ]),
        ]
    )

    private static let reflog = CommitGraphDiagram(
        commits: [
            .init(id: "A", text: "A", x: 0.1, y: 36),
            .init(id: "B", text: "B", x: 0.36, y: 36, parents: ["A"]),
            .init(id: "C", text: "C", x: 0.62, y: 36, parents: ["B"]),
            .init(id: "D", text: "D", x: 0.88, y: 36, parents: ["C"]),
        ],
        refs: [
            .init(id: "main", text: "main"),
            .init(id: "rescue", text: "rescue", isAbove: false),
        ],
        labels: [
            .init(id: "head", text: "", y: 86, alignment: .leading),
            .init(id: "log0", text: "", y: 108, alignment: .leading),
            .init(id: "log1", text: "", y: 130, alignment: .leading),
            .init(id: "log2", text: "", y: 152, alignment: .leading),
        ],
        height: 174,
        steps: [
            .init(caption: "1つ戻すつもりが、2つ戻してしまいました。CとDは、git logに出てきません。", setup: [
                .commit("A"), .commit("B"), .commit("C"), .commit("D"), .point(["main"], to: "D"),
            ], events: [
                .text("head", "git reset --hard HEAD~2"),
                .point(["main"], to: "B"),
                .fade(["C", "D"]),
            ], captionPosition: 106),
            .init(caption: "コミットは、まだ残っています。git reflogを見ると、HEADが指していたコミットが、新しい順に並んでいます。", events: [
                .text("head", "git reflog"),
                .text("log0", "HEAD@{0}　B　reset"),
                .text("log1", "HEAD@{1}　D　commit"),
                .text("log2", "HEAD@{2}　C　commit"),
            ], secondsPerEvent: 0.6),
            .init(caption: "失敗する前は、HEAD@{1}のDでした。Dに新しい名前を付けると、CとDを、またたどれるようになります。", events: [
                .mark(["log1"], .response),
                .text("head", "git branch rescue HEAD@{1}"),
                .point(["rescue"], to: "D"),
                .restore(["C", "D"]),
                .mark(["rescue", "C", "D"], .response),
            ]),
        ]
    )

    private static let push = CommitGraphDiagram(
        commits: [
            .init(id: "A1", text: "A", x: 0.1, y: 66),
            .init(id: "B1", text: "B", x: 0.34, y: 66, parents: ["A1"]),
            .init(id: "D1", text: "D", x: 0.58, y: 66, parents: ["B1"]),
            .init(id: "C1", text: "C′", x: 0.82, y: 66, parents: ["D1"]),
            .init(id: "A2", text: "A", x: 0.1, y: 172),
            .init(id: "B2", text: "B", x: 0.34, y: 172, parents: ["A2"]),
            .init(id: "C2", text: "C", x: 0.58, y: 172, parents: ["B2"]),
            .init(id: "D3", text: "D", x: 0.58, y: 172, parents: ["B2"]),
            .init(id: "C3", text: "C′", x: 0.82, y: 172, parents: ["D3"]),
        ],
        refs: [
            .init(id: "remote", text: "main"),
            .init(id: "local", text: "main"),
        ],
        labels: [.init(id: "result", text: "", y: 204)],
        bands: [.init(title: "GitHub", y: 0, height: 92), .init(title: "手元", y: 104, height: 94)],
        height: 226,
        steps: [
            .init(caption: "手元でCを作っている間に、同僚がDをpushしました。GitHubのmainをCへ動かすと、Dが外れます。そのため、pushは拒否されます。", setup: [
                .commit("A1"), .commit("B1"), .commit("A2"), .commit("B2"), .commit("C2"),
                .point(["remote"], to: "B1"), .point(["local"], to: "C2"),
            ], events: [
                .commit("D1"),
                .point(["remote"], to: "D1"),
                .mark(["D1"], .note),
                .text("result", "git push → rejected"),
                .mark(["result", "C2"], .failure),
            ], secondsPerEvent: 0.7),
            .init(caption: "git pull --rebaseで、Dを手元に取り込み、自分のCをDの先に作り直します。", setup: [
                .commit("A1"), .commit("B1"), .commit("D1"), .commit("A2"), .commit("B2"),
                .point(["remote"], to: "D1"), .point(["local"], to: "B2"),
            ], events: [
                .text("result", "git pull --rebase"),
                .commit("D3"),
                .mark(["D3"], .note),
                .commit("C3"),
                .point(["local"], to: "C3"),
            ], startsNewPage: true, secondsPerEvent: 0.7),
            .init(caption: "今度は、GitHubのmainを、Dから先へ進めるだけです。どのコミットも外れないので、pushできます。", events: [
                .text("result", "git push"),
                .commit("C1"),
                .mark(["C1", "C3"], .response),
                .point(["remote"], to: "C1"),
                .mark(["result"], .response),
            ], secondsPerEvent: 0.7),
        ]
    )

    private static let lease = SequenceDiagram(
        participants: ["自分", "GitHub", "同僚"],
        steps: [
            .init(caption: "push済みの自分のブランチをrebaseしたので、上書きが必要です。その間に、同僚が同じブランチに修正を足していました。", events: [
                .note(at: 0, "rebaseした"),
                .message(from: 2, to: 1, "修正をpush", tone: .request),
                .note(at: 1, "同僚の修正が入る"),
            ]),
            .init(caption: "--forceは、GitHubの状態を確かめずに上書きします。同僚の修正が、ブランチから消えます。エラーは出ません。", events: [
                .message(from: 0, to: 1, "--force", tone: .failure),
                .note(at: 1, "同僚の修正が消えた", tone: .failure),
            ]),
            .init(caption: "--force-with-leaseは、最後に取得した時点から、GitHubのブランチが変わっていないときだけ上書きします。変わっていれば、拒否します。", events: [
                .note(at: 0, "rebaseした"),
                .message(from: 2, to: 1, "修正をpush", tone: .request),
                .message(from: 0, to: 1, "上書きしたい", detail: "取得した時点のまま?", tone: .request),
                .message(from: 1, to: 0, "拒否", detail: "stale info", tone: .response),
                .note(at: 1, "同僚の修正は残る", tone: .response),
            ], startsNewPage: true),
        ]
    )
}
