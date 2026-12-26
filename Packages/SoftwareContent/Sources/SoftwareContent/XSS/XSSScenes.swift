import KnowledgeUI
import SwiftUI

/// XSSの記事に差し込むアニメーション。スクリプトが動くか止まるかは、手元のサーバーとChrome 159で確かめた結果に合わせている
enum XSSScenes {
    static let all: [KnowledgeScene] = [
        flow.scene(id: "xss-flow"),
        kinds.scene(id: "xss-kinds"),
        escape.scene(id: "xss-escape"),
        places.scene(id: "xss-places"),
        attribute.scene(id: "xss-attribute"),
        url.scene(id: "xss-url"),
        script.scene(id: "xss-script"),
        sanitize.scene(id: "xss-sanitize"),
        upload.scene(id: "xss-upload"),
        csp.scene(id: "xss-csp"),
        rollout.scene(id: "xss-csp-rollout"),
        trace.scene(id: "xss-trace"),
    ]

    private static let flow = SequenceDiagram(
        participants: ["攻撃者", "アプリ", "閲覧者の\nブラウザ"],
        steps: [
            .init(caption: "攻撃者が、画像のエラー時に動くスクリプト（onerror）をレビューに投稿します。アプリは、そのまま保存します。", events: [
                .message(from: 0, to: 1, "投稿", detail: "<img onerror=…>", tone: .failure),
                .note(at: 1, "レビューとして保存"),
            ]),
            .init(caption: "閲覧者が商品のページを開きます。保存した文字列がHTMLの一部になり、閲覧者のブラウザで動きます。", events: [
                .message(from: 2, to: 1, "GET /items/7", tone: .request),
                .message(from: 1, to: 2, "HTML", tone: .failure),
                .note(at: 2, "スクリプトが動く", tone: .failure),
            ]),
            .init(caption: "ブラウザは、アプリ自身のスクリプトと区別しません。閲覧者としてリクエストを送り、画面の内容を外へ送れます。", events: [
                .message(from: 2, to: 1, "POST /email", detail: "Cookieあり", tone: .failure),
                .message(from: 2, to: 0, "画面の内容", tone: .failure),
            ]),
        ]
    )

    private static let kinds: RegionDiagram = {
        func row(_ index: Int, name: String, from: String, server: String?, to: String) -> [BlockDiagram.Block] {
            let y = 24 + CGFloat(index) * 60
            return [
                .init(id: "name\(index)", text: name, x: 0, width: 0.3, y: y, style: .label),
                .init(id: "from\(index)", text: from, x: 0, width: 0.3, y: y + 24),
                .init(id: "server\(index)", text: server ?? "", x: 0.4, width: 0.23, y: y + 24),
                .init(id: "to\(index)", text: to, x: 0.73, width: 0.25, y: y + 24),
            ]
        }
        func pass(_ index: Int) -> [BlockDiagram.Event] {
            [
                .mark(["from\(index)"], .failure),
                .link(from: "from\(index)", to: "server\(index)", .failure),
                .link(from: "server\(index)", to: "to\(index)", .failure),
                .mark(["to\(index)"], .failure),
            ]
        }
        return RegionDiagram(
            regions: [
                .init(title: "サーバー", x: 0.38, width: 0.27, y: 0, height: 146),
                .init(title: "ブラウザ", x: 0.71, width: 0.29, y: 0, height: 206),
            ],
            blocks: BlockDiagram(
                blocks: row(0, name: "保存型", from: "投稿", server: "保存", to: "HTML")
                    + row(1, name: "反射型", from: "リンクの ?q=", server: "返す", to: "HTML")
                    + row(2, name: "DOM型", from: "リンクの #q=", server: nil, to: "innerHTML"),
                steps: [
                    .init(caption: "保存型は、投稿などをデータベースに保存し、そのまま画面に出すと起きます。ページを開いた全員が、影響を受けます。", events: pass(0)),
                    .init(caption: "反射型は、URLの値を、応答のHTMLにそのまま入れると起きます。攻撃者は、値を付けたリンクを開かせます。", events: pass(1)),
                    .init(caption: "DOM型は、JavaScriptがinnerHTMLなどで値をHTMLにすると起きます。URLの#の後ろは、サーバーに届きません。", events: [
                        .mark(["from2"], .failure),
                        .link(from: "from2", to: "to2", .failure),
                        .mark(["to2"], .failure),
                    ]),
                    .init(caption: "どの経路でも、値をHTMLに混ぜたときに、スクリプトになります。値の出どころで分けず、混ぜるところで文字に変えます（エスケープ）。", events: [
                        .link(from: "from0", to: "server0", .failure),
                        .text("server0", "エスケープ"), .mark(["server0"], .response),
                        .link(from: "server0", to: "to0", .response),
                        .text("to0", "文字で表示"), .mark(["to0"], .response),
                        .link(from: "from1", to: "server1", .failure),
                        .text("server1", "エスケープ"), .mark(["server1"], .response),
                        .link(from: "server1", to: "to1", .response),
                        .text("to1", "文字で表示"), .mark(["to1"], .response),
                        .link(from: "from2", to: "to2", .failure),
                        .text("to2", "textContent"), .mark(["to2"], .response),
                    ], startsNewPage: true, secondsPerEvent: 0.25),
                ]
            )
        )
    }()

