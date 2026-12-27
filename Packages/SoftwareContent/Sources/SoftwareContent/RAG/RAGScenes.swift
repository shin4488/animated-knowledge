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
            .init(id: "title", text: "モデルだけで答える場合", x: 0, width: 1, y: 0, style: .label),
            .init(id: "questionHead", text: "質問", x: 0, width: 0.3, y: 42, style: .label),
            .init(id: "modelHead", text: "モデル（LLM）\n文章を学習したAI", x: 0.34, width: 0.35, y: 30, style: .label, lines: 2),
            .init(id: "answerHead", text: "答え", x: 0.74, width: 0.26, y: 42, style: .label),
            .init(id: "question", text: "返品の期限は？", x: 0, width: 0.3, y: 79),
            .init(id: "model", text: " ", x: 0.38, width: 0.28, y: 72, lines: 2),
            .init(id: "answer", text: " ", x: 0.74, width: 0.26, y: 79),
            .init(id: "modelNote", text: "", x: 0, width: 1, y: 114, style: .note),
            .init(id: "documentsHead", text: "", x: 0, width: 0.3, y: 160, style: .label),
            .init(id: "document0", text: "", x: 0, width: 0.3, y: 186),
            .init(id: "document1", text: "", x: 0, width: 0.3, y: 216),
            .init(id: "document2", text: "", x: 0, width: 0.3, y: 246),
            .init(id: "found", text: "", x: 0.44, width: 0.56, y: 246),
            .init(id: "note", text: "", x: 0, width: 1, y: 280, style: .note, lines: 2),
        ],
        steps: [
            .init(caption: "モデルは、社内の規程を知りません。", events: [
                .link(from: "question", to: "model", .request),
                .text("model", "社内の規程は\n学習していない", .failure),
                .together([.link(from: "model", to: "answer", .failure), .text("answer", "分からない", .failure)]),
                .text("modelNote", "学習した後に変わったことも、知らない", .failure),
            ]),
            .init(caption: "RAGでは、先に社内の文書を検索します。", events: [
                .text("title", "RAG：アプリが先に文書を探し、モデルに渡す"),
                .text("documentsHead", "社内の文書"),
                .text("document0", "送料の規程"), .text("document1", "出張の規程"), .text("document2", "返品の規程"),
                .link(from: "question", to: "documentsHead", .request, label: "関係する\n文章を探す"),
                .mark(["document2"], .response),
                .together([.link(from: "document2", to: "found", .response, label: "選ぶ"), .text("found", "返品は配達から14日以内", .response)]),
            ], startsNewPage: true),
            .init(caption: "モデルは、渡された文章を読んで答えます。", events: [
                .together([
                    .link(from: "question", to: "model", .request),
                    .link(from: "found", to: "model", .response, label: "質問と一緒に渡す"),
                ]),
                .text("model", "渡された\n文章を読む", .request),
                .together([.link(from: "model", to: "answer", .response), .text("answer", "14日以内", .response)]),
            ]),
            .init(caption: "規程が変わったら、文書だけを直します。", events: [
                .text("document2", "30日に直す", .note),
                .together([.link(from: "document2", to: "found", .response, label: "選ぶ"), .text("found", "返品は配達から30日以内", .response)]),
                .together([
                    .link(from: "question", to: "model", .request),
                    .link(from: "found", to: "model", .response, label: "質問と一緒に渡す"),
                ]),
                .together([.link(from: "model", to: "answer", .response), .text("answer", "30日以内", .response)]),
                .text("note", "モデルは学習し直していない\n文書を直すと、答えも変わる", .response),
            ]),
        ]
    )

    private static let pipeline = RegionDiagram(
        regions: [
            .init(title: "準備：文書を登録・更新したとき", x: 0, width: 1, y: 0, height: 136, tones: [0: .note]),
            .init(title: "質問のとき：毎回、この順に進む", x: 0, width: 1, y: 222, height: 146, steps: 1 ... 2, tones: [1: .request, 2: .request]),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "document", text: "規程の文書", x: 0.03, width: 0.24, y: 85),
                .init(id: "chunkHead", text: "", x: 0.36, width: 0.3, y: 36, style: .label),
                .init(id: "vectorHead", text: "", x: 0.68, width: 0.31, y: 24, style: .label, lines: 2),
                .init(id: "chunk0", text: "", x: 0.36, width: 0.3, y: 68),
                .init(id: "chunk1", text: "", x: 0.36, width: 0.3, y: 102),
                .init(id: "vector0", text: "", x: 0.74, width: 0.23, y: 68),
                .init(id: "vector1", text: "", x: 0.74, width: 0.23, y: 102),
                .init(id: "store", text: "", x: 0.5, width: 0.47, y: 164, lines: 2),
                .init(id: "question", text: "", x: 0.02, width: 0.29, y: 255),
                .init(id: "queryVector", text: "", x: 0.41, width: 0.22, y: 255),
                .init(id: "search", text: "", x: 0.74, width: 0.24, y: 248, lines: 2),
                .init(id: "prompt", text: "", x: 0.66, width: 0.32, y: 318, lines: 2),
                .init(id: "model", text: "", x: 0.36, width: 0.2, y: 325),
                .init(id: "answer", text: "", x: 0.02, width: 0.24, y: 325),
            ],
            steps: [
                .init(caption: "文書を分割し、意味を数字にして保存します。", events: [
                    .mark(["document"], .note),
                    .text("chunkHead", "短く分割する"),
                    .together([
                        .link(from: "document", to: "chunk0", .note), .text("chunk0", "返品は14日以内", .note),
                        .link(from: "document", to: "chunk1", .note), .text("chunk1", "送料は無料", .note),
                    ]),
                    .text("vectorHead", "意味を数字に変換\n（ベクトル）"),
                    .together([
                        .link(from: "chunk0", to: "vector0", .note), .text("vector0", "数字の並び", .note),
                        .link(from: "chunk1", to: "vector1", .note), .text("vector1", "数字の並び", .note),
                    ]),
                    .together([
                        .link(from: "chunk1", to: "store", .note), .link(from: "vector1", to: "store", .note),
                        .text("store", "検索用のデータ\n文章と数字を保存", .response),
                    ]),
                ]),
                .init(caption: "質問も数字にして、近い文章を選びます。", events: [
                    .text("question", "返品の期限は？", .request),
                    .together([.link(from: "question", to: "queryVector", .request, label: "変換"), .text("queryVector", "数字の並び", .request)]),
                    .together([
                        .link(from: "queryVector", to: "search", .request), .link(from: "store", to: "search", .response),
                        .text("search", "意味の近い\n文章を選ぶ", .request),
                    ]),
                ]),
                .init(caption: "見つけた文章と質問を、モデルに渡します。", events: [
                    .together([.link(from: "search", to: "prompt", .response), .text("prompt", "返品は14日以内\n＋質問", .response)]),
                    .together([.link(from: "prompt", to: "model", .request, label: "渡す"), .text("model", "モデル", .request)]),
                    .together([.link(from: "model", to: "answer", .response, label: "答え"), .text("answer", "14日以内", .response)]),
                ]),
            ]
        )
    )

    private static let prompt = MessageDiagram(
        messages: [
            .init(title: "アプリ → モデル", parts: [
                .init(
                    name: "指示", lines: ["資料だけを使って答える。", "なければ「見つからない」と答える。", "使った資料の番号を付ける。"],
                    color: .purple, note: "↑ 開発者が決めておく。資料にない答えを減らす"
                ),
                .init(
                    name: "資料", lines: ["[1] 返品の規程", "返品は、配達から14日以内です。", "[2] 送料の規程", "送料は、無料です。"],
                    color: .brown, note: "↑ 検索で見つけた文章。番号と文書名を付ける"
                ),
                .init(name: "利用者の質問", lines: ["返品の期限は？"], color: .blue),
            ]),
            .init(title: "モデル → アプリ → 利用者", parts: [
                .init(name: "モデルの答え", lines: ["配達から14日以内です。[1]"], color: .indigo, note: "↑ アプリは[1]から、使った資料が分かる"),
                .init(name: "画面に出すリンク", lines: ["根拠：返品の規程"], color: .blue, note: "↑ 利用者が、答えが正しいかを確かめられる"),
            ]),
        ],
        steps: [
            .init(caption: "まず、答え方を指示します。", message: 0, parts: [0]),
            .init(caption: "次に、見つけた文章と質問を並べます。", message: 0, parts: [1, 2]),
            .init(caption: "モデルは、使った資料の番号も返します。", message: 1, parts: [0]),
            .init(caption: "番号から、元の文書へ案内できます。", message: 1, parts: [1]),
        ]
    )

    private static let chunking: RegionDiagram = {
        let whole = 0 ... 0, fixed = 1 ... 1, headed = 2 ... 2
        return RegionDiagram(
            regions: [
                .init(title: "元の文書：必要な部分だけを渡せるように、分割する", x: 0, width: 1, y: 62, height: 190, steps: whole),
                .init(title: "チャンク1（分割したまとまり）", x: 0, width: 1, y: 62, height: 132, steps: fixed),
                .init(title: "チャンク2", x: 0, width: 1, y: 200, height: 52, steps: fixed),
                .init(title: "チャンク1", x: 0, width: 1, y: 62, height: 72, steps: headed),
                .init(title: "チャンク2", x: 0, width: 1, y: 144, height: 80, steps: headed),
            ],
            blocks: BlockDiagram(
                blocks: [
                    .init(id: "title", text: "決まった長さで切る場合", x: 0, width: 1, y: 0, style: .label),
                    .init(id: "question", text: "", x: 0, width: 1, y: 28),
                    .init(id: "a1", text: "出張の規程", x: 0.02, width: 0.55, y: 84),
                    .init(id: "a2", text: "国内", x: 0.02, width: 0.55, y: 110),
                    .init(id: "a3", text: "宿泊費は1泊12,000円まで", x: 0.02, width: 0.55, y: 136),
                    .init(id: "a4", text: "海外", x: 0.02, width: 0.55, y: 162),
                    .init(id: "cut", text: "", x: 0.02, width: 0.96, y: 190, style: .label),
                    .init(id: "a5", text: "宿泊費は1泊25,000円まで", x: 0.02, width: 0.55, y: 220),
                    .init(id: "noteA1", text: "", x: 0.59, width: 0.39, y: 98, style: .note, lines: 4),
                    .init(id: "noteA2", text: "", x: 0.59, width: 0.39, y: 206, style: .note, lines: 2),
                    .init(id: "b1", text: "", x: 0.02, width: 0.55, y: 86, lines: 2),
                    .init(id: "b2", text: "", x: 0.02, width: 0.55, y: 172, lines: 2),
                    .init(id: "noteB1", text: "", x: 0.59, width: 0.39, y: 86, style: .note, lines: 2),
                    .init(id: "noteB2", text: "", x: 0.59, width: 0.39, y: 164, style: .note, lines: 3),
                    .init(id: "answer", text: "", x: 0, width: 1, y: 260, lines: 2),
                ],
                steps: [
                    .init(caption: "話題の途中で、切れることがあります。", events: [
                        .mark(["a2", "a3"], .request),
                        .mark(["a4", "a5"], .response),
                        .text("noteA1", "見出しと、\nその下の1行で\n1つの話題"),
                        .text("cut", "―― ここで切れる ――", .failure),
                    ]),
                    .init(caption: "国内の上限を答えるおそれがあります。", events: [
                        .text("a4", "海外"),
                        .together([.mark(["a4"], .failure), .text("noteA1", "「海外」だけが\n国内の側に残る", .failure)]),
                        .text("question", "質問：海外の宿泊費の上限は？", .request),
                        .text("noteA1", "検索で1位 0.99点\n「海外」「宿泊費」\nの両方がある", .failure),
                        .text("noteA2", "検索で2位 0.39点\n「海外」がない", .waiting),
                        .text("answer", "1位を読んだモデルの答え\n1泊12,000円（国内の上限）", .failure),
                    ], startsNewPage: true),
                    .init(caption: "話題ごとに分かれ、正しく見つかります。", events: [
                        .text("title", "見出しで切る場合"),
                        .text("a1", ""), .text("a2", ""), .text("a3", ""), .text("a4", ""), .text("a5", ""),
                        .text("b1", "宿泊費は1泊12,000円まで"), .text("b2", "宿泊費は1泊25,000円まで"),
                        .together([
                            .text("b1", "出張の規程 ＞ 国内\n宿泊費は1泊12,000円まで", .note),
                            .text("b2", "出張の規程 ＞ 海外\n宿泊費は1泊25,000円まで", .note),
                            .text("noteB1", "文書名と見出しを\n先頭に付ける"),
                        ]),
                        .text("question", "質問：海外の宿泊費の上限は？", .request),
                        .together([.mark(["b2"], .response), .text("noteB2", "検索で1位 1.06点\n「海外」「宿泊費」\nの両方がある", .response)]),
                        .text("noteB1", "検索で2位 0.36点\n「海外」がない", .waiting),
                        .text("answer", "1位を読んだモデルの答え\n1泊25,000円（海外の上限）", .response),
                    ], startsNewPage: true),
                ]
            )
        )
    }()

    private static let similarity = SimilarityMapDiagram(
        sentences: [
            .init(
                role: "文書", text: "Lost laptop. Report a missing computer to the security team immediately.",
                translation: "ラップトップの紛失は、すぐに報告する",
                vector: "-0.07, -0.20, …", tone: .response, height: 76
            ),
            .init(
                role: "質問", text: "Someone stole my notebook PC", translation: "ノートPCを盗まれた",
                vector: "-0.32, -0.23, …", tone: .request, height: 62
            ),
        ],
        points: [
            .init(name: "紛失の報告", similarity: 0.357, angle: -28),
            .init(name: "パスワード", similarity: 0.287, angle: 160),
            .init(name: "返金", similarity: 0.216, angle: 35),
            .init(name: "支払い方法", similarity: 0.213, angle: 215),
            .init(name: "育児休暇", similarity: 0.197, angle: 118),
        ],
        selectedCount: 3,
        converter: "埋め込みモデル",
        dimension: "512個",
        mapTitle: "数字が似ているほど、質問の近くに置く（近さは最大1）",
        result: "ベクトル検索：数字の近い順に、文書を選ぶ\n同じ単語がなくても、正しい文書が1位",
        captions: [
            "準備のときに、文書を数字に変換しておきます。",
            "質問も、同じ埋め込みモデルで数字に変換します。",
            "値が1に近いほど、意味が近い文書です。",
            "近い順に3件を選び、モデルに渡します。",
        ]
    )

    private static let productCode = SearchRankingDiagram(pages: [
        .init(question: "How do I reset the KX-210?", translation: "機器KX-210をリセットするには？", groups: [
            .init(
                method: "ベクトル検索", scoreMeaning: "点数：意味の近さ",
                rows: [
                    .init(name: "KX-200", meaning: "別の機種", score: 0.417, tone: .failure),
                    .init(name: "E-5030", meaning: "エラーの説明", score: 0.395, tone: .waiting),
                    .init(name: "E-4012", meaning: "エラーの説明", score: 0.391, tone: .waiting),
                    .init(name: "E-4021", meaning: "エラーの説明", score: 0.324, tone: .waiting),
                    .init(name: "KX-210", meaning: "正しい文書", score: 0.315, tone: .response),
                ],
                note: "別の機種が1位。正しい文書は5位", tone: .failure, caption: "ベクトル検索は、型番の違いを見落としがちです。"
            ),
            .init(
                method: "単語の検索（BM25）", scoreMeaning: "点数：同じ単語の多さ、珍しさ",
                rows: [
                    .init(name: "KX-210", meaning: "正しい文書", score: 5.995, tone: .response),
                    .init(name: "KX-200", meaning: "別の機種", score: 2.239, tone: .waiting),
                ],
                note: "ほかの文書に少ない「KX-210」が一致して1位", tone: .response, caption: "単語の検索は、型番の一致を見つけます。"
            ),
        ]),
        .init(question: "Someone stole my notebook PC", translation: "ノートPCを盗まれた", groups: [
            .init(
                method: "ベクトル検索", scoreMeaning: "点数：意味の近さ",
                rows: [
                    .init(name: "紛失の報告", meaning: "正しい文書", score: 0.357, tone: .response),
                    .init(name: "パスワード", meaning: "別の話題", score: 0.287, tone: .waiting),
                    .init(name: "返金", meaning: "別の話題", score: 0.216, tone: .waiting),
                ],
                note: "同じ単語がなくても、意味の近さで1位", tone: .response, caption: "言い換えの質問は、ベクトル検索が得意です。"
            ),
            .init(
                method: "単語の検索（BM25）", scoreMeaning: "点数：同じ単語の多さ、珍しさ",
                rows: [],
                note: "質問と同じ単語が、どの文書にもない", tone: .failure, caption: "2つの検索は、得意な質問が違います。"
            ),
        ]),
    ])

    private static let fusion: BlockDiagram = {
        let rows = [
            (name: "KX-200", vector: ["0.42", "1位", "1÷61"], word: ["2.24", "2位", "1÷62"], total: "0.0325"),
            (name: "KX-210", vector: ["0.32", "5位", "1÷65"], word: ["6.00", "1位", "1÷61"], total: "0.0318"),
            (name: "E-5030", vector: ["0.40", "2位", "1÷62"], word: ["なし", "なし", "0"], total: "0.0161"),
            (name: "E-4012", vector: ["0.39", "3位", "1÷63"], word: ["なし", "なし", "0"], total: "0.0159"),
        ]
        func cells(_ index: Int, _ tone: DiagramTone? = nil) -> [BlockDiagram.Event] {
            rows.indices.flatMap { [.text("vector\($0)", rows[$0].vector[index], tone), .text("word\($0)", rows[$0].word[index], tone)] }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "question", text: "質問：KX-210をリセットするには？", x: 0, width: 1, y: 0),
                .init(id: "vectorHead", text: "ベクトル\n検索", x: 0.22, width: 0.2, y: 32, style: .label, lines: 2),
                .init(id: "wordHead", text: "単語の\n検索", x: 0.44, width: 0.2, y: 32, style: .label, lines: 2),
                .init(id: "totalHead", text: "", x: 0.66, width: 0.21, y: 44, style: .label),
                .init(id: "placeHead", text: "", x: 0.88, width: 0.12, y: 44, style: .label),
            ] + rows.indices.flatMap { row -> [BlockDiagram.Block] in
                let y = 74 + CGFloat(row) * 32
                return [
                    .init(id: "name\(row)", text: rows[row].name, x: 0, width: 0.2, y: y),
                    .init(id: "vector\(row)", text: " ", x: 0.22, width: 0.2, y: y),
                    .init(id: "word\(row)", text: " ", x: 0.44, width: 0.2, y: y),
                    .init(id: "total\(row)", text: "", x: 0.66, width: 0.21, y: y),
                    .init(id: "place\(row)", text: "", x: 0.88, width: 0.12, y: y, style: .label),
                ]
            } + [.init(id: "note", text: "", x: 0, width: 1, y: 208, style: .note, lines: 2)],
            steps: [
                .init(caption: "2つの検索の点数は、そのまま足せません。", events: [
                    .together([.mark(["question"], .request), .mark(["name1"], .response)]),
                    .together(cells(0)),
                    .text("note", "点数の大きさが、検索ごとに違う\n→ そのままでは足せない", .failure),
                    .together(cells(1, .request) + [.text("note", "点数の代わりに、順位を使う", .request)]),
                ]),
                .init(caption: "順位を小さな点数に変えて、足します。", events: [
                    .text("note", "順位を「1÷（60＋順位）」に変える\n60は、片方の上位だけで決まるのを抑える数", .note),
                    .together(cells(2, .note)),
                    .together([.text("totalHead", "足した点数")] + rows.indices.map { .text("total\($0)", rows[$0].total, .note) }),
                ]),
                .init(caption: "両方で見つかった文書が、上位になります。", events: [
                    .together([.text("placeHead", "順位")] + rows.indices.map { .text("place\($0)", "\($0 + 1)位") }),
                    .together([.mark(["name1", "total1", "place1"], .response), .text("note", "正しいKX-210が、ベクトル検索の5位から\n2位に上がった", .response)]),
                    .together([
                        .mark(["name0", "total0", "place0", "name2", "total2", "place2"], .response),
                        .mark(["name3", "total3", "place3"], .waiting),
                        .text("note", "上位3件をモデルに渡す\n→ 正しいKX-210の説明を読める", .response),
                    ]),
                ]),
            ]
        )
    }()

    private static let noAnswer = SequenceDiagram(
        participants: ["検索\n近い文書を選ぶ", "アプリ", "モデル\n文章を学習したAI"],
        steps: [
            .init(caption: "検索は、関係がなくても結果を返します。", events: [
                .note(at: 1, "質問：会社の株価は？\n（どの文書にもない）", tone: .request),
                .message(from: 1, to: 0, "近い順に3件", detail: "探してほしい", tone: .request),
                .message(from: 0, to: 1, "3件", detail: "支払い方法など\n関係のない文書", tone: .failure),
                .note(at: 0, "1位の近さは0.39\n正しい文書があった質問の0.36より高い\n→ 値だけでは、関係の有無が分からない", tone: .note),
            ]),
            .init(caption: "資料になくても、答えを作ることがあります。", events: [
                .marker("「答えて」とだけ頼む場合"),
                .message(from: 1, to: 2, "3件と質問", detail: "答えて", tone: .request),
                .message(from: 2, to: 1, "誤った株価", detail: "もっともらしく\n返すことがある", tone: .failure),
            ]),
            .init(caption: "見つからないときの答え方を、決めておきます。", events: [
                .marker("見つからないときの指示も付ける場合"),
                .message(from: 1, to: 2, "3件と質問", detail: "資料になければ\n見つからないと\n答えて", tone: .request),
                .note(at: 2, "資料に株価がない", tone: .note),
                .message(from: 2, to: 1, "見つからない", tone: .response),
                .note(at: 1, "誤った答えを出さずに\n担当の窓口を案内できる", tone: .response),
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
                .init(id: "question", text: "営業の社員の質問：給与はいつ出ますか？", x: 0, width: 1, y: 0),
                .init(id: "title", text: "全部の文書から検索する", x: 0, width: 1, y: 34, style: .label),
                .init(id: "documentHead", text: "見つかった文書", x: 0.11, width: 0.37, y: 62, style: .label),
                .init(id: "allowedHead", text: "見てよい人", x: 0.48, width: 0.22, y: 62, style: .label),
                .init(id: "model", text: "モデル", x: 0.8, width: 0.2, y: 88, lines: 6),
                .init(id: "rank3", text: "", x: 0, width: 0.19, y: 190, style: .label),
                .init(id: "document3", text: "", x: 0.2, width: 0.48, y: 190),
                .init(id: "result3", text: "", x: 0.72, width: 0.28, y: 190, style: .label),
                .init(id: "note", text: "", x: 0, width: 1, y: 226, style: .note, lines: 3),
            ] + (0 ..< 3).flatMap { row -> [BlockDiagram.Block] in
                let y = 88 + CGFloat(row) * 34
                return [
                    .init(id: "rank\(row)", text: "\(row + 1)位", x: 0, width: 0.1, y: y, style: .label),
                    .init(id: "document\(row)", text: "", x: 0.11, width: 0.37, y: y),
                    .init(id: "allowed\(row)", text: "", x: 0.49, width: 0.2, y: y),
                ]
            },
            steps: [
                .init(caption: "見る権限のない文書も、選ばれてしまいます。", events: list(secret) + [
                    .mark(["question"], .request),
                    .mark(["allowed0", "allowed1"], .failure),
                    .together([.link(from: "allowed0", to: "model", .failure), .link(from: "allowed1", to: "model", .failure)]),
                    .link(from: "allowed2", to: "model", .response),
                    .text("note", "人事だけの2件も、モデルに渡る\n→ 「答えるな」と指示しても、確実には防げず\n営業の社員への答えに混ざるおそれ", .failure),
                ], startsNewPage: true),
                .init(caption: "漏れは防げますが、資料が減ります。", events: [
                    .text("title", "上位3件を選んだ後で、見せない文書を除く"),
                ] + list(secret) + [
                    .mark(["question"], .request),
                    .together([
                        .link(from: "allowed0", to: "model", .failure, isBlocked: true), .link(from: "allowed1", to: "model", .failure, isBlocked: true),
                        .mark(["document0", "document1", "allowed0", "allowed1"], .waiting),
                    ]),
                    .link(from: "allowed2", to: "model", .response),
                    .together([.text("rank3", "4位以下"), .text("document3", "見てよい、ほかの文書", .note), .text("result3", "渡らない", .note)]),
                    .text("note", "漏れないが、渡るのは1件だけ", .note),
                ], startsNewPage: true),
                .init(caption: "見てよい人を、検索の条件に入れます。", events: [
                    .text("title", "営業の社員が見てよい文書だけを検索する"),
                ] + list(open) + [
                    .mark(["question"], .request),
                    .mark(["title", "allowed0", "allowed1", "allowed2"], .response),
                    .together((0 ..< 3).map { .link(from: "allowed\($0)", to: "model", .response) }),
                    .text("note", "漏れずに、見てよい3件が渡る", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let stale: BlockDiagram = {
        let old = ["返品は14日以内", "送料は無料", "交換は1回まで"], new = ["返品は30日以内", "送料は無料"]
        func copy(_ row: Int, _ text: String, label: String? = nil) -> BlockDiagram.Event {
            .together([.link(from: "document\(row)", to: "index\(row)", .request, label: label), .text("index\(row)", "\(row + 1) \(text)", .response)])
        }
        let registered: [BlockDiagram.Event] = old.indices.map { .text("index\($0)", "\($0 + 1) \(old[$0])") }
        let cleared: [BlockDiagram.Event] = old.indices.map { .text("index\($0)", " ", .waiting) }
        func afterEdit(_ title: String, documents: [BlockDiagram.Event] = [], _ events: [BlockDiagram.Event]) -> [BlockDiagram.Event] {
            [.text("title", title)] + documents + registered + events
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "最初に登録したとき", x: 0, width: 1, y: 0, style: .label),
                .init(id: "documentHead", text: "規程の文書\nID：refund", x: 0, width: 0.4, y: 28, style: .label, lines: 2),
                .init(id: "indexHead", text: "検索用のデータ\nrefundの番号と文章", x: 0.56, width: 0.44, y: 28, style: .label, lines: 2),
                .init(id: "note", text: "", x: 0, width: 1, y: 192, style: .note, lines: 2),
            ] + (0 ..< 3).flatMap { row -> [BlockDiagram.Block] in
                let y = 74 + CGFloat(row) * 38
                return [
                    .init(id: "document\(row)", text: old[row], x: 0, width: 0.4, y: y),
                    .init(id: "index\(row)", text: " ", x: 0.56, width: 0.44, y: y),
                ]
            },
            steps: [
                .init(caption: "文書を分割し、番号を付けて保存します。", events: (0 ..< 3).map { copy($0, old[$0], label: $0 == 0 ? "保存" : nil) }),
                .init(caption: "チャンクの数が減ると、古いものが残ります。", events: afterEdit("文書を直した後、同じ番号を上書きする場合", [
                    .text("document0", "返品は30日以内", .note),
                    .text("document2", "（削除した）", .note),
                    .together([.mark(["index0"], .failure), .text("note", "文書を直しても、検索用のデータは前のまま\n→ 変更のたびに、登録し直す", .failure)]),
                    copy(0, new[0], label: "上書き"), copy(1, new[1], label: "上書き"),
                    .together([.mark(["index2"], .failure), .text("note", "3番は、上書きされずに残る\n→ なくした規程が、検索で見つかる", .failure)]),
                ]), startsNewPage: true),
                .init(caption: "文書のIDで消すと、古いものが残りません。", events: afterEdit("文書を直した後、全部消してから入れる場合", documents: [.text("document0", new[0]), .text("document2", "（削除した）")], [
                    .text("note", "refundのデータを、番号に関係なく消す", .request),
                    .together(cleared),
                    .text("note", "今の文書を、入れ直す", .request),
                    copy(0, new[0], label: "入れる"), copy(1, new[1], label: "入れる"),
                    .together([.text("index2", ""), .text("note", "今の規程だけが、検索で見つかる", .response)]),
                ]), startsNewPage: true),
                .init(caption: "途中の状態を、検索に見せません。", events: afterEdit("消す・入れるを、1つのトランザクションにする場合", documents: [.text("document0", new[0]), .text("document2", "（削除した）")], [
                    .text("note", "トランザクション：まとめて確定する単位\n消す・入れるは、まだ確定していない", .request),
                    .together([.mark(["index0", "index1", "index2"], .waiting), .text("note", "途中で検索されても\n文書が消えて見えることはない", .waiting)]),
                    .together([copy(0, new[0], label: "確定"), copy(1, new[1], label: "確定"), .text("index2", ""), .text("note", "確定すると、まとめて今の規程に切り替わる", .response)]),
                ]), startsNewPage: true),
            ]
        )
    }()

    private static let diagnosis: BlockDiagram = {
        let search = ["1 登録がない、古い", "2 分割で切れている", "3 絞り込みで除かれた", "4 型番を見落とした"]
        let answer = ["指示を直す", "渡す件数を減らす", "モデルを変える"]
        return BlockDiagram(
            blocks: [
                .init(id: "problem", text: "答えが間違っている", x: 0.2, width: 0.6, y: 0),
                .init(id: "check", text: "モデルに渡した資料を、記録で確かめる\n正しい文章が入っていたか", x: 0.08, width: 0.84, y: 50, lines: 2),
                .init(id: "missing", text: "検索の失敗", x: 0, width: 0.48, y: 134),
                .init(id: "present", text: "回答の失敗", x: 0.52, width: 0.48, y: 134),
                .init(id: "missingNote", text: "", x: 0, width: 0.48, y: 166, style: .note, lines: 2),
                .init(id: "presentNote", text: "", x: 0.52, width: 0.48, y: 166, style: .note, lines: 2),
                .init(id: "searchHead", text: "", x: 0, width: 0.48, y: 210, style: .label),
                .init(id: "answerHead", text: "", x: 0.52, width: 0.48, y: 210, style: .label),
            ] + search.indices.map { .init(id: "search\($0)", text: "", x: 0, width: 0.48, y: 238 + CGFloat($0) * 30) }
                + answer.indices.map { .init(id: "answer\($0)", text: "", x: 0.52, width: 0.48, y: 238 + CGFloat($0) * 45) },
            steps: [
                .init(caption: "最初に、モデルに渡した資料を読みます。", events: [
                    .mark(["problem"], .failure),
                    .link(from: "problem", to: "check", .request),
                    .mark(["check"], .request),
                ]),
                .init(caption: "文章がなければ、検索を直します。", events:
                    [
                        .together([.link(from: "check", to: "missing", .note, label: "ない"), .mark(["missing"], .note)]),
                        .text("missingNote", "指示やモデルを\n変えても直らない"),
                        .text("searchHead", "上から順に確かめる"),
                    ] + search.indices.map { .text("search\($0)", search[$0]) }),
                .init(caption: "文章があれば、答えさせ方を直します。", events:
                    [
                        .together([.link(from: "check", to: "present", .request, label: "ある"), .mark(["present"], .request)]),
                        .text("presentNote", "検索はできている\n→ 検索は変えない", .request),
                        .text("answerHead", "1つずつ試して比べる"),
                    ] + answer.indices.map { .text("answer\($0)", answer[$0]) }),
            ]
        )
    }()

    /// 16問の実測値。`nil` は、2つの検索のどちらでも10位までに入らなかったもの
    private static let evaluation: BlockDiagram = {
        let vector: [Int?] = [2, 1, 20, 3, 5, 2, 1, 2, 2, 3, 1, 1, 5, 3, 1, 1]
        let combined: [Int?] = [1, 1, nil, 3, 5, 2, 1, 2, 1, 1, 1, 1, 2, 1, 1, 1]
        let columns = 8
        func position(_ index: Int) -> (x: Double, y: CGFloat) { (Double(index % columns) * 0.126, 54 + CGFloat(index / columns) * 56) }
        /// 順位が変わった質問だけを書き直す
        func ranks(_ values: [Int?], after previous: [Int?]? = nil) -> BlockDiagram.Event {
            .together(values.indices.filter { previous == nil || previous![$0] != values[$0] }.map { index in
                .text("rank\(index)", values[index].map { "\($0)位" } ?? "外", (values[index] ?? .max) <= 3 ? .response : .failure)
            })
        }
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "16の質問で、正しい文書が何位に出たか", x: 0, width: 1, y: 0, style: .label),
                .init(id: "note", text: "", x: 0, width: 1, y: 146, style: .note, lines: 2),
                .init(id: "scoreHead", text: "", x: 0, width: 1, y: 190, style: .label),
            ] + vector.indices.flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "number\(index)", text: "問\(index + 1)", x: position(index).x, width: 0.118, y: position(index).y - 24, style: .label),
                    .init(id: "rank\(index)", text: " ", x: position(index).x, width: 0.118, y: position(index).y),
                ]
            } + (0 ..< 3).flatMap { row -> [BlockDiagram.Block] in
                [
                    .init(id: "method\(row)", text: "", x: 0, width: 0.68, y: 218 + CGFloat(row) * 30),
                    .init(id: "score\(row)", text: "", x: 0.7, width: 0.3, y: 218 + CGFloat(row) * 30),
                ]
            },
            steps: [
                .init(caption: "質問ごとに、正しい文書を決めておきます。", events: [
                    ranks(vector),
                    .text("note", "緑：3位以内なので、モデルに渡る\n赤：4位以下なので、渡らない"),
                    .text("scoreHead", "3位以内に入った割合（再現率、recall@3）"),
                    .together([.text("method0", "ベクトル検索だけ", .waiting), .text("score0", "13 / 16", .waiting)]),
                ]),
                .init(caption: "順位が下がった質問がないかも確かめます。", events: [
                    .text("note", "単語の検索も使い、同じ質問でもう一度測る", .request),
                    ranks(combined, after: vector),
                    .text("note", "問13が5位から2位に上がり、1問増えた\n外：10位までに出なかった"),
                    .together([.text("method1", "＋ 単語の検索", .waiting), .text("score1", "14 / 16", .waiting)]),
                ]),
                .init(caption: "見つからない質問から、直す場所を探します。", events: [
                    .together([.mark(["rank4"], .note), .text("note", "問5の質問は「holidays」\n文書の言葉は「paid vacation」で、別の単語")]),
                    .together([.text("rank4", "1位", .response), .text("note", "見出しに「holidays」を足すと\n問5が5位から1位に上がる", .response)]),
                    .together([.text("method2", "＋ 見出しに言葉を足す", .response), .text("score2", "15 / 16", .response)]),
                ]),
            ]
        )
    }()
}
