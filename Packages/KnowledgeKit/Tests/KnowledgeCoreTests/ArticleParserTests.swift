import Foundation
import Testing
@testable import KnowledgeCore

struct ArticleParserTests {
    private let head = "# 題名\n\n概要。\n\n"

    private func blocks(_ body: String) throws -> [ArticleBlock] {
        try ArticleParser.parse(id: "a", markdown: head + "## 節\n\n" + body).sections[0].blocks
    }

    private func plain(_ text: AttributedString) -> String { String(text.characters) }

    @Test func 題名と概要と節に分ける() throws {
        let article = try ArticleParser.parse(id: "a", markdown: head + "## 節1\n\n本文1\n\n## 節2\n\n本文2")
        #expect(article.title == "題名")
        #expect(article.summary == "概要。")
        #expect(article.sections.map(\.title) == ["節1", "節2"])
        #expect(article.sections.map(\.blocks.count) == [1, 1])
    }

    @Test func アニメーションのIDと説明を取り出す() throws {
        let article = try ArticleParser.parse(id: "a", markdown: head + "## 節\n\n本文\n\n![図の説明](scene:tcp-open)")
        #expect(article.sections[0].blocks.last == .scene(id: "tcp-open", description: "図の説明"))
        #expect(article.sceneIDs == ["tcp-open"])
    }

    @Test func 表の空のセルを補う() throws {
        guard case .table(let header, let rows) = try blocks("| A | B | C |\n| --- | --- | --- |\n| 1 |  | 3 |\n| 4 | 5 |  |")[0] else {
            Issue.record("表にならなかった")
            return
        }
        #expect(header.map(plain) == ["A", "B", "C"])
        #expect(rows.map { $0.map(plain) } == [["1", "", "3"], ["4", "5", ""]])
    }

    @Test func 引用の中の段落とコードと箇条書きを実務の枠にする() throws {
        guard case .practice(let inner) = try blocks("> 段落\n>\n> ```bash\n> curl -v \\\n>   https://example.com\n> ```\n>\n> 1. 一つ目\n> 2. 二つ目")[0] else {
            Issue.record("枠にならなかった")
            return
        }
        #expect(inner.count == 3)
        #expect(inner[1] == .code("curl -v \\\n  https://example.com"))
        guard case .list(let items, let isOrdered) = inner[2] else {
            Issue.record("箇条書きにならなかった")
            return
        }
        #expect(isOrdered)
        #expect(items.map(plain) == ["一つ目", "二つ目"])
    }

    @Test func 実務の枠の中の防ぎ方のある表を1行ごとのカードにする() throws {
        let table = "| 起きること | 原因 | 防ぎ方 |\n| --- | --- | --- |\n| 二重に登録される | 再送した | 一意制約を付ける |\n| 遅い |  | 計測する |"
        guard case .practice(let inner) = try blocks(table.split(separator: "\n").map { "> \($0)" }.joined(separator: "\n"))[0],
              case .cards(let cards) = inner[0] else {
            Issue.record("カードにならなかった")
            return
        }
        #expect(cards.map { $0.items.map { plain($0.text) } } == [["二重に登録される", "再送した", "一意制約を付ける"], ["遅い", "計測する"]])
        #expect(cards[0].items.map(\.role) == [.problem, .other, .solution])

        guard case .table = try blocks(table)[0] else {
            Issue.record("枠の外の表がカードになった")
            return
        }
    }

    @Test func 実務の枠の中でも防ぎ方のない表は表のまま残す() throws {
        guard case .practice(let inner) = try blocks("> | コード | 見るもの |\n> | --- | --- |\n> | 502 | プロセス |")[0],
              case .table = inner[0] else {
            Issue.record("表にならなかった")
            return
        }
    }

    @Test func 本文のコードとリンクの書式を残す() throws {
        guard case .paragraph(let text) = try blocks("`ETag` は [RFC 9110](https://example.com/rfc) を参照")[0] else {
            Issue.record("段落にならなかった")
            return
        }
        #expect(text.runs.contains { $0.inlinePresentationIntent == .code })
        #expect(text.runs.contains { $0.link == URL(string: "https://example.com/rfc") })
    }

    @Test(arguments: [
        ("- 親\n  - 子", "入れ子の箇条書き"),
        ("#### 深い見出し", "レベル4の見出し"),
        ("![写真](https://example.com/a.png)", "通常の画像"),
        ("文の途中の ![図](scene:a)", "文の途中のアニメーション"),
        ("> ![図](scene:a)", "引用の中のアニメーション"),
        ("---", "区切り線"),
    ])
    func 表示できない記法はエラーにする(body: String, name: String) {
        #expect(throws: ArticleParserError.self, "\(name)") { try blocks(body) }
    }

    @Test func 構成の間違いをエラーにする() {
        #expect(throws: ArticleParserError.missingTitle) { try ArticleParser.parse(id: "a", markdown: "本文") }
        #expect(throws: ArticleParserError.missingSummary) { try ArticleParser.parse(id: "a", markdown: "# 題名\n\n## 節") }
        #expect(throws: ArticleParserError.missingSection) { try ArticleParser.parse(id: "a", markdown: head + "節の外の段落") }
        #expect(throws: ArticleParserError.duplicateSection("節")) {
            try ArticleParser.parse(id: "a", markdown: head + "## 節\n\n1\n\n## 節\n\n2")
        }
        #expect(throws: ArticleParserError.duplicateScene("x")) {
            try ArticleParser.parse(id: "a", markdown: head + "## 節\n\n![1](scene:x)\n\n![2](scene:x)")
        }
    }
}