    private static let escape = InjectionDiagram(
        outputTitle: "ブラウザに届くHTML",
        resultTitle: "ブラウザの動き",
        pages: [
            .init(
                caption: "レビューの文字列を、HTMLの中に入れて返します。ふつうの文字なら、そのまま表示されます。",
                input: "おいしい",
                lines: [[.init(text: "<p>")], [.init(text: "  "), .init(text: "おいしい", role: .value)], [.init(text: "</p>")]],
                verdict: "入力は、文字のまま",
                results: [("「おいしい」と表示", .response)]
            ),
            .init(
                caption: "タグを入力すると、ブラウザはHTMLとして解釈します。画像の読み込みに失敗すると、onerrorに書いた処理が動きます。",
                input: "<img src=x onerror=…>",
                lines: [[.init(text: "<p>")], [.init(text: "  "), .init(text: "<img src=x onerror=…>", role: .command)], [.init(text: "</p>")]],
                verdict: "入力が、HTMLの要素になった",
                results: [("onerrorの処理を実行", .failure)]
            ),
            .init(
                caption: "出力するときに、<を&lt;に、>を&gt;に変えます。ブラウザは要素を作らず、入力した文字をそのまま表示します。",
                input: "<img src=x onerror=…>",
                lines: [[.init(text: "<p>")], [.init(text: "  "), .init(text: "&lt;img src=x onerror=…&gt;", role: .value)], [.init(text: "</p>")]],
                verdict: "入力は、文字のまま",
                results: [("<img src=x onerror=…> と表示", .response)]
            ),
        ]
    )

