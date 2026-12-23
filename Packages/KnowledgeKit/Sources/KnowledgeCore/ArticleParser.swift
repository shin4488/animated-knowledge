import Foundation

public enum ArticleParserError: Error, Equatable {
    case missingTitle
    case missingSummary
    case missingSection
    case duplicateSection(String)
    case duplicateScene(String)
    /// 表示に対応していない記法
    case unsupported(String)
}

/// Markdown の記事を、画面に並べる部品に分ける。表示できない記法は、黙って捨てずにエラーにする
public enum ArticleParser {
    static let sceneScheme = "scene"

    public static func parse(id: String, markdown: String) throws -> Article {
        let source = try AttributedString(
            markdown: markdown,
            options: .init(interpretedSyntax: .full, failurePolicy: .throwError)
        )
        var remaining = try items(from: leaves(in: source))[...]

        guard case .heading(level: 1, let title)? = remaining.popFirst() else { throw ArticleParserError.missingTitle }
        guard case .block(.paragraph(let summary))? = remaining.popFirst() else { throw ArticleParserError.missingSummary }

        var sections: [ArticleSection] = []
        var sectionTitle: String?
        var blocks: [ArticleBlock] = []
        func closeSection() {
            if let sectionTitle { sections.append(ArticleSection(title: sectionTitle, blocks: blocks)) }
            blocks = []
        }
        for item in remaining {
            switch item {
            case .heading(level: 2, let text):
                closeSection()
                sectionTitle = plain(text)
            case .heading(level: 3, let text):
                blocks.append(.heading(text))
            case .heading(let level, let text):
                throw ArticleParserError.unsupported("レベル\(level)の見出し: \(plain(text))")
            case .block(let block):
                guard sectionTitle != nil else { throw ArticleParserError.missingSection }
                blocks.append(block)
            }
        }
        closeSection()

        let article = Article(id: id, title: plain(title), summary: plain(summary), sections: sections)
        guard !sections.isEmpty else { throw ArticleParserError.missingSection }
        if let title = firstDuplicate(in: sections.map(\.id)) { throw ArticleParserError.duplicateSection(title) }
        if let scene = firstDuplicate(in: article.sceneIDs) { throw ArticleParserError.duplicateScene(scene) }
        return article
    }

    // MARK: - Foundation の解析結果の読み取り

    /// 段落・表のセルなど、これ以上分けられない部分。`path` は外側の要素から順に並ぶ
    private struct Leaf {
        var path: [PresentationIntent.IntentType]
        var text: AttributedString
    }

    private enum Item {
        case heading(level: Int, AttributedString)
        case block(ArticleBlock)
    }

    private static func leaves(in source: AttributedString) -> [Leaf] {
        source.runs[\.presentationIntent].map { intent, range in
            var text = AttributedString(source[range])
            text.presentationIntent = nil
            return Leaf(path: (intent?.components ?? []).reversed(), text: text)
        }
    }

    private static func items(from leaves: [Leaf]) throws -> [Item] {
        var items: [Item] = []
        var rest = leaves[...]
        while let first = rest.first {
            guard let outermost = first.path.first else {
                throw ArticleParserError.unsupported(plain(first.text))
            }
            // いちばん外側の要素が同じ部分をまとめて、1つの部品にする
            let group = Array(rest.prefix { $0.path.first?.identity == outermost.identity })
            rest = rest.dropFirst(group.count)
            items.append(try item(kind: outermost.kind, group: group))
        }
        return items
    }

    private static func item(kind: PresentationIntent.Kind, group: [Leaf]) throws -> Item {
        let text = group[0].text
        switch kind {
        case .header(let level):
            return .heading(level: level, text)
        case .paragraph:
            return .block(try paragraph(text))
        case .codeBlock:
            return .block(.code(plain(text).trimmingCharacters(in: .newlines)))
        case .orderedList:
            return .block(.list(items: try listItems(group), isOrdered: true))
        case .unorderedList:
            return .block(.list(items: try listItems(group), isOrdered: false))
        case .table:
            return .block(table(group))
        case .blockQuote:
            let inner = group.map { Leaf(path: Array($0.path.dropFirst()), text: $0.text) }
            let blocks = try items(from: inner).map { item in
                switch item {
                case .block(.scene(let id, _)): throw ArticleParserError.unsupported("引用の中のアニメーション: \(id)")
                case .block(.table(let header, let rows)): return cards(header: header, rows: rows) ?? .table(header: header, rows: rows)
                case .block(let block): return block
                case .heading(_, let text): throw ArticleParserError.unsupported("引用の中の見出し: \(plain(text))")
                }
            }
            return .block(.practice(blocks))
        default:
            throw ArticleParserError.unsupported("\(kind): \(plain(text))")
        }
    }

    private static func paragraph(_ text: AttributedString) throws -> ArticleBlock {
        let images = text.runs.compactMap(\.imageURL)
        guard let url = images.first else { return .paragraph(text) }
        guard images.count == 1, text.runs.count == 1, url.scheme == sceneScheme else {
            throw ArticleParserError.unsupported("画像: \(url)")
        }
        let id = String(url.absoluteString.dropFirst(sceneScheme.count + 1))
        return .scene(id: id, description: plain(text))
    }

    private static func listItems(_ group: [Leaf]) throws -> [AttributedString] {
        try group.map { leaf in
            // リスト、項目、段落の3段より深いものは、入れ子のリスト
            guard leaf.path.count == 3, case .paragraph = leaf.path[2].kind else {
                throw ArticleParserError.unsupported("箇条書きの入れ子: \(plain(leaf.text))")
            }
            return leaf.text
        }
    }

    private static func table(_ group: [Leaf]) -> ArticleBlock {
        var columnCount = 0
        var header: [Int: AttributedString] = [:]
        var rows: [Int: [Int: AttributedString]] = [:]
        for leaf in group {
            var row: Int?
            var column = 0
            for component in leaf.path {
                switch component.kind {
                case .table(let columns): columnCount = columns.count
                case .tableRow(let index): row = index
                case .tableCell(let index): column = index
                default: break
                }
            }
            if let row { rows[row, default: [:]][column] = leaf.text } else { header[column] = leaf.text }
        }
        // 空のセルは解析結果に出てこないため、列の数に合わせて補う
        func filled(_ cells: [Int: AttributedString]) -> [AttributedString] {
            (0 ..< columnCount).map { cells[$0] ?? AttributedString() }
        }
        return .table(header: filled(header), rows: rows.keys.sorted().map { filled(rows[$0]!) })
    }

    /// 防ぎ方などの列がある表を、1行ごとのカードにする。空のセルは項目を作らない
    private static func cards(header: [AttributedString], rows: [[AttributedString]]) -> ArticleBlock? {
        let labels = header.map(plain)
        guard labels.contains(where: { PracticeCard.Role(label: $0) == .solution }) else { return nil }
        return .cards(rows.map { row in
            PracticeCard(items: zip(labels, row).filter { !$1.characters.isEmpty }.map { PracticeCard.Item(label: $0, text: $1) })
        })
    }

    private static func plain(_ text: AttributedString) -> String { String(text.characters) }

    private static func firstDuplicate(in values: [String]) -> String? {
        var seen: Set<String> = []
        return values.first { !seen.insert($0).inserted }
    }
}
