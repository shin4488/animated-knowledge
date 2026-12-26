import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 入力が文字列に組み込まれ、渡した先で値と命令のどちらとして扱われるかを、色で示す図
struct InjectionDiagram {
    struct Piece {
        enum Role { case fixed, value, command }
        var text: String
        var role = Role.fixed
    }

    struct Page {
        var caption: String
        var input: String
        /// 組み立てた文字列。1行を、もとからある部分と入力の部分に分ける
        var lines: [[Piece]]
        var verdict: String
        var results: [(text: String, tone: DiagramTone)]
    }

    var outputTitle: String
    var resultTitle: String
    var pages: [Page]

    static let titleHeight: CGFloat = 24
    static let boxHeight: CGFloat = 26
    static let lineHeight: CGFloat = 21
    static let spacing: CGFloat = 8

    private var lineCount: Int { pages.map(\.lines.count).max() ?? 0 }
    var outputHeight: CGFloat { CGFloat(lineCount) * Self.lineHeight + 14 }

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: (Self.titleHeight + Self.boxHeight) * 2 + Self.titleHeight * 2 + outputHeight + Self.spacing * 2,
            steps: pages.map { page in
                SceneStep(page.caption, motion: 6, text: "入力：\(page.input)、\(page.verdict)、" + page.results.map(\.text).joined(separator: "、"))
            }
        ) { moment in
            InjectionDiagramView(diagram: self, page: pages[moment.step], progress: moment.progress)
        }
    }
}

private struct InjectionDiagramView: View {
    let diagram: InjectionDiagram
    let page: InjectionDiagram.Page
    let progress: Double

    /// 入力が文字列に組み込まれる進み具合
    private var insertion: Double { progress.part(0.3, 0.6) }
    private var isCommand: Bool { page.lines.joined().contains { $0.role == .command } }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            title("入力")
            Text(page.input.prefix(Int((Double(page.input.count) * progress.part(0, 0.25)).rounded(.up))))
                .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                .lineLimit(1)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: InjectionDiagram.boxHeight, maxHeight: InjectionDiagram.boxHeight, alignment: .leading)
                .background(DiagramTone.note.color.opacity(0.2), in: .rect(cornerRadius: 5))
                .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(DiagramTone.note.color, lineWidth: 1) }
            title(diagram.outputTitle)
                .padding(.top, InjectionDiagram.spacing)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(page.lines.indices, id: \.self) { index in
                    HStack(spacing: 0) {
                        ForEach(page.lines[index].indices, id: \.self) { pieceView(page.lines[index][$0]) }
                    }
                    .frame(height: InjectionDiagram.lineHeight)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity, minHeight: diagram.outputHeight, maxHeight: diagram.outputHeight, alignment: .topLeading)
            .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 8))
            Label(page.verdict, systemImage: isCommand ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(isCommand ? DiagramTone.failure.color : DiagramTone.response.color)
                .frame(height: InjectionDiagram.titleHeight)
                .opacity(progress.part(0.6, 0.7))
            title(diagram.resultTitle)
                .padding(.top, InjectionDiagram.spacing)
            HStack(spacing: 6) {
                ForEach(page.results.indices, id: \.self) { index in
                    let shown = progress.part(0.7, 1).part(Double(index) / Double(page.results.count), Double(index + 1) / Double(page.results.count))
                    let tone = page.results[index].tone.color
                    Text(page.results[index].text)
                        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 4)
                        .frame(maxWidth: .infinity, minHeight: InjectionDiagram.boxHeight, maxHeight: InjectionDiagram.boxHeight)
                        .background(tone.opacity(0.24), in: .rect(cornerRadius: 5))
                        .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(tone, lineWidth: 1.5) }
                        .opacity(shown)
                }
            }
        }
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(.secondary)
            .frame(height: InjectionDiagram.titleHeight)
    }

    private func pieceView(_ piece: InjectionDiagram.Piece) -> some View {
        let color: Color = switch piece.role {
        case .fixed: .clear
        case .value: DiagramTone.response.color
        case .command: DiagramTone.failure.color
        }
        return Text(piece.text)
            .font(.system(size: 11.5, weight: piece.role == .fixed ? .regular : .semibold, design: .monospaced))
            .lineLimit(1)
            .fixedSize()
            .background(color.opacity(0.3), in: .rect(cornerRadius: 3))
            .opacity(piece.role == .fixed ? 1 : insertion)
    }
}
