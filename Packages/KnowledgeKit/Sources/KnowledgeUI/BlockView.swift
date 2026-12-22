import KnowledgeCore
import SwiftUI

/// アニメーション以外の、記事の部品
struct BlockView: View {
    let block: ArticleBlock

    var body: some View {
        switch block {
        case .paragraph(let text):
            BodyText(text)
        case .heading(let text):
            Text(text)
                .font(.headline)
                .padding(.top, 4)
                .accessibilityAddTraits(.isHeader)
        case .list(let items, let isOrdered):
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(isOrdered ? "\(index + 1)." : "•")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                        BodyText(item)
                    }
                }
            }
        case .code(let text):
            CodeView(text: text)
        case .table(let header, let rows):
            TableView(header: header, rows: rows)
        case .practice(let blocks):
            PracticeView(blocks: blocks)
        case .scene:
            EmptyView()
        }
    }
}

private struct BodyText: View {
    let text: AttributedString

    init(_ text: AttributedString) { self.text = text.highlightingCode() }

    var body: some View {
        Text(text)
            .lineSpacing(6)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension AttributedString {
    /// 本文の中のコードに背景色を付ける
    fileprivate func highlightingCode() -> AttributedString {
        var result = self
        for run in runs where run.inlinePresentationIntent?.contains(.code) == true {
            result[run.range].backgroundColor = Color.primary.opacity(0.08)
        }
        return result
    }
}

private struct CodeView: View {
    let text: String
    @Environment(\.codeCopyAction) private var codeCopyAction
    @State private var isCopied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                Text(text)
                    .font(.footnote.monospaced())
                    .lineSpacing(4)
                    .fixedSize()
                    .padding([.horizontal, .top], 12)
            }
            Button(isCopied ? "コピーしました" : "コピー", systemImage: isCopied ? "checkmark" : "doc.on.doc") {
                copy()
            }
            .font(.caption)
            .padding(.horizontal, 12)
            .frame(minHeight: 44)
            .contentShape(.rect)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .background(Color.primary.opacity(0.07), in: .rect(cornerRadius: 10))
        .task(id: isCopied) {
            guard isCopied else { return }
            try? await Task.sleep(for: .seconds(2))
            isCopied = false
        }
    }

    private func copy() {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #endif
        isCopied = true
        codeCopyAction.handler()
    }
}

private struct TableView: View {
    let header: [AttributedString]
    let rows: [[AttributedString]]

    var body: some View {
        Grid(alignment: .topLeading, horizontalSpacing: 12, verticalSpacing: 10) {
            GridRow {
                ForEach(Array(header.enumerated()), id: \.offset) { _, cell in
                    Text(cell).bold()
                }
            }
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                Divider()
                GridRow {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, cell in
                        Text(cell.highlightingCode())
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .font(.footnote)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Color.primary.opacity(0.15)) }
    }
}

private struct PracticeView: View {
    let blocks: [ArticleBlock]

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("実務で使う", systemImage: "wrench.and.screwdriver")
                .font(.subheadline.bold())
                .foregroundStyle(.tint)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                BlockView(block: block)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.tint.opacity(0.08), in: .rect(cornerRadius: 12))
    }
}
