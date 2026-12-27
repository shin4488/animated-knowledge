import KnowledgeCore
import SwiftUI

/// 記事の中の表。コードやエラー名が途中で折れないように列の幅を決め、どう分けても折れるときは、1行ずつ縦に並べる
struct TableView: View {
    let header: [AttributedString]
    let rows: [[AttributedString]]

    var body: some View {
        ViewThatFits(in: .horizontal) {
            columns
            stackedRows
        }
        .font(.footnote)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Color.primary.opacity(0.15)) }
    }

    private var columns: some View {
        TableLayout(columnCount: header.count) {
            ForEach(header.indices, id: \.self) { column in
                Text(words(in: column)).fixedSize().hidden()
            }
            ForEach(header.indices, id: \.self) { column in
                Text(header[column]).bold()
            }
            ForEach(rows.indices, id: \.self) { row in
                Divider()
                ForEach(header.indices, id: \.self) { column in cell(row, column) }
            }
        }
    }

    private var stackedRows: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(rows.indices, id: \.self) { row in
                if row > 0 { Divider().padding(.vertical, 2) }
                ForEach(header.indices, id: \.self) { column in
                    VStack(alignment: .leading, spacing: 3) {
                        Text(header[column]).font(.caption.bold()).foregroundStyle(.secondary)
                        cell(row, column).fontWeight(column == 0 ? .semibold : nil)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cell(_ row: Int, _ column: Int) -> some View {
        Text(rows[row][column].highlightingCode()).lineSpacing(3)
    }

    /// 列の幅を測るための文字。途中で折り返すと読みにくい語を、1行に1つずつ並べる
    private func words(in column: Int) -> AttributedString {
        var heading = header[column].oneWordPerLine
        heading.inlinePresentationIntent = .stronglyEmphasized
        // 日本語だけの列も、1行に4文字は入る幅にする
        return rows.reduce(into: heading + AttributedString("\nあいうえ")) { words, row in
            words += AttributedString("\n") + row[column].oneWordPerLine
        }
    }
}

extension AttributedString {
    /// 空白と、どこでも折り返せる日本語の文字を改行に置き換え、英数字の語を1行に1つずつ並べる。中黒でつないだ語は分けない。
    /// 始めの括弧は次の語と、終わりの括弧と句読点は前の語と、必ず同じ行に並ぶので、語の幅に含める
    fileprivate var oneWordPerLine: AttributedString {
        runs.reduce(into: AttributedString()) { result, run in
            let separated = self[run.range].characters.map { character in
                switch character {
                case "（", "「", "『": "\n\(character)"
                case "）", "」", "』", "、", "。": "\(character)\n"
                case "・": "・"
                default: character.isWhitespace || character >= "\u{2E80}" ? "\n" : String(character)
                }
            }.joined()
            let words = separated.split(separator: "\n", omittingEmptySubsequences: false).map { word in
                // Access-Control-Allow-Headers のような長い名前は、ほかの列が狭くなりすぎないよう、ハイフンの後で折り返す
                word.count > 20 ? String(word).replacing("-", with: "-\n") : String(word)
            }
            result += AttributedString(words.joined(separator: "\n"), attributes: run.attributes)
        }
    }
}

/// 列ごとの幅を測るための文字、見出しの行、「区切り線と中身」の行の順に受け取って並べる
private struct TableLayout: Layout {
    let columnCount: Int

    private static let columnSpacing: CGFloat = 12
    private static let rowSpacing: CGFloat = 10

    struct Cache {
        var words: [CGFloat]
        var lines: [CGFloat]
    }

    static var layoutProperties: LayoutProperties {
        var properties = LayoutProperties()
        // 区切り線を横に引く
        properties.stackOrientation = .vertical
        return properties
    }

    func makeCache(subviews: Subviews) -> Cache {
        let cells = rows(of: subviews).map(\.cells)
        func width(_ subview: LayoutSubview) -> CGFloat { subview.sizeThatFits(.unspecified).width.rounded(.up) }
        return Cache(
            words: subviews.prefix(columnCount).map(width),
            lines: (0 ..< columnCount).map { column in cells.map { width($0[$0.startIndex + column]) }.max() ?? 0 }
        )
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) -> CGSize {
        // 語が途中で切れない、いちばん狭い幅。ViewThatFits が、列に分けて表示できるかを決めるために使う
        let width = proposal.width ?? zip(cache.words, cache.lines).map(min).reduce(0, +) + Self.columnSpacing * CGFloat(columnCount - 1)
        let columns = columnWidths(in: width, cache: cache)
        let rows = rows(of: subviews)
        let height = rows.map { rowHeight($0, columns: columns) }.reduce(0, +)
        // 区切り線の上にも間を空ける
        return CGSize(width: width, height: height + Self.rowSpacing * CGFloat(rows.count - 1))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Cache) {
        subviews.prefix(columnCount).forEach { $0.place(at: bounds.origin, proposal: .unspecified) }
        let columns = columnWidths(in: bounds.width, cache: cache)
        var y = bounds.minY
        for row in rows(of: subviews) {
            if let divider = row.divider {
                divider.place(at: CGPoint(x: bounds.minX, y: y), proposal: .init(width: bounds.width, height: nil))
                y += dividerHeight(of: row)
            }
            var x = bounds.minX
            for (cell, width) in zip(row.cells, columns) {
                cell.place(at: CGPoint(x: x, y: y), proposal: .init(width: width, height: nil))
                x += width + Self.columnSpacing
            }
            y += cellHeight(of: row, columns: columns) + Self.rowSpacing
        }
    }

    private struct Row {
        var divider: LayoutSubview?
        var cells: Subviews.SubSequence
    }

    private func rows(of subviews: Subviews) -> [Row] {
        let header = Row(cells: subviews[columnCount ..< columnCount * 2])
        return [header] + stride(from: columnCount * 2, to: subviews.count, by: columnCount + 1).map { start in
            Row(divider: subviews[start], cells: subviews[start + 1 ..< start + 1 + columnCount])
        }
    }

    private func columnWidths(in width: CGFloat, cache: Cache) -> [CGFloat] {
        TableColumns.widths(words: cache.words, lines: cache.lines, available: width - Self.columnSpacing * CGFloat(columnCount - 1))
    }

    /// 区切り線と、その下の間を合わせた高さ
    private func dividerHeight(of row: Row) -> CGFloat {
        row.divider.map { $0.sizeThatFits(.unspecified).height + Self.rowSpacing } ?? 0
    }

    private func cellHeight(of row: Row, columns: [CGFloat]) -> CGFloat {
        zip(row.cells, columns).map { $0.sizeThatFits(.init(width: $1, height: nil)).height }.max() ?? 0
    }

    private func rowHeight(_ row: Row, columns: [CGFloat]) -> CGFloat {
        dividerHeight(of: row) + cellHeight(of: row, columns: columns)
    }
}
