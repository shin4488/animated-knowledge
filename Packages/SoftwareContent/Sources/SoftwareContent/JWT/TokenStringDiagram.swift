import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// JWT の文字列を部分ごとに色分けし、その下に、Base64url から戻した中身を示す図
struct TokenStringDiagram {
    struct Step {
        var caption: String
        /// 戻す部分。省くと、3つとも同じ濃さで表示する
        var part: Int?
        var title = ""
        var lines: [String] = []
    }

    /// 「.」で分けた各部分の文字列と色
    var parts: [(text: String, color: Color)]
    var steps: [Step]

    static let charactersPerLine = 44
    static let lineHeight: CGFloat = 18
    static let titleHeight: CGFloat = 26

    private var decodedLineCount: Int { steps.map(\.lines.count).max() ?? 0 }
    var decodedHeight: CGFloat { CGFloat(decodedLineCount) * Self.lineHeight + 16 }

    /// 1行ごとの、文字列と部分の番号の組。「.」の部分の番号は nil
    var rows: [[(text: String, part: Int?)]] {
        var characters: [(Character, Int?)] = []
        for index in parts.indices {
            if index > 0 { characters.append((".", nil)) }
            characters += parts[index].text.map { ($0, index) }
        }
        return stride(from: 0, to: characters.count, by: Self.charactersPerLine).map { start in
            var runs: [(text: String, part: Int?)] = []
            for (character, part) in characters[start ..< min(start + Self.charactersPerLine, characters.count)] {
                if let last = runs.last, last.part == part { runs[runs.count - 1].text.append(character) } else { runs.append((String(character), part)) }
            }
            return runs
        }
    }

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: CGFloat(rows.count) * Self.lineHeight + 16 + Self.titleHeight + 8 + decodedHeight,
            steps: steps.map { SceneStep($0.caption, motion: 2) },
            captionPositions: steps.map { $0.part == nil ? CGFloat(rows.count) * Self.lineHeight + 16 : .infinity }
        ) { moment in
            TokenStringDiagramView(diagram: self, moment: moment)
        }
    }
}

private struct TokenStringDiagramView: View {
    let diagram: TokenStringDiagram
    let moment: SceneMoment

    private var step: TokenStringDiagram.Step { diagram.steps[moment.step] }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(diagram.rows.enumerated()), id: \.offset) { _, runs in
                    HStack(spacing: 0) {
                        ForEach(Array(runs.enumerated()), id: \.offset) { _, run in
                            Text(run.text)
                                .frame(height: TokenStringDiagram.lineHeight)
                                .background(run.part.map { diagram.parts[$0].color.opacity(0.3 * emphasis(of: $0)) } ?? .clear)
                        }
                    }
                }
            }
            .font(.system(size: 11, design: .monospaced))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 8))
            if let part = step.part {
                let color = diagram.parts[part].color
                Text(step.title)
                    .font(.system(size: 12, weight: .semibold))
                    .frame(height: TokenStringDiagram.titleHeight)
                    .padding(.top, 8)
                    .opacity(moment.progress.part(0.2, 0.4))
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(step.lines.enumerated()), id: \.offset) { offset, line in
                        // 行ごとに、左から順に現れる
                        let shown = (moment.progress.part(0.3, 1) * Double(step.lines.count)).part(Double(offset), Double(offset + 1))
                        Text(line.prefix(Int((Double(line.count) * shown).rounded(.up))))
                            .font(.system(size: 11.5, design: .monospaced))
                            .frame(height: TokenStringDiagram.lineHeight)
                    }
                }
                .padding(8)
                .frame(maxWidth: .infinity, minHeight: diagram.decodedHeight, maxHeight: diagram.decodedHeight, alignment: .topLeading)
                .background(color.opacity(0.14), in: .rect(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(color) }
                .opacity(moment.progress.part(0.2, 0.4))
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    /// 部分に付ける色の濃さ。戻している部分を濃く、ほかを薄くする
    private func emphasis(of part: Int) -> Double {
        guard let current = step.part else {
            return moment.progress.part(Double(part) / 3, Double(part + 1) / 3)
        }
        return part == current ? 1.4 : 0.35
    }
}
