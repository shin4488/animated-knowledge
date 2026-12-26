import KnowledgeUI
import SwiftUI

/// RAG の記事に差し込むアニメーション。検索の点数と順位は、macOS の英語用の文のベクトル（NLEmbedding）と、自作の BM25・RRF で、20の短い英語の文書を検索した実測値。分割の図の点数だけは、日本語を2文字ずつに区切って計算した BM25
enum RAGScenes {
    static let all: [KnowledgeScene] = [
        overview.scene(id: "rag-overview"),
        pipeline.scene(id: "rag-pipeline"),
        prompt.scene(id: "rag-prompt"),
        chunking.scene(id: "rag-chunking"),
        similarity.scene(id: "rag-similarity"),
        productCode.scene(id: "rag-product-code"),
        fusion.scene(id: "rag-fusion"),
        noAnswer.scene(id: "rag-no-answer"),
        permission.scene(id: "rag-permission"),
        stale.scene(id: "rag-stale"),
        diagnosis.scene(id: "rag-diagnosis"),
        evaluation.scene(id: "rag-evaluation"),
    ]

    private static let overview = BlockDiagram(
        blocks: [
            .init(id: "title", text: "モデルだけ", x: 0, width: 1, y: 0, style: .label),
            .init(id: "question", text: "返品の期限は？", x: 0, width: 0.32, y: 30),
            .init(id: "model", text: "モデル", x: 0.43, width: 0.2, y: 30),
            .init(id: "answer", text: "", x: 0.74, width: 0.26, y: 30),
            .init(id: "search", text: "", x: 0, width: 0.32, y: 88),
            .init(id: "found", text: "", x: 0.43, width: 0.57, y: 88),
            .init(id: "documents", text: "", x: 0, width: 0.32, y: 146),
        ],
        steps: [
            .init(caption: "モデルは、学習した文章をもとに答えます。社内の規程は学習していないため、正しい期限は分かりません。", events: [
                .link(from: "question", to: "model", .request),
                .mark(["model"], .request),
                .text("answer", "分からない"),
                .link(from: "model", to: "answer", .failure),
                .mark(["answer"], .failure),
            ]),
            .init(caption: "RAGでは、モデルを呼ぶ前に、アプリが質問に関係する文章を社内の文書から検索します。", events: [
                .text("title", "RAG"),
                .text("search", "検索"),
                .text("documents", "社内の文書"),
                .link(from: "question", to: "search", .request),
                .mark(["search"], .request),
                .link(from: "search", to: "documents", .request),
                .text("found", "返品は配達から14日以内"),
                .link(from: "documents", to: "found", .response),
                .mark(["found"], .response),
            ], startsNewPage: true),
            .init(caption: "見つけた文章を、質問と一緒にモデルに渡します。モデルは、渡された文章を読んで答えます。", events: [
                .link(from: "question", to: "model", .request),
                .link(from: "found", to: "model", .response),
                .mark(["model"], .request),
                .text("answer", "14日以内"),
                .link(from: "model", to: "answer", .response),
                .mark(["answer"], .response),
            ]),
        ]
    )