    private static let places: BlockDiagram = {
        let safe = ["<p>値</p>", "<input value=\"値\">"]
        let unsafe = [("<input value=値>", "引用符で囲む"), ("<a href=\"値\">", "URLを確かめる"), ("<script>値</script>", "JSONで渡す")]
        let codes = safe + unsafe.map(\.0)
        func y(_ index: Int) -> CGFloat { 28 + CGFloat(index) * 36 }
        return BlockDiagram(
            blocks: [
                .init(id: "codeHead", text: "値を置く場所", x: 0, width: 0.46, y: 0, style: .label),
                .init(id: "escapeHead", text: "エスケープ", x: 0.49, width: 0.22, y: 0, style: .label),
                .init(id: "extraHead", text: "", x: 0.74, width: 0.26, y: 0, style: .label),
            ] + codes.indices.flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "code\(index)", text: codes[index], x: 0, width: 0.46, y: y(index)),
                    .init(id: "escape\(index)", text: "", x: 0.49, width: 0.22, y: y(index)),
                    .init(id: "extra\(index)", text: "", x: 0.74, width: 0.26, y: y(index)),
                ]
            },
            steps: [
                .init(caption: "タグの間と、引用符で囲んだ属性では、エスケープした値は文字のままです。スクリプトにはなりません。", events: safe.indices.flatMap { index -> [BlockDiagram.Event] in
                    [.mark(["code\(index)"], .request), .text("escape\(index)", "防げる"), .mark(["escape\(index)"], .response)]
                }, secondsPerEvent: 0.4),
                .init(caption: "引用符のない属性、リンクのURL、スクリプトの中では、エスケープしても動きます。<や>がなくても、スクリプトを書けるためです。", events: unsafe.indices.flatMap { offset -> [BlockDiagram.Event] in
                    let index = safe.count + offset
                    return [.mark(["code\(index)"], .request), .text("escape\(index)", "防げない"), .mark(["escape\(index)"], .failure)]
                }, secondsPerEvent: 0.4),
                .init(caption: "残る3つには、場所に合う対策を加えます。テンプレートが自動でエスケープしていても、必要です。", events: [.text("extraHead", "加える対策")] + unsafe.indices.flatMap { offset -> [BlockDiagram.Event] in
                    let index = safe.count + offset
                    return [.text("extra\(index)", unsafe[offset].1), .mark(["extra\(index)"], .response)]
                }, secondsPerEvent: 0.4),
            ]
        )
    }()

    private static let attribute = InjectionDiagram(
        outputTitle: "ブラウザに届くHTML",
        resultTitle: "ブラウザの動き",
        pages: [
            .init(
                caption: "引用符がないと、属性の値は空白で終わります。<も>も使わずに、onfocusという新しい属性を足せます。",
                input: "x onfocus=…",
                lines: [[.init(text: "<input value="), .init(text: "x", role: .value), .init(text: " onfocus=…", role: .command), .init(text: ">")]],
                verdict: "空白の後ろが、別の属性になった",
                results: [("欄を選ぶと、onfocusを実行", .failure)]
            ),
            .init(
                caption: "引用符で囲むと、空白では終わりません。入力の全体が、valueの値になります。",
                input: "x onfocus=…",
                lines: [[.init(text: "<input value=\""), .init(text: "x onfocus=…", role: .value), .init(text: "\">")]],
                verdict: "入力は、値のまま",
                results: [("欄に x onfocus=… と表示", .response)]
            ),
            .init(
                caption: "入力に引用符があっても、エスケープで&quot;に変わるため、値は途中で終わりません。",
                input: "\" onfocus=…",
                lines: [[.init(text: "<input value=\""), .init(text: "&quot; onfocus=…", role: .value), .init(text: "\">")]],
                verdict: "入力は、値のまま",
                results: [("欄に \" onfocus=… と表示", .response)]
            ),
        ]
    )

    private static let url = BlockDiagram(
        blocks: [
            .init(id: "inputHead", text: "入力", x: 0, width: 0.24, y: 0, style: .label),
            .init(id: "badInput", text: "javascript:…", x: 0.26, width: 0.35, y: 0),
            .init(id: "goodInput", text: "https://…", x: 0.65, width: 0.35, y: 0),
            .init(id: "checkHead", text: "エスケープ", x: 0, width: 0.24, y: 58, style: .label),
            .init(id: "badCheck", text: "", x: 0.26, width: 0.35, y: 58),
            .init(id: "goodCheck", text: "", x: 0.65, width: 0.35, y: 58),
            .init(id: "resultHead", text: "リンク", x: 0, width: 0.24, y: 116, style: .label),
            .init(id: "badResult", text: "", x: 0.26, width: 0.35, y: 116),
            .init(id: "goodResult", text: "", x: 0.65, width: 0.35, y: 116),
        ],
        steps: [
            .init(caption: "javascript: で始まるURLは、エスケープしても、そのままhrefに入ります。リンクを押すと、スクリプトとして動きます。", events: [
                .link(from: "badInput", to: "badCheck", .failure),
                .text("badCheck", "変わらない"),
                .link(from: "badCheck", to: "badResult", .failure),
                .text("badResult", "押すと、動く"), .mark(["badResult"], .failure),
                .link(from: "goodInput", to: "goodCheck", .response),
                .text("goodCheck", "変わらない"),
                .link(from: "goodCheck", to: "goodResult", .response),
                .text("goodResult", "開く"), .mark(["goodResult"], .response),
            ], secondsPerEvent: 0.35),
            .init(caption: "URLを解析してスキームを取り出し、http: と https: だけをリンクにします。ほかのスキームは、リンクにせず、文字で表示します。", events: [
                .text("checkHead", "スキーム"),
                .link(from: "badInput", to: "badCheck", .failure),
                .text("badCheck", "javascript:"),
                .link(from: "badCheck", to: "badResult", .failure, isBlocked: true),
                .text("badResult", "文字で表示"), .mark(["badResult"], .response),
                .link(from: "goodInput", to: "goodCheck", .response),
                .text("goodCheck", "https:"),
                .link(from: "goodCheck", to: "goodResult", .response),
                .text("goodResult", "開く"), .mark(["goodResult"], .response),
            ], startsNewPage: true, secondsPerEvent: 0.35),
        ]
    )

    private static let script: InjectionDiagram = {
        func lines(_ name: InjectionDiagram.Piece) -> [[InjectionDiagram.Piece]] {
            [[.init(text: "<script>")], [.init(text: "user = {\"name\":\"")], [name, .init(text: "\"}")], [.init(text: "</script>")]]
        }
        return InjectionDiagram(
            outputTitle: "ブラウザに届くHTML",
            resultTitle: "ブラウザの動き",
            pages: [
                .init(
                    caption: "利用者の情報をJSONに変え、scriptの中に書いて渡します。ふつうの名前なら、文字列として読み込まれます。",
                    input: "花子",
                    lines: lines(.init(text: "花子", role: .value)),
                    verdict: "入力は、文字列のまま",
                    results: [("user.name は「花子」", .response)]
                ),
                .init(
                    caption: "ブラウザは、JavaScriptの文字列の中でも、</script>を見つけるとスクリプトを終えます。その後ろは、HTMLになります。",
                    input: "</script><img onerror=…>",
                    lines: lines(.init(text: "</script><img onerror=…>", role: .command)),
                    verdict: "scriptが途中で終わり、要素になった",
                    results: [("onerrorの処理を実行", .failure)]
                ),
                .init(
                    caption: "JSONの中の<を、\\u003cに変えます。HTMLのタグには見えず、JavaScriptが読むと、元の<に戻ります。",
                    input: "</script><img onerror=…>",
                    lines: lines(.init(text: "\\u003c/script>\\u003cimg onerror=…>", role: .value)),
                    verdict: "入力は、文字列のまま",
                    results: [("user.name は、入力と同じ文字", .response)]
                ),
            ]
        )
    }()

    private static let sanitize: BlockDiagram = {
        let kept = ["<b>太字</b>", "<a href=\"https:…\">"]
        let removed = [("<a href=\"javascript:…\">", "hrefを除く"), ("<img src=x onerror=…>", "onerrorを除く"), ("<script>…</script>", "要素ごと除く")]
        let codes = kept + removed.map(\.0)
        func y(_ index: Int) -> CGFloat { 26 + CGFloat(index) * 36 }
        return BlockDiagram(
            blocks: [
                .init(id: "codeHead", text: "投稿されたHTML", x: 0, width: 0.56, y: 0, style: .label),
                .init(id: "resultHead", text: "画面に入れるもの", x: 0.68, width: 0.32, y: 0, style: .label),
            ] + codes.indices.flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "code\(index)", text: codes[index], x: 0, width: 0.56, y: y(index)),
                    .init(id: "result\(index)", text: "", x: 0.68, width: 0.32, y: y(index)),
                ]
            },
            steps: [
                .init(caption: "許可する要素と属性の一覧を、先に決めておきます。太字やリンクなど、一覧にあるものは、そのまま残します。", events: kept.indices.flatMap { index -> [BlockDiagram.Event] in
                    [.link(from: "code\(index)", to: "result\(index)", .response), .text("result\(index)", "そのまま"), .mark(["result\(index)"], .response)]
                }, secondsPerEvent: 0.5),
                .init(caption: "一覧にない属性や要素は、除きます。除くものを一覧にすると、書き漏らした1つで動いてしまうためです。", events: removed.indices.flatMap { offset -> [BlockDiagram.Event] in
                    let index = kept.count + offset
                    return [.link(from: "code\(index)", to: "result\(index)", .note), .text("result\(index)", removed[offset].1), .mark(["result\(index)"], .note)]
                }, secondsPerEvent: 0.5),
            ]
        )
    }()

    private static let upload = RegionDiagram(
        regions: [
            .init(title: "app.example.com（アプリ）", x: 0, width: 1, y: 0, height: 92),
            .init(title: "files.example.net（ファイル用）", x: 0, width: 1, y: 132, height: 64, steps: 2 ... 2),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "file", text: "投稿された a.svg", x: 0.04, width: 0.42, y: 28),
                .init(id: "account", text: "注文の画面", x: 0.63, width: 0.33, y: 28),
                .init(id: "note", text: "", x: 0, width: 1, y: 60, style: .label),
                .init(id: "other", text: "", x: 0.59, width: 0.38, y: 160),
                .init(id: "otherNote", text: "", x: 0, width: 1, y: 200, style: .label),
            ],
            steps: [
                .init(caption: "SVGの画像には、スクリプトを書けます。<img>で表示しても動きませんが、ファイルのURLを直接開くと動きます。", events: [
                    .mark(["file"], .failure),
                    .text("note", "URLを直接開くと、スクリプトが動く"), .mark(["note"], .failure),
                ]),
                .init(caption: "アプリと同じドメインで配信していると、動いたスクリプトが、開いた人の画面の内容を読めます。", events: [
                    .link(from: "file", to: "account", .failure),
                    .mark(["account"], .failure),
                    .text("note", "同じドメインなので、読める"), .mark(["note"], .failure),
                ]),
                .init(caption: "別のドメインから配信します。スクリプトが動いても、アプリの画面の内容は読めません。", events: [
                    .text("file", ""),
                    .text("other", "投稿された a.svg"),
                    .mark(["other"], .failure),
                    .link(from: "other", to: "account", .failure, isBlocked: true),
                    .text("otherNote", "別のドメインなので、読めない"), .mark(["otherNote"], .response),
                ], startsNewPage: true),
            ]
        )
    )

    private static let csp: BlockDiagram = {
        let rows = [("own", "nonce=r4nd のapp.js"), ("inline", "入り込んだonerror"), ("external", "別サイトのe.js")]
        return BlockDiagram(
            blocks: [
                .init(id: "header", text: "CSPなし", x: 0, width: 1, y: 0),
                .init(id: "sourceHead", text: "ページの中のスクリプト", x: 0, width: 0.58, y: 40, style: .label),
                .init(id: "resultHead", text: "ブラウザの動き", x: 0.7, width: 0.3, y: 40, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                let y = 68 + CGFloat(index) * 38
                return [
                    .init(id: rows[index].0, text: rows[index].1, x: 0, width: 0.58, y: y),
                    .init(id: rows[index].0 + "Result", text: "", x: 0.74, width: 0.26, y: y),
                ]
            },
            steps: [
                .init(caption: "何も指定しないと、ページの中のスクリプトはすべて動きます。ブラウザは、どれがアプリのものか区別できません。", events: rows.flatMap { row -> [BlockDiagram.Event] in
                    let tone: DiagramTone = row.0 == "own" ? .response : .failure
                    return [.link(from: row.0, to: row.0 + "Result", tone), .text(row.0 + "Result", "実行"), .mark([row.0 + "Result"], tone)]
                }, secondsPerEvent: 0.35),
                .init(caption: "CSPのヘッダーに、nonceの値を書きます。同じ値を付けたスクリプトだけが動きます。", events: [
                    .text("header", "script-src 'nonce-r4nd'"),
                    .mark(["header"], .request),
                    .link(from: "own", to: "ownResult", .response),
                    .text("ownResult", "実行"),
                    .mark(["ownResult"], .response),
                ], startsNewPage: true, secondsPerEvent: 0.5),
                .init(caption: "入り込んだスクリプトには、この値がないため、ブラウザが止めます。値はレスポンスごとに変えるので、攻撃者は前もって書けません。", events: ["inline", "external"].flatMap { id -> [BlockDiagram.Event] in
                    [.link(from: id, to: id + "Result", .failure, isBlocked: true), .text(id + "Result", "止める"), .mark([id + "Result"], .response)]
                }, secondsPerEvent: 0.5),
            ]
        )
    }()

    private static let rollout = SequenceDiagram(
        participants: ["アプリ", "ブラウザ", "報告先"],
        steps: [
            .init(caption: "報告だけのヘッダーを返します。スクリプトは止まらず、ルールに反したものだけが、報告先に届きます。", events: [
                .message(from: 0, to: 1, "HTML", detail: "報告だけのCSP", tone: .response),
                .note(at: 1, "すべて動く"),
                .message(from: 1, to: 2, "onclickなど2件", tone: .note),
            ]),
            .init(caption: "報告を見て、自分のonclickを直します。残ったonerrorに見覚えがなければ、入り込んだスクリプトかもしれません。", events: [
                .note(at: 0, "onclickを直す", tone: .response),
                .message(from: 0, to: 1, "HTML", detail: "報告だけのCSP", tone: .response),
                .message(from: 1, to: 2, "onerrorの1件", tone: .failure),
            ]),
            .init(caption: "自分のコードによる報告がなくなったら、実行を止めるヘッダーに変えます。報告も、続けて受け取ります。", events: [
                .message(from: 0, to: 1, "HTML", detail: "止めるCSP", tone: .response),
                .note(at: 1, "onerrorを止める", tone: .response),
                .message(from: 1, to: 2, "止めたonerror", tone: .note),
            ]),
        ]
    )

    private static let trace = BlockDiagram(
        blocks: [
            .init(id: "source", text: "const q = params.get(\"q\")", x: 0, width: 0.7, y: 0),
            .init(id: "sourceNote", text: "", x: 0.71, width: 0.29, y: 0, style: .label),
            .init(id: "middle", text: "const text = q + \"の検索結果\"", x: 0, width: 0.7, y: 54),
            .init(id: "sink", text: "title.innerHTML = text", x: 0, width: 0.7, y: 108),
            .init(id: "sinkNote", text: "", x: 0.71, width: 0.29, y: 108, style: .label),
            .init(id: "testHead", text: "", x: 0, width: 0.4, y: 150, style: .label),
            .init(id: "test", text: "", x: 0, width: 0.32, y: 176),
            .init(id: "shown", text: "", x: 0.44, width: 0.56, y: 176),
        ],
        steps: [
            .init(caption: "値を画面に入れる書き方を、検索で見つけます。ここでは、innerHTMLです。", events: [
                .mark(["sink"], .failure),
                .text("sinkNote", "画面に入る"), .mark(["sinkNote"], .failure),
            ]),
            .init(caption: "入れた値を、逆にたどります。URLや投稿など、外から届く値に行き着けば、直す対象です。", events: [
                .link(from: "sink", to: "middle", .note),
                .link(from: "middle", to: "source", .note),
                .mark(["source"], .note),
                .text("sourceNote", "外から届く"), .mark(["sourceNote"], .note),
            ]),
            .init(caption: "場所に合う書き方に直します。タグを入力し、文字のまま表示されることを、テストに残します。", events: [
                .text("sink", "title.textContent = text"),
                .mark(["sink"], .response),
                .text("sinkNote", "文字で入る"), .mark(["sinkNote"], .response),
                .text("testHead", "テストで試す値"),
                .text("test", "<b>x</b>"),
                .link(from: "test", to: "shown", .response),
                .text("shown", "<b>x</b>の検索結果"), .mark(["shown"], .response),
            ], secondsPerEvent: 0.45),
        ]
    )
}
