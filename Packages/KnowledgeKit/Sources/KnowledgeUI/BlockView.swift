import KnowledgeCore
import SwiftUI

/// アニメーション以外の記事の部品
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
        case .list(let items, isOrdered: true):
            StepListView(items: items)
        case .list(let items, isOrdered: false):
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("•").foregroundStyle(.secondary)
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
        case .cards(let cards):
            VStack(spacing: 10) {
                ForEach(Array(cards.enumerated()), id: \.offset) { _, card in PracticeCardView(card: card) }
            }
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
        .font(.subheadline)
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.tint.opacity(0.08), in: .rect(cornerRadius: 12))
    }
}

/// 1つの問題とその防ぎ方を、上下に並べたカード
private struct PracticeCardView: View {
    let card: PracticeCard

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(card.items.enumerated()), id: \.offset) { index, item in
                itemView(item, isTitle: index == 0)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(item.role == .solution ? Color.green.opacity(0.13) : .clear)
                    .accessibilityElement(children: .combine)
            }
        }
        .background(StageBackground())
        .clipShape(.rect(cornerRadius: 10))
        .overlay { RoundedRectangle(cornerRadius: 10).strokeBorder(Color.primary.opacity(0.15)) }
    }

    private func itemView(_ item: PracticeCard.Item, isTitle: Bool) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            if let symbol = item.role.symbol {
                Image(systemName: symbol.name)
                    .foregroundStyle(symbol.color)
                    .accessibilityLabel(item.label)
            } else if !isTitle {
                Text(item.label)
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            Text(item.text.highlightingCode())
                .fontWeight(isTitle ? .semibold : .regular)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

extension PracticeCard.Role {
    fileprivate var symbol: (name: String, color: Color)? {
        switch self {
        case .problem: ("exclamationmark.triangle.fill", .orange)
        case .avoid: ("xmark.circle.fill", .red)
        case .solution: ("checkmark.circle.fill", .green)
        case .other: nil
        }
    }
}

/// 順に行う手順。番号を縦の線でつなぐ
private struct StepListView: View {
    let items: [AttributedString]
    @ScaledMetric(relativeTo: .caption) private var numberSize = 24

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                HStack(alignment: .top, spacing: 10) {
                    Text("\(index + 1)")
                        .font(.caption.bold().monospacedDigit())
                        .foregroundStyle(.white)
                        .frame(width: numberSize, height: numberSize)
                        .background(.tint, in: .circle)
                    BodyText(item)
                        .padding(.top, 1)
                        .padding(.bottom, index == items.count - 1 ? 0 : 14)
                }
                .background(alignment: .topLeading) {
                    if index < items.count - 1 {
                        Rectangle().fill(.tint.opacity(0.35)).frame(width: 2).padding(.leading, numberSize / 2 - 1)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}