    private static let pipeline = RegionDiagram(
        regions: [
            .init(title: "準備：文書を登録・更新したとき", x: 0, width: 1, y: 0, height: 62, tones: [0: .note]),
            .init(title: "質問のとき", x: 0, width: 1, y: 152, height: 116, tones: [1: .request, 2: .request]),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "document", text: "文書", x: 0.03, width: 0.2, y: 26),
                .init(id: "chunk", text: "分割", x: 0.31, width: 0.2, y: 26),
                .init(id: "embed", text: "ベクトルに変換", x: 0.59, width: 0.38, y: 26),
                .init(id: "store", text: "検索用のデータ", x: 0.59, width: 0.38, y: 94),
                .init(id: "question", text: "質問", x: 0.03, width: 0.2, y: 178),
                .init(id: "queryEmbed", text: "変換", x: 0.31, width: 0.2, y: 178),
                .init(id: "search", text: "検索", x: 0.59, width: 0.38, y: 178),
                .init(id: "answer", text: "回答", x: 0.03, width: 0.2, y: 232),
                .init(id: "model", text: "モデル", x: 0.31, width: 0.2, y: 232),
                .init(id: "prompt", text: "見つけた文章＋質問", x: 0.59, width: 0.38, y: 232),
            ],
            steps: [
                .init(caption: "文書を短く分割し、それぞれをベクトルに変換します。元の文章とベクトルを、一緒に保存します。", events: [
                    .mark(["document"], .note),
                    .link(from: "document", to: "chunk", .note), .mark(["chunk"], .note),
                    .link(from: "chunk", to: "embed", .note), .mark(["embed"], .note),
                    .link(from: "embed", to: "store", .note), .mark(["store"], .response),
                ]),
                .init(caption: "質問が来たら、質問も同じ方法でベクトルに変換します。保存したデータから、意味の近い文章を数件選びます。", events: [
                    .mark(["question"], .request),
                    .link(from: "question", to: "queryEmbed", .request), .mark(["queryEmbed"], .request),
                    .link(from: "queryEmbed", to: "search", .request), .mark(["search"], .request),
                    .link(from: "store", to: "search", .response),
                ]),
                .init(caption: "見つけた文章と質問を1つにまとめ、モデルに渡します。この手順はコードで決めてあり、どの質問でも同じです。", events: [
                    .link(from: "search", to: "prompt", .response), .mark(["prompt"], .response),
                    .link(from: "prompt", to: "model", .request), .mark(["model"], .request),
                    .link(from: "model", to: "answer", .response), .mark(["answer"], .response),
                ]),
            ]
        )
    )

    private static let prompt = MessageDiagram(
        messages: [
            .init(title: "アプリ → モデル", parts: [
                .init(name: "指示", lines: ["資料だけを使って答える。", "なければ「見つからない」と答える。", "使った資料の番号を付ける。"], color: .orange),
                .init(name: "資料", lines: ["[1] 返品の規程", "返品は、配達から14日以内です。", "[2] 送料の規程", "返品の送料は、お客様の負担です。"], color: .green),
                .init(name: "質問", lines: ["返品の期限は？"], color: .blue),
            ]),
            .init(title: "モデル → アプリ", parts: [
                .init(name: "回答", lines: ["配達から14日以内です。[1]"], color: .purple),
            ]),
        ],
        steps: [
            .init(caption: "指示には、資料だけを使うこと、資料になければ「見つからない」と答えることを書きます。", message: 0, parts: [0]),
            .init(caption: "検索で見つけた文章に番号と文書名を付けて並べ、その後に質問を置きます。", message: 0, parts: [1, 2]),
            .init(caption: "答えに番号が付くと、アプリは元の文書へのリンクを表示できます。利用者は、答えが正しいかを自分で確かめられます。", message: 1, parts: [0]),
        ]
    )

    private static let chunking: RegionDiagram = {
        let split = 0 ... 1, headed = 2 ... 2
        return RegionDiagram(
            regions: [
                .init(title: "チャンク1", x: 0, width: 1, y: 34, height: 134, steps: split, tones: [1: .failure]),
                .init(title: "チャンク2", x: 0, width: 1, y: 176, height: 54, steps: split),
                .init(title: "出張の規程 ＞ 国内", x: 0, width: 1, y: 34, height: 54, steps: headed),
                .init(title: "出張の規程 ＞ 海外", x: 0, width: 1, y: 100, height: 54, steps: headed, tones: [2: .response]),
            ],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "question", text: "決まった長さで分ける", x: 0, width: 1, y: 0),
                    .init(id: "a1", text: "出張の規程", x: 0.03, width: 0.6, y: 54),
                    .init(id: "a2", text: "国内", x: 0.03, width: 0.6, y: 81),
                    .init(id: "a3", text: "宿泊費は1泊12,000円まで", x: 0.03, width: 0.6, y: 108),
                    .init(id: "a4", text: "海外", x: 0.03, width: 0.6, y: 135),
                    .init(id: "a5", text: "宿泊費は1泊25,000円まで", x: 0.03, width: 0.6, y: 198),
                    .init(id: "scoreA1", text: "", x: 0.65, width: 0.33, y: 95, style: .label),
                    .init(id: "scoreA2", text: "", x: 0.65, width: 0.33, y: 198, style: .label),
                    .init(id: "b1", text: "", x: 0.03, width: 0.6, y: 56),
                    .init(id: "b2", text: "", x: 0.03, width: 0.6, y: 122),
                    .init(id: "scoreB1", text: "", x: 0.65, width: 0.33, y: 56, style: .label),
                    .init(id: "scoreB2", text: "", x: 0.65, width: 0.33, y: 122, style: .label),
                    .init(id: "answer", text: "", x: 0, width: 1, y: 240),
                ],
                steps: [
                    .init(caption: "決まった長さで切ると、話題の途中で分かれます。「海外」の見出しが、国内の上限と同じチャンクに入りました。", events: [
                        .mark(["a1", "a2", "a3", "a4"], .waiting),
                        .mark(["a5"], .waiting),
                        .mark(["a4"], .note),
                    ]),
                    .init(caption: "「海外」と「宿泊費」の両方を含むチャンク1が、1位になります。モデルが国内の上限を読んで、間違えるおそれがあります。", events: [
                        .text("question", "海外の宿泊費の上限は？"), .mark(["question"], .request),
                        .text("scoreA1", "0.99点（1位）"), .mark(["scoreA1"], .failure),
                        .text("scoreA2", "0.39点"),
                        .text("answer", "答え：1泊12,000円"), .mark(["answer"], .failure),
                    ]),
                    .init(caption: "見出しの位置で分け、文書名と見出しを各チャンクの先頭に付けます。海外の上限が1位になり、何の金額かも分かります。", events: [
                        .text("question", "海外の宿泊費の上限は？"),
                        .text("a1", ""), .text("a2", ""), .text("a3", ""), .text("a4", ""), .text("a5", ""),
                        .text("b1", "宿泊費は1泊12,000円まで"), .text("b2", "宿泊費は1泊25,000円まで"),
                        .mark(["question"], .request),
                        .text("scoreB2", "1.06点（1位）"), .mark(["scoreB2"], .response),
                        .text("scoreB1", "0.36点"),
                        .text("answer", "答え：1泊25,000円"), .mark(["answer"], .response),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let similarity = SimilarityMapDiagram(
        sentences: [
            .init(
                role: "文書", text: "Lost laptop. Report a missing computer to the security team immediately.",
                vector: "-0.07, -0.20, -0.02, 0.01, …", tone: .response
            ),
            .init(role: "質問", text: "Someone stole my notebook PC", vector: "-0.32, -0.23, -0.24, 0.62, …", tone: .request),
        ],
        points: [
            .init(name: "Lost laptop", similarity: 0.357, angle: -28),
            .init(name: "Password", similarity: 0.287, angle: 160),
            .init(name: "Refunds", similarity: 0.216, angle: 35),
            .init(name: "Payment", similarity: 0.213, angle: 215),
            .init(name: "Parental leave", similarity: 0.197, angle: 118),
        ],
        selectedCount: 3,
        captions: [
            "準備のときに、文書を512個の数字に変換しておきます。例は「ノートPCの紛失は、すぐに報告する」という文書です。",
            "「ノートPCを盗まれた」という質問も、同じモデルで512個の数字に変換します。",
            "数字の並びがどれだけ似ているかを計算します。1に近いほど、意味が近いことを示します。図では、中心に近づけて置きます。",
            "近い順に3件を選びます。同じ単語が1つもないのに、正しい文書が1位になりました。",
        ]
    )

    private static let productCode = SearchRankingDiagram(
        groups: [
            .init(question: "How do I reset the KX-210?", method: "ベクトル検索", rows: [
                .init(name: "KX-200", score: 0.417, tone: .failure),
                .init(name: "E-5030", score: 0.395, tone: .waiting),
                .init(name: "E-4012", score: 0.391, tone: .waiting),
                .init(name: "E-4021", score: 0.324, tone: .waiting),
                .init(name: "KX-210", score: 0.315, tone: .response),
            ]),
            .init(method: "単語の検索（BM25）", rows: [
                .init(name: "KX-210", score: 5.995, tone: .response),
                .init(name: "KX-200", score: 2.239, tone: .waiting),
            ]),
            .init(question: "Someone stole my notebook PC", method: "単語の検索（BM25）", rows: [], emptyText: "一致する文書なし"),
        ],
        captions: [
            "KX-210のリセット方法を尋ねると、別の機種のKX-200が1位で、正しい文書は5位でした。",
            "単語の検索では、「KX-210」という文字が一致する文書が1位になります。",
            "同じ単語がない質問では、単語の検索は1件も見つけられません。先ほど、ベクトル検索では見つかった質問です。",
        ]
    )

    private static let fusion: BlockDiagram = {
        let rows = [
            (name: "KX-200", vector: "1位", word: "2位", total: "0.0325"),
            (name: "KX-210", vector: "5位", word: "1位", total: "0.0318"),
            (name: "E-5030", vector: "2位", word: "なし", total: "0.0161"),
            (name: "E-4012", vector: "3位", word: "なし", total: "0.0159"),
        ]
        return BlockDiagram(
            blocks: [
                .init(id: "vectorHead", text: "ベクトル検索", x: 0.25, width: 0.25, y: 0, style: .label),
                .init(id: "wordHead", text: "単語の検索", x: 0.52, width: 0.21, y: 0, style: .label),
                .init(id: "totalHead", text: "", x: 0.75, width: 0.25, y: 0, style: .label),
            ] + rows.indices.flatMap { row -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(row) * 34
                return [
                    .init(id: "name\(row)", text: rows[row].name, x: 0, width: 0.23, y: y),
                    .init(id: "vector\(row)", text: "", x: 0.25, width: 0.25, y: y),
                    .init(id: "word\(row)", text: "", x: 0.52, width: 0.21, y: y),
                    .init(id: "total\(row)", text: "", x: 0.75, width: 0.25, y: y),
                ]
            } + [.init(id: "note", text: "", x: 0, width: 1, y: 168, style: .label)],
            steps: [
                .init(caption: "同じ質問で、2つの検索を行います。点数の大きさは検索ごとに違い、そのまま足せないため、順位を使います。", events:
                    rows.indices.map { .text("vector\($0)", rows[$0].vector) } + [.mark(["vector0"], .request)]
                        + rows.indices.map { .text("word\($0)", rows[$0].word) } + [.mark(["word1"], .request)],
                    secondsPerEvent: 0.3),
                .init(caption: "順位ごとに「1÷（60＋順位）」を計算して足します。60は、1つの検索の上位だけで決まるのを抑える定数です。", events:
                    [.text("note", "KX-210：1÷65 ＋ 1÷61 ＝ 0.0318"), .mark(["note"], .note), .text("totalHead", "合計")]
                        + rows.indices.map { .text("total\($0)", rows[$0].total) },
                    secondsPerEvent: 0.5),
                .init(caption: "正しいKX-210の説明が、5位から2位に上がりました。上位3件を渡せば、モデルは正しい説明を読めます。", events: [
                    .text("note", "上位3件をモデルに渡す"),
                    .mark(["note"], .response),
                    .mark(["name0", "total0"], .response),
                    .mark(["name1", "total1"], .response),
                    .mark(["name2", "total2"], .response),
                    .mark(["name3", "total3"], .waiting),
                ], secondsPerEvent: 0.5),
            ]
        )
    }()

    private static let noAnswer = SequenceDiagram(
        participants: ["検索", "アプリ", "モデル"],
        steps: [
            .init(caption: "資料にない株価を質問しても、近い順に3件が返ります。1位の近さは0.39で、先ほどの正しい文書の0.36より高い値でした。", events: [
                .note(at: 1, "質問：会社の株価は？", tone: .request),
                .message(from: 1, to: 0, "近い順に3件", tone: .request),
                .message(from: 0, to: 1, "支払い方法など", detail: "1位の近さ 0.39", tone: .note),
            ]),
            .init(caption: "関係のない3件を渡して「答えて」とだけ頼むと、モデルが、もっともらしい誤りを返すことがあります。", events: [
                .message(from: 1, to: 2, "3件と質問", tone: .request),
                .message(from: 2, to: 1, "誤った株価", tone: .failure),
            ]),
            .init(caption: "「資料になければ、見つからないと答える」と指示します。アプリは、その答えを受けて、担当の窓口を案内します。", events: [
                .message(from: 1, to: 2, "指示、3件、質問", tone: .request),
                .message(from: 2, to: 1, "見つからない", tone: .response),
                .note(at: 1, "担当の窓口を案内する", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let permission: BlockDiagram = {
        let secret = [("給与の改定案", "人事だけ"), ("役員の給与", "人事だけ"), ("給与の支給日", "全員")]
        let open = [("給与の支給日", "全員"), ("振込口座の変更", "全員"), ("給与明細の見方", "全員")]
        func list(_ rows: [(String, String)]) -> [BlockDiagram.Event] {
            rows.indices.flatMap { [.text("document\($0)", rows[$0].0), .text("allowed\($0)", rows[$0].1)] }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "question", text: "営業の社員：給与はいつ出ますか？", x: 0, width: 1, y: 0),
                .init(id: "title", text: "条件を付けずに検索する", x: 0, width: 1, y: 34, style: .label),
            ] + (0 ..< 3).flatMap { row -> [BlockDiagram.Block] in
                let y = 64 + CGFloat(row) * 34
                return [
                    .init(id: "rank\(row)", text: "\(row + 1)位", x: 0, width: 0.1, y: y, style: .label),
                    .init(id: "document\(row)", text: "", x: 0.11, width: 0.4, y: y),
                    .init(id: "allowed\(row)", text: "", x: 0.52, width: 0.21, y: y, style: .label),
                    .init(id: "result\(row)", text: "", x: 0.75, width: 0.25, y: y),
                ]
            } + [.init(id: "note", text: "", x: 0, width: 1, y: 168, style: .label)],
            steps: [
                .init(caption: "条件を付けずに検索すると、見る権限のない文書も選ばれます。モデルに渡した内容は、答えに混ざるおそれがあります。", events: [
                    .mark(["question"], .request),
                ] + list(secret) + [
                    .text("result0", "渡る"), .text("result1", "渡る"), .mark(["result0", "result1"], .failure),
                    .text("result2", "渡る"), .mark(["result2"], .response),
                    .text("note", "人事だけの2件が、モデルに渡る"), .mark(["note"], .failure),
                ], secondsPerEvent: 0.35),
                .init(caption: "上位3件を選んだ後で除くと、漏れは防げますが、残りは1件です。4位以下にあった、見てよい文書も渡りません。", events:
                    [.text("title", "検索した後で除く")] + list(secret) + [
                        .mark(["question"], .request),
                        .text("result0", "除く"), .text("result1", "除く"), .mark(["result0", "result1"], .waiting),
                        .text("result2", "渡る"), .mark(["result2"], .response),
                        .text("note", "渡るのは1件だけ"), .mark(["note"], .note),
                    ], startsNewPage: true),
                .init(caption: "「見てよい人」を検索の条件に入れます。見てよい文書の中から、近い順に3件が選ばれます。", events:
                    [.text("title", "見てよい文書だけを検索する")] + list(open) + [
                        .mark(["question"], .request),
                        .text("result0", "渡る"), .text("result1", "渡る"), .text("result2", "渡る"),
                        .mark(["result0", "result1", "result2"], .response),
                        .text("note", "見てよい3件が渡る"), .mark(["note"], .response),
                    ], startsNewPage: true),
            ]
        )
    }()

    private static let stale: BlockDiagram = {
        let old = ["返品は14日以内", "送料は無料", "交換は1回まで"], new = ["返品は30日以内", "送料は無料"]
        func texts(_ side: String, _ values: [String]) -> [BlockDiagram.Event] {
            values.indices.map { .text("\(side)\($0)", values[$0]) }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "documentHead", text: "規程の文書", x: 0, width: 0.42, y: 0, style: .label),
                .init(id: "indexHead", text: "検索用のデータ", x: 0.58, width: 0.42, y: 0, style: .label),
            ] + (0 ..< 3).flatMap { row -> [BlockDiagram.Block] in
                let y = 28 + CGFloat(row) * 38
                return [
                    .init(id: "document\(row)", text: "", x: 0, width: 0.42, y: y),
                    .init(id: "index\(row)", text: "", x: 0.58, width: 0.42, y: y),
                ]
            } + [.init(id: "note", text: "", x: 0, width: 1, y: 146, style: .label)],
            steps: [
                .init(caption: "規程を3つに分割し、文書のIDと、1、2、3の番号を付けて保存しました。", events:
                    texts("document", old) + (0 ..< 3).flatMap { row -> [BlockDiagram.Event] in
                        [.link(from: "document\(row)", to: "index\(row)", .request), .text("index\(row)", old[row]), .mark(["index\(row)"], .response)]
                    }, startsNewPage: true, secondsPerEvent: 0.4),
                .init(caption: "期限を直し、交換の規程をなくしました。同じ番号を上書きするだけでは、3番目の古いチャンクが残ります。", events:
                    texts("document", new) + texts("index", old) + (0 ..< 2).flatMap { row -> [BlockDiagram.Event] in
                        [.link(from: "document\(row)", to: "index\(row)", .request), .text("index\(row)", new[row]), .mark(["index\(row)"], .response)]
                    } + [.mark(["index2"], .failure), .text("note", "なくした規程が、検索で見つかる"), .mark(["note"], .failure)],
                    startsNewPage: true, secondsPerEvent: 0.5),
                .init(caption: "その文書のIDを持つチャンクをすべて消してから、新しいチャンクを入れます。古い規程は、検索されなくなります。", events:
                    texts("document", new) + texts("index", new + [old[2]]) + [
                        .mark(["index0", "index1", "index2"], .waiting),
                        .text("note", "同じ文書のチャンクを、すべて消す"),
                        .text("index0", ""), .text("index1", ""), .text("index2", ""),
                    ] + (0 ..< 2).flatMap { row -> [BlockDiagram.Event] in
                        [.link(from: "document\(row)", to: "index\(row)", .request), .text("index\(row)", new[row]), .mark(["index\(row)"], .response)]
                    } + [.text("note", "今の規程だけが残る"), .mark(["note"], .response)],
                    startsNewPage: true, secondsPerEvent: 0.4),
            ]
        )
    }()

    private static let diagnosis: BlockDiagram = {
        let search = ["古い、または未登録", "分割で切れている", "条件で除かれた", "型番が見つからない"]
        let answer = ["指示が足りない", "渡す件数が多い", "モデルの読み違い"]
        return BlockDiagram(
            blocks: [
                .init(id: "problem", text: "答えが違う", x: 0.25, width: 0.5, y: 0),
                .init(id: "check", text: "渡した資料に、正しい文章があるか", x: 0.08, width: 0.84, y: 52),
                .init(id: "missing", text: "ない：検索の失敗", x: 0, width: 0.48, y: 110),
                .init(id: "present", text: "ある：回答の失敗", x: 0.52, width: 0.48, y: 110),
            ] + search.indices.map { .init(id: "search\($0)", text: "", x: 0, width: 0.48, y: 148 + CGFloat($0) * 30) }
                + answer.indices.map { .init(id: "answer\($0)", text: "", x: 0.52, width: 0.48, y: 148 + CGFloat($0) * 30) },
            steps: [
                .init(caption: "最初に、記録した「モデルに渡した資料」を読みます。正しい文章が入っていたかで、調べる場所が分かれます。", events: [
                    .mark(["problem"], .failure),
                    .link(from: "problem", to: "check", .request),
                    .mark(["check"], .request),
                ]),
                .init(caption: "入っていなければ、検索の失敗です。指示やモデルを変えても直りません。元の文書から順に、どこで抜けたかを確かめます。", events:
                    [.link(from: "check", to: "missing", .note), .mark(["missing"], .note)]
                        + search.indices.map { .text("search\($0)", search[$0]) }),
                .init(caption: "入っていれば、回答の失敗です。検索はそのままにして、指示、渡す件数、モデルのどれかを1つずつ変えます。", events:
                    [.link(from: "check", to: "present", .request), .mark(["present"], .request)]
                        + answer.indices.map { .text("answer\($0)", answer[$0]) }),
            ]
        )
    }()

    /// 16問の実測値。`nil` は、2つの検索のどちらでも10位までに入らなかったもの
    private static let evaluation: BlockDiagram = {
        let vector: [Int?] = [2, 1, 20, 3, 5, 2, 1, 2, 2, 3, 1, 1, 5, 3, 1, 1]
        let combined: [Int?] = [1, 1, nil, 3, 5, 2, 1, 2, 1, 1, 1, 1, 2, 1, 1, 1]
        let columns = 8
        func cells(_ name: String, text: String, y: CGFloat) -> [BlockDiagram.Block] {
            vector.indices.map {
                .init(id: "\(name)\($0)", text: text, x: Double($0 % columns) * 0.126, width: 0.118, y: y + CGFloat($0 / columns) * 32)
            }
        }
        func ranks(_ name: String, _ values: [Int?]) -> [BlockDiagram.Event] {
            values.indices.flatMap { index -> [BlockDiagram.Event] in
                let isFound = (values[index] ?? .max) <= 3
                return [.text("\(name)\(index)", values[index].map(String.init) ?? "外"), .mark(["\(name)\(index)"], isFound ? .response : .failure)]
            }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "vectorHead", text: "ベクトル検索だけ", x: 0, width: 0.6, y: 0, style: .label),
                .init(id: "vectorScore", text: "", x: 0.6, width: 0.4, y: 0, style: .label),
                .init(id: "combinedHead", text: "", x: 0, width: 0.6, y: 104, style: .label),
                .init(id: "combinedScore", text: "", x: 0.6, width: 0.4, y: 104, style: .label),
                .init(id: "note", text: "正しい文書の順位（外：10位までにない）", x: 0, width: 1, y: 206, style: .label),
            ] + cells("vector", text: " ", y: 28) + cells("combined", text: "", y: 132),
            steps: [
                .init(caption: "16の質問に、正しい文書を1つずつ決めておきます。ベクトル検索だけでは、13問で3位以内に入りました。", events:
                    ranks("vector", vector) + [.text("vectorScore", "3位以内 13/16")],
                    secondsPerEvent: 0.12),
                .init(caption: "単語の検索を組み合わせ、同じ質問でもう一度調べます。14問に増えました。順位が下がった質問がないかも見ます。", events:
                    [.text("combinedHead", "単語の検索と併用")] + ranks("combined", combined) + [.text("combinedScore", "3位以内 14/16")],
                    secondsPerEvent: 0.12),
                .init(caption: "5問目は質問が「holidays」で、文書の表現は「paid vacation」でした。見出しに「holidays」を足すと、1位になりました。", events: [
                    .text("combinedHead", "併用＋見出しの言葉"),
                    .mark(["vector4"], .note),
                    .text("combined4", "1"), .mark(["combined4"], .response),
                    .text("combinedScore", "3位以内 15/16"), .mark(["combinedScore"], .response),
                ]),
            ]
        )
    }()
}
