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
        participants: ["攻撃者\nレビューを投稿する", "アプリ\n商品のページを返す", "ブラウザ\n閲覧者が使う"],
        steps: [
            .init(caption: "攻撃者が、スクリプト入りのタグを投稿します。", events: [
                .note(at: 0, "レビューの文に、タグを書く\nonerror＝画像を読めないと動くスクリプト", tone: .failure),
                .message(from: 0, to: 1, "投稿", detail: "<img src=x\nonerror=…>", tone: .failure),
                .note(at: 1, "文字を変えずに保存"),
            ]),
            .init(caption: "ページを開くと、投稿がHTMLになって動きます。", events: [
                .message(from: 2, to: 1, "GET /items/7", detail: "商品を見る", tone: .request),
                .message(from: 1, to: 2, "HTML", detail: "投稿のタグが\nそのまま混ざる", tone: .failure),
                .note(at: 2, "画像 x はないので\nonerrorのスクリプトが動く", tone: .failure),
            ]),
            .init(caption: "閲覧者として操作され、画面も読まれます。", events: [
                .marker("攻撃者のスクリプトが動いた後"),
                .note(at: 2, "アプリ自身のスクリプトと\n区別されず、同じことができる", tone: .failure),
                .message(from: 2, to: 1, "POST /email", detail: "アドレスの変更\nCookie付き", tone: .failure),
                .note(at: 1, "Cookieがあるので\n閲覧者の操作として受け付ける", tone: .failure),
                .message(from: 2, to: 0, "画面の内容", detail: "攻撃者へ送る", tone: .failure),
            ], startsNewPage: true),
        ]
    )

    private static let kinds = SequenceDiagram(
        participants: ["攻撃者", "サーバー\nアプリ", "ブラウザ\n利用者が使う"],
        steps: [
            .init(caption: "保存型は、保存した値がHTMLに混ざります。", events: [
                .marker("保存型"),
                .message(from: 0, to: 1, "投稿", detail: "<img src=x\nonerror=…>", tone: .failure),
                .note(at: 1, "データベースに保存"),
                .message(from: 2, to: 1, "ページを開く", tone: .request),
                .message(from: 1, to: 2, "HTML", detail: "保存した値が\nタグになる", tone: .failure),
                .note(at: 2, "開いた全員の画面で動く", tone: .failure),
            ]),
            .init(caption: "反射型は、URLの値がHTMLに混ざります。", events: [
                .marker("反射型"),
                .message(from: 0, to: 2, "リンクを開かせる", detail: "/search?q=<img…>", tone: .failure),
                .message(from: 2, to: 1, "リクエスト", detail: "?q=<img…>", tone: .request),
                .message(from: 1, to: 2, "HTML", detail: "URLの値が\nタグになる", tone: .failure),
                .note(at: 2, "リンクを開いた人の画面で動く", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "DOM型は、ブラウザの中だけで混ざります。", events: [
                .marker("DOM型"),
                .message(from: 0, to: 2, "リンクを開かせる", detail: "/search#q=<img…>", tone: .failure),
                .message(from: 2, to: 1, "リクエスト", detail: "#の後ろは\n送らない", tone: .request),
                .message(from: 1, to: 2, "HTML", detail: "攻撃の値はない", tone: .response),
                .note(at: 2, "アプリのJavaScriptが\n#の値をinnerHTMLに入れると\nタグになって動く", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "どの型も、HTMLに入れるところで防ぎます。", events: [
                .marker("防ぐのは、HTMLに入れるところ"),
                .note(at: 1, "保存型と反射型\n記号を文字に変えて(エスケープ)\nHTMLに入れる", tone: .response),
                .message(from: 1, to: 2, "HTML", detail: "文字として届く", tone: .response),
                .note(at: 2, "DOM型\ntextContentを使い\n文字として入れる", tone: .response),
                .note(at: 2, "タグにならず、文字で表示", tone: .response),
            ], startsNewPage: true),
        ]
    )

    private static let escape = BlockDiagram(
        blocks: [
            .init(id: "title", text: "ふつうの文字を入力した場合", x: 0, width: 1, y: 0, style: .label),
            .init(id: "inputName", text: "入力", x: 0, width: 0.17, y: 32, style: .label),
            .init(id: "input", text: " ", x: 0.18, width: 0.82, y: 32),
            .init(id: "htmlName", text: "返す\nHTML", x: 0, width: 0.17, y: 93, style: .label, lines: 2),
            .init(id: "open", text: "<p>", x: 0.18, width: 0.1, y: 100),
            .init(id: "value", text: " ", x: 0.29, width: 0.59, y: 100),
            .init(id: "close", text: "</p>", x: 0.89, width: 0.11, y: 100),
            .init(id: "screenName", text: "画面", x: 0, width: 0.17, y: 168, style: .label),
            .init(id: "screen", text: " ", x: 0.18, width: 0.82, y: 168),
            .init(id: "result", text: "", x: 0.18, width: 0.82, y: 200, style: .note),
        ],
        steps: [
            .init(caption: "入力した文字を、HTMLに入れて返します。", events: [
                .text("input", "おいしい", .request),
                .together([.link(from: "input", to: "value", .request, label: "HTMLに入れる"), .text("value", "おいしい", .request)]),
                .together([.link(from: "value", to: "screen", .response, label: "文字なので、そのまま表示"), .text("screen", "おいしい", .response)]),
            ]),
            .init(caption: "タグを入れると、処理が動いてしまいます。", events: [
                .text("title", "入力したタグを、そのまま返す場合"),
                .together([.mark(["title"], .failure), .text("input", "<img src=x onerror=…>", .failure)]),
                .together([.link(from: "input", to: "value", .failure, label: "そのまま入れる"), .text("value", "<img src=x onerror=…>", .failure)]),
                .together([.link(from: "value", to: "screen", .failure, label: "タグなので、画像を読み込む"), .text("screen", "画像を読み込めない", .failure)]),
                .text("result", "読めないときの処理(onerror)が動く", .failure),
            ], startsNewPage: true),
            .init(caption: "記号を変えて入れると、文字のまま出ます。", events: [
                .text("title", "記号を、文字を表す書き方に変える場合（エスケープ）"),
                .together([.mark(["title"], .response), .text("input", "<img src=x onerror=…>", .failure)]),
                .together([.link(from: "input", to: "value", .response, label: "< を &lt; に、> を &gt; に変える"), .text("value", "&lt;img src=x onerror=…&gt;", .response)]),
                .together([.link(from: "value", to: "screen", .response, label: "タグではなく、記号の文字と読む"), .text("screen", "<img src=x onerror=…>", .response)]),
                .text("result", "入力と同じ文字が見えるだけで、動かない", .response),
            ], startsNewPage: true),
        ]
    )

    private static let places: BlockDiagram = {
        let rows: [(code: String, result: String, isSafe: Bool, extra: String)] = [
            ("<p>値</p>", "防げる\n<が文字になり、タグが作れない", true, "エスケープだけでよい"),
            ("<input value=\"値\">", "防げる\n\"も文字になり、値が終わらない", true, "エスケープだけでよい"),
            ("<input value=値>", "防げない\n空白の後ろが、別の属性になる", false, "引用符で囲む\nvalue=\"値\" と書く"),
            ("<a href=\"値\">", "防げない\nスクリプトを書けるURLがある", false, "URLの先頭を確かめる\nhttp:とhttps:だけにする"),
            ("<script>値</script>", "防げない\n値が、処理として読まれる", false, "JSONにして渡す\n<は \\u003c に変える"),
        ]
        func y(_ index: Int) -> CGFloat { 28 + CGFloat(index) * 46 }
        func results(_ isSafe: Bool) -> [BlockDiagram.Event] {
            rows.indices.filter { rows[$0].isSafe == isSafe }.map { .text("result\($0)", rows[$0].result, isSafe ? .response : .failure) }
        }
        return BlockDiagram(
            blocks: [
                .init(id: "codeHead", text: "入力した値を置く場所", x: 0, width: 0.42, y: 0, style: .label),
                .init(id: "resultHead", text: "エスケープだけで防げるか", x: 0.44, width: 0.56, y: 0, style: .label),
                .init(id: "note", text: "", x: 0, width: 1, y: y(rows.count) + 4, style: .note),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "code\(index)", text: rows[index].code, x: 0, width: 0.42, y: y(index), lines: 2),
                    .init(id: "result\(index)", text: " ", x: 0.44, width: 0.56, y: y(index), lines: 2),
                ]
            },
            steps: [
                .init(caption: "この2つの場所は、エスケープで防げます。", events: results(true)),
                .init(caption: "ほかの場所は、エスケープしても動きます。", events: results(false) + [
                    .text("note", "<や>を使わなくても、スクリプトを書ける場所", .failure),
                ]),
                .init(caption: "防げない3つには、別の対策を加えます。", events: [
                    .text("resultHead", "場所に合わせて加える対策"),
                    .text("result0", rows[0].extra), .text("result1", rows[1].extra),
                ] + rows.indices.filter { !rows[$0].isSafe }.map { .text("result\($0)", rows[$0].extra, .response) } + [
                    .text("note", "テンプレートが自動でエスケープしても必要", .note),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let attribute = BlockDiagram(
        blocks: [
            .init(id: "title", text: "テンプレートに value={{ name }} と書く場合", x: 0, width: 1, y: 0, style: .label),
            .init(id: "inputName", text: "入力", x: 0, width: 0.17, y: 32, style: .label),
            .init(id: "input", text: " ", x: 0.18, width: 0.82, y: 32),
            .init(id: "htmlName", text: "返す\nHTML", x: 0, width: 0.17, y: 93, style: .label, lines: 2),
            .init(id: "open", text: "<input value=", x: 0.18, width: 0.33, y: 100),
            .init(id: "value", text: " ", x: 0.52, width: 0.39, y: 100),
            .init(id: "valueHead", text: "", x: 0.52, width: 0.09, y: 100),
            .init(id: "extra", text: "", x: 0.62, width: 0.29, y: 100),
            .init(id: "close", text: ">", x: 0.92, width: 0.08, y: 100),
            .init(id: "valueNote", text: "", x: 0.31, width: 0.29, y: 132, style: .note, lines: 2),
            .init(id: "extraNote", text: "", x: 0.62, width: 0.38, y: 132, style: .note, lines: 2),
            .init(id: "wholeNote", text: "", x: 0.31, width: 0.69, y: 132, style: .note, lines: 2),
            .init(id: "screenName", text: "画面", x: 0, width: 0.17, y: 216, style: .label),
            .init(id: "screen", text: " ", x: 0.18, width: 0.82, y: 216),
        ],
        steps: [
            .init(caption: "引用符がないと、属性を足されます。", events: [
                .together([.mark(["title"], .failure), .text("input", "x onfocus=…", .failure)]),
                .together([.link(from: "input", to: "value", .failure, label: "<や>がなく、エスケープしても同じ"), .text("value", "x onfocus=…", .failure)]),
                .together([.text("value", ""), .text("valueHead", "x", .response), .text("extra", "onfocus=…", .failure)]),
                .text("valueNote", "値は、空白の\n前まで", .response),
                .text("extraNote", "空白の後ろは\n別の属性になる", .failure),
                .together([.link(from: "extraNote", to: "screen", .failure, label: "欄を選んだとき"), .text("screen", "onfocusに書いた処理が動く", .failure)]),
            ]),
            .init(caption: "引用符で囲むと、入力の全体が値になります。", events: [
                .text("title", "value=\"{{ name }}\" と、引用符で囲む場合"), .text("open", "<input value=\""), .text("close", "\">"),
                .together([.mark(["title"], .response), .text("input", "x onfocus=…", .failure)]),
                .together([.link(from: "input", to: "value", .response, label: "\" と \" の間に入れる"), .text("value", "x onfocus=…", .response)]),
                .text("wholeNote", "空白があっても\n次の \" までが値になる", .response),
                .together([.link(from: "wholeNote", to: "screen", .response, label: "欄に文字が出るだけ"), .text("screen", "x onfocus=…", .response)]),
            ], startsNewPage: true),
            .init(caption: "入力に引用符があっても、値は終わりません。", events: [
                .text("title", "引用符で囲み、入力にも引用符がある場合"), .text("open", "<input value=\""), .text("close", "\">"),
                .together([.mark(["title"], .response), .text("input", "\" onfocus=…", .failure)]),
                .together([.link(from: "input", to: "value", .response, label: "エスケープで \" を &quot; に変える"), .text("value", "&quot; onfocus=…", .response)]),
                .text("wholeNote", "&quot; は、文字の \" と読まれ\n値は終わらない", .response),
                .together([.link(from: "wholeNote", to: "screen", .response, label: "欄に文字が出るだけ"), .text("screen", "\" onfocus=…", .response)]),
            ], startsNewPage: true),
        ]
    )

    private static let url: BlockDiagram = {
        let bad = 0.2, good = 0.61, width = 0.39
        return BlockDiagram(
            blocks: [
                .init(id: "title", text: "プロフィールのリンク先を、エスケープするだけの場合", x: 0, width: 1, y: 0, style: .label),
                .init(id: "inputName", text: "入力した\nURL", x: 0, width: 0.18, y: 24, style: .label, lines: 2),
                .init(id: "badInput", text: "javascript:…", x: bad, width: width, y: 31),
                .init(id: "goodInput", text: "https://…", x: good, width: width, y: 31),
                .init(id: "badInputNote", text: "", x: bad, width: width, y: 61, style: .note, lines: 2),
                .init(id: "goodInputNote", text: "", x: good, width: width, y: 61, style: .note, lines: 2),
                .init(id: "middleName", text: "返す\nHTML", x: 0, width: 0.18, y: 150, style: .label, lines: 2),
                .init(id: "badMiddle", text: " ", x: bad, width: width, y: 150, lines: 2),
                .init(id: "goodMiddle", text: " ", x: good, width: width, y: 150, lines: 2),
                .init(id: "resultName", text: "画面", x: 0, width: 0.18, y: 239, style: .label, lines: 2),
                .init(id: "badResult", text: " ", x: bad, width: width, y: 239, lines: 2),
                .init(id: "goodResult", text: " ", x: good, width: width, y: 239, lines: 2),
                .init(id: "note", text: "", x: 0, width: 1, y: 287, style: .note),
            ],
            steps: [
                .init(caption: "エスケープしても、スクリプトが動きます。", events: [
                    .together([.mark(["title", "badInput"], .failure), .text("badInputNote", "スクリプトを\n書けるURL", .failure)]),
                    .together([.link(from: "badInputNote", to: "badMiddle", .failure, label: "エスケープしても同じ"), .text("badMiddle", "<a href=\n\"javascript:…\">", .failure)]),
                    .together([.link(from: "badMiddle", to: "badResult", .failure, label: "リンクを押す"), .text("badResult", "スクリプトが動く", .failure)]),
                    .together([.mark(["goodInput"], .response), .text("goodInputNote", "ページを開く\nふつうのURL", .response)]),
                    .together([.link(from: "goodInputNote", to: "goodMiddle", .response, label: "エスケープしても同じ"), .text("goodMiddle", "<a href=\n\"https://…\">", .response)]),
                    .together([.link(from: "goodMiddle", to: "goodResult", .response, label: "リンクを押す"), .text("goodResult", "ページが開く", .response)]),
                ]),
                .init(caption: "URLの先頭を見て、リンクにするかを決めます。", events: [
                    .text("title", "URLの先頭（スキーム）を確かめる場合"), .text("middleName", "スキーム"),
                    .together([.mark(["title"], .response), .text("note", "リンクにするのは、http: と https: だけ")]),
                    .together([.link(from: "badInput", to: "badMiddle", .failure, label: "先頭を取り出す"), .text("badMiddle", "javascript:\n許可していない", .failure)]),
                    .together([.link(from: "badMiddle", to: "badResult", .failure, isBlocked: true), .text("badResult", "リンクにせず\n文字で出す", .response)]),
                    .together([.link(from: "goodInput", to: "goodMiddle", .response, label: "先頭を取り出す"), .text("goodMiddle", "https:\n許可している", .response)]),
                    .together([.link(from: "goodMiddle", to: "goodResult", .response), .text("goodResult", "リンクにする", .response)]),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let script = BlockDiagram(
        blocks: [
            .init(id: "title", text: "サーバーで読んだ名前を、画面のコードに渡す場合", x: 0, width: 1, y: 0, style: .label),
            .init(id: "inputName", text: "名前の\n入力", x: 0, width: 0.17, y: 25, style: .label, lines: 2),
            .init(id: "input", text: " ", x: 0.18, width: 0.82, y: 32),
            .init(id: "htmlName", text: "返す\nHTML", x: 0, width: 0.17, y: 93, style: .label, lines: 2),
            .init(id: "open", text: "<script>user={\"name\":\"", x: 0.18, width: 0.82, y: 100),
            .init(id: "value", text: " ", x: 0.18, width: 0.82, y: 130),
            .init(id: "end", text: "", x: 0.18, width: 0.29, y: 130),
            .init(id: "tag", text: "", x: 0.49, width: 0.51, y: 130),
            .init(id: "close", text: "\"}</script>", x: 0.18, width: 0.82, y: 160),
            .init(id: "endNote", text: "", x: 0, width: 0.47, y: 192, style: .note, lines: 2),
            .init(id: "tagNote", text: "", x: 0.49, width: 0.51, y: 192, style: .note, lines: 2),
            .init(id: "valueNote", text: "", x: 0.18, width: 0.82, y: 192, style: .note, lines: 2),
            .init(id: "resultName", text: "ブラウザ", x: 0, width: 0.17, y: 274, style: .label),
            .init(id: "result", text: " ", x: 0.18, width: 0.82, y: 274),
        ],
        steps: [
            .init(caption: "名前を、スクリプトの中に書いて渡します。", events: [
                .text("input", "花子", .request),
                .together([.link(from: "input", to: "open", .request, label: "JSONにして、間に入れる"), .text("value", "花子", .request)]),
                .text("valueNote", "\" と \" の間なので\nJavaScriptの文字列になる", .response),
                .together([.link(from: "valueNote", to: "result", .response, label: "JavaScriptとして読む"), .text("result", "名前は「花子」", .response)]),
            ]),
            .init(caption: "終了タグがあると、途中で終わります。", events: [
                .text("title", "名前に </script> がある場合"),
                .together([.mark(["title"], .failure), .text("input", "</script><img src=x onerror=…>", .failure)]),
                .together([.link(from: "input", to: "open", .failure, label: "JSONにして、間に入れる"), .text("value", "</script><img src=x onerror=…>", .failure)]),
                .together([.text("value", ""), .text("end", "</script>", .failure), .text("tag", "<img src=x onerror=…>", .failure)]),
                .text("endNote", "文字列の中でも\nここでスクリプトが終わる", .failure),
                .text("tagNote", "後ろは、HTMLの\nタグとして読まれる", .failure),
                .together([.link(from: "tagNote", to: "result", .failure, label: "画像を読めないと"), .text("result", "onerrorに書いた処理が動く", .failure)]),
            ], startsNewPage: true),
            .init(caption: "<を変えて入れると、文字列のまま読めます。", events: [
                .text("title", "<を \\u003c に変えて入れる場合"),
                .together([.mark(["title"], .response), .text("input", "</script><img src=x onerror=…>", .failure)]),
                .together([.link(from: "input", to: "open", .response, label: "< を \\u003c に変える"), .text("value", "\\u003c/script>\\u003cimg src=x onerror=…>", .response)]),
                .text("valueNote", "< がないので、タグに見えない\n→ スクリプトは途中で終わらない", .response),
                .together([.link(from: "valueNote", to: "result", .response, label: "\\u003c は、読むと < に戻る"), .text("result", "名前は、入力と同じ文字", .response)]),
            ], startsNewPage: true),
        ]
    )

    private static let sanitize: BlockDiagram = {
        let kept = [("<b>太字</b>", "そのまま残す"), ("<a href=\"https:…\">", "そのまま残す")]
        let removed = [
            ("<a href=\"javascript:…\">", "hrefを除く\nリンクにならない"),
            ("<img src=x onerror=…>", "onerrorを除く\n処理は動かない"),
            ("<script>…</script>", "要素ごと除く\n何も残らない"),
        ]
        let rows = kept + removed
        func y(_ index: Int) -> CGFloat { 92 + CGFloat(index) * 46 }
        /// 一覧と投稿の表を使わないページで、消しておく
        let hidden: [BlockDiagram.Event] = (["listHead", "list", "codeHead", "resultHead"] + rows.indices.flatMap { ["code\($0)", "result\($0)"] }).map { .text($0, "") }
        return BlockDiagram(
            blocks: [
                .init(id: "listHead", text: "先に決めておく、許可の一覧", x: 0, width: 1, y: 0, style: .label),
                .init(id: "list", text: "要素：b、a、img\n属性：href（http:とhttps:だけ）、src", x: 0, width: 1, y: 24, lines: 2),
                .init(id: "codeHead", text: "投稿されたHTML", x: 0, width: 0.52, y: 66, style: .label),
                .init(id: "resultHead", text: "画面に入れるもの", x: 0.68, width: 0.32, y: 66, style: .label),
            ] + rows.indices.flatMap { index -> [BlockDiagram.Block] in
                [
                    .init(id: "code\(index)", text: rows[index].0, x: 0, width: 0.52, y: y(index), lines: 2),
                    .init(id: "result\(index)", text: " ", x: 0.68, width: 0.32, y: y(index), lines: 2),
                ]
            } + [
                .init(id: "introHead", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "intro", text: "", x: 0.2, width: 0.6, y: 26),
                .init(id: "escaped", text: "", x: 0, width: 0.47, y: 112, lines: 2),
                .init(id: "sanitized", text: "", x: 0.53, width: 0.47, y: 112, lines: 2),
                .init(id: "introNote", text: "", x: 0, width: 1, y: 160, style: .note),
                .init(id: "denyHead", text: "", x: 0, width: 1, y: 0, style: .label),
                .init(id: "deny", text: "", x: 0, width: 1, y: 26),
                .init(id: "denyCode", text: "", x: 0, width: 0.5, y: 66),
                .init(id: "denyResult", text: "", x: 0.64, width: 0.36, y: 66),
                .init(id: "denyNote", text: "", x: 0, width: 1, y: 98, style: .note),
                .init(id: "allowHead", text: "", x: 0, width: 1, y: 148, style: .label),
                .init(id: "allow", text: "", x: 0, width: 1, y: 174),
                .init(id: "allowCode", text: "", x: 0, width: 0.5, y: 214),
                .init(id: "allowResult", text: "", x: 0.64, width: 0.36, y: 214),
                .init(id: "allowNote", text: "", x: 0, width: 1, y: 246, style: .note),
            ],
            steps: [
                .init(caption: "エスケープすると、太字のタグも働きません。", events: hidden + [
                    .text("introHead", "太字やリンクを使える投稿欄"), .text("intro", "<b>太字</b>"),
                    .together([.link(from: "intro", to: "escaped", .failure, label: "エスケープ"), .text("escaped", "画面：<b>太字</b>\nタグが、そのまま見える", .failure)]),
                    .together([.link(from: "intro", to: "sanitized", .response, label: "サニタイズ"), .text("sanitized", "画面：太字\nタグとして働く", .response)]),
                    .text("introNote", "サニタイズ：許可したものだけを残す", .response),
                ], startsNewPage: true),
                .init(caption: "許可したものは、そのまま残します。", events: [.mark(["list"], .response)] + kept.indices.map { index in
                    .together([.link(from: "code\(index)", to: "result\(index)", .response, label: "許可あり"), .text("result\(index)", rows[index].1, .response)])
                }, startsNewPage: true),
                .init(caption: "一覧にない属性や要素は、除きます。", events: removed.indices.map { offset in
                    let index = kept.count + offset
                    return .together([.link(from: "code\(index)", to: "result\(index)", .note, label: "許可なし"), .text("result\(index)", rows[index].1, .note)])
                }),
                .init(caption: "許可を一覧にすると、書き漏らしても安全です。", events: hidden + [
                        .text("denyHead", "除くものを一覧にする場合"), .text("deny", "除く：script、onerror"), .text("denyCode", "<input onfocus=…>"),
                        .text("allowHead", "許可するものを一覧にする場合"), .text("allow", "許可：b、a、img…"), .text("allowCode", "<input onfocus=…>"),
                        .together([.mark(["denyHead"], .failure), .link(from: "denyCode", to: "denyResult", .failure), .text("denyResult", "残って動く", .failure)]),
                        .text("denyNote", "onfocusを書き漏らすと、攻撃に使われる", .failure),
                        .together([.mark(["allowHead"], .response), .link(from: "allowCode", to: "allowResult", .response), .text("allowResult", "除く", .response)]),
                        .text("allowNote", "書いていないものは、すべて除かれる", .response),
                    ], startsNewPage: true),
            ]
        )
    }()

    private static let upload = RegionDiagram(
        regions: [
            .init(title: "app.example.com（アプリ）", x: 0, width: 1, y: 0, height: 234, steps: 0 ... 1),
            .init(title: "files.example.net（ファイル専用）", x: 0, width: 1, y: 0, height: 154, steps: 2 ... 2),
            .init(title: "app.example.com（アプリ）", x: 0, width: 1, y: 174, height: 60, steps: 2 ... 2),
        ],
        blocks: BlockDiagram(
            blocks: [
                .init(id: "file", text: "攻撃者が投稿した a.svg\nスクリプトを書いた画像", x: 0.17, width: 0.66, y: 26, lines: 2),
                .init(id: "shown", text: "", x: 0.03, width: 0.42, y: 114),
                .init(id: "run", text: "", x: 0.55, width: 0.42, y: 114),
                .init(id: "order", text: "注文の画面", x: 0.55, width: 0.42, y: 198),
                .init(id: "note", text: "", x: 0, width: 1, y: 242, style: .note),
            ],
            steps: [
                .init(caption: "SVGを直接開くと、スクリプトが動きます。", events: [
                    .mark(["file"], .failure),
                    .together([.link(from: "file", to: "shown", .response, label: "<img>で表示"), .text("shown", "画像が出るだけ", .response)]),
                    .together([.link(from: "file", to: "run", .failure, label: "URLを直接開く"), .text("run", "スクリプトが動く", .failure)]),
                ]),
                .init(caption: "同じドメインにあると、画面を読まれます。", events: [
                    .together([.link(from: "run", to: "order", .failure, label: "同じドメインなので読める"), .mark(["order"], .failure)]),
                    .text("note", "開いた人の注文の内容を読まれる", .failure),
                ]),
                .init(caption: "別のドメインに置くと、画面は読まれません。", events: [
                    .together([.link(from: "file", to: "run", .failure, label: "URLを直接開く"), .text("run", "スクリプトが動く", .failure)]),
                    .link(from: "run", to: "order", .failure, isBlocked: true),
                    .together([.mark(["order"], .response), .text("note", "別のドメインなので、アプリの画面は読めない", .response)]),
                ], startsNewPage: true),
            ]
        )
    )

    private static let csp: BlockDiagram = {
        let ids = ["own", "inline", "external"]
        func check(_ id: String, _ result: String, isAllowed: Bool, _ tone: DiagramTone) -> BlockDiagram.Event {
            .together([.link(from: id, to: id + "Result", isAllowed ? tone : .failure, isBlocked: !isAllowed), .text(id + "Result", result, tone)])
        }
        return BlockDiagram(
            blocks: [
                .init(id: "headerName", text: "アプリが返すヘッダー", x: 0, width: 1, y: 0, style: .label),
                .init(id: "header", text: "CSPなし\n動かすスクリプトを指定していない", x: 0, width: 1, y: 24, lines: 2),
                .init(id: "sourceHead", text: "ページの中のスクリプト", x: 0, width: 0.56, y: 74, style: .label),
                .init(id: "resultHead", text: "ブラウザ", x: 0.7, width: 0.3, y: 74, style: .label),
                .init(id: "note", text: "", x: 0, width: 1, y: 242, style: .note),
            ] + zip(ids, ["アプリの app.js", "エスケープの漏れで\n入り込んだ onerror", "入り込んだ e.js\n別サイトから読み込む"]).enumerated().flatMap { index, row -> [BlockDiagram.Block] in
                let y = 100 + CGFloat(index) * 46
                return [
                    .init(id: row.0, text: row.1, x: 0, width: 0.56, y: y, lines: 2),
                    .init(id: row.0 + "Result", text: " ", x: 0.7, width: 0.3, y: y, lines: 2),
                ]
            },
            steps: [
                .init(caption: "何も指定しないと、すべて動きます。", events: [
                    .mark(["header"], .failure),
                    check("own", "動く", isAllowed: true, .response),
                    check("inline", "動く", isAllowed: true, .failure),
                    check("external", "動く", isAllowed: true, .failure),
                    .text("note", "どれがアプリのものか、区別できない", .failure),
                ]),
                .init(caption: "決めた値の付いたものだけを、動かします。", events: [
                    .text("own", "アプリの app.js\nnonce=r4nd"), .text("inline", "入り込んだ onerror\nnonceなし"), .text("external", "入り込んだ e.js\nnonceなし"),
                    .text("headerName", "アプリが返すCSP（動かすスクリプトの指定）"),
                    .text("header", "CSP: script-src 'nonce-r4nd'\n付けた値（nonce）がr4ndのものだけ動かす", .request),
                    check("own", "動く\n値が同じ", isAllowed: true, .response),
                    check("inline", "止める\n値がない", isAllowed: false, .response),
                    check("external", "止める\n値がない", isAllowed: false, .response),
                    .text("note", "入り込んでも、動かない", .response),
                ], startsNewPage: true),
                .init(caption: "値は毎回変わるので、まねできません。", events: [
                    .text("own", "アプリの app.js\nnonce=k8wq"), .text("inline", "攻撃者が書いたscript\nnonce=r4nd（前の値）"), .text("external", ""), .text("externalResult", ""),
                    .text("headerName", "アプリが返すCSP（動かすスクリプトの指定）"),
                    .text("header", "CSP: script-src 'nonce-k8wq'\n次の応答では、別の値を作る"), .mark(["header"], .request),
                    check("own", "動く\n値が同じ", isAllowed: true, .response),
                    check("inline", "止める\n値が違う", isAllowed: false, .response),
                    .text("note", "次の値が分からないので、前もって書けない", .response),
                ], startsNewPage: true),
            ]
        )
    }()

    private static let rollout = SequenceDiagram(
        participants: ["アプリ\nHTMLを返す", "ブラウザ\n利用者が使う", "報告先\n違反を集める"],
        steps: [
            .init(caption: "止めずに、違反の報告だけを集めます。", events: [
                .marker("1. 報告だけを集める"),
                .message(from: 0, to: 1, "HTML", detail: "報告だけの\nCSPを付ける", tone: .response),
                .note(at: 1, "CSP＝動かすスクリプトの指定\n違反があっても、止めずに動かす"),
                .message(from: 1, to: 2, "違反の報告", detail: "onclick\nonerror", tone: .note),
                .note(at: 2, "onclick：アプリ自身のコード\n→ いま止めると、これも止まる\nonerror：見覚えがない"),
            ]),
            .init(caption: "自分のコードを直し、残った報告を調べます。", events: [
                .marker("2. 自分のコードを直す"),
                .note(at: 0, "onclickを、CSPに\n違反しない書き方に直す", tone: .response),
                .message(from: 0, to: 1, "HTML", detail: "報告だけの\nCSPを付ける", tone: .response),
                .message(from: 1, to: 2, "違反の報告", detail: "onerrorだけ", tone: .failure),
                .note(at: 2, "自分のコードではない\n→ 入り込んだものと疑い、調べる", tone: .failure),
            ], startsNewPage: true),
            .init(caption: "自分の違反がなくなったら、止めます。", events: [
                .marker("3. 止めるCSPに変える"),
                .message(from: 0, to: 1, "HTML", detail: "止めるCSPを\n付ける", tone: .response),
                .note(at: 1, "アプリのコードは動き\nonerrorだけが止まる", tone: .response),
                .message(from: 1, to: 2, "違反の報告", detail: "止めた\nonerror", tone: .note),
                .note(at: 2, "報告は、続けて受け取る"),
            ], startsNewPage: true),
        ]
    )

    private static let trace = BlockDiagram(
        blocks: [
            .init(id: "title", text: "1. 値を画面に入れる書き方を、検索で見つける", x: 0, width: 1, y: 0, style: .label),
            .init(id: "source", text: "const q = params.get(\"q\")", x: 0, width: 0.64, y: 39),
            .init(id: "sourceNote", text: "", x: 0.66, width: 0.34, y: 32, style: .note, lines: 2),
            .init(id: "middle", text: "const text = q + \"の検索結果\"", x: 0, width: 0.64, y: 105),
            .init(id: "sink", text: "title.innerHTML = text", x: 0, width: 0.64, y: 171),
            .init(id: "sinkNote", text: "", x: 0.66, width: 0.34, y: 164, style: .note, lines: 2),
            .init(id: "verdict", text: "", x: 0, width: 1, y: 214, style: .note),
            .init(id: "testHead", text: "", x: 0, width: 0.32, y: 214, style: .label),
            .init(id: "shownHead", text: "", x: 0.48, width: 0.52, y: 214, style: .label),
            .init(id: "test", text: "", x: 0, width: 0.32, y: 240),
            .init(id: "shown", text: "", x: 0.48, width: 0.52, y: 240),
            .init(id: "result", text: "", x: 0, width: 1, y: 272, style: .note),
        ],
        steps: [
            .init(caption: "画面に入れる箇所を、先に見つけます。", events: [
                .mark(["sink"], .failure),
                .text("sinkNote", "タグも有効に\nなる書き方", .failure),
                .text("verdict", "入力の側から探すと、経路が多く、漏れが出る", .note),
            ]),
            .init(caption: "入れた値を、出どころまでたどります。", events: [
                .together([.text("title", "2. 入れた値の出どころを、逆にたどる"), .text("verdict", "")]),
                .together([.link(from: "sink", to: "middle", .note, label: "textはどこから？"), .mark(["middle"], .note)]),
                .together([.link(from: "middle", to: "source", .note, label: "qはどこから？"), .mark(["source"], .note)]),
                .text("sourceNote", "URLの値\n外から届く", .note),
                .text("verdict", "外から届く値が、タグになる → 直す対象", .failure),
            ]),
            .init(caption: "書き方を直し、テストに残します。", events: [
                .text("title", "3. 文字として入れる書き方に直し、確かめる"), .text("sourceNote", "URLの値\n外から届く"),
                .text("sink", "title.textContent = text", .response),
                .text("sinkNote", "タグも文字の\nまま入れる", .response),
                .text("testHead", "テストの入力"),
                .text("test", "<b>x</b>", .request),
                .text("shownHead", "画面に出る文字"),
                .together([.link(from: "test", to: "shown", .response), .text("shown", "<b>x</b>の検索結果", .response)]),
                .text("result", "タグが文字のまま見えれば、直っている", .response),
            ], startsNewPage: true),
        ]
    )
}
