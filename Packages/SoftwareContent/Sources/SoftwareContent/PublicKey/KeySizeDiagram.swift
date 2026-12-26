import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 署名の方式ごとに、公開鍵と署名の大きさを棒の長さで比べる図
struct KeySizeDiagram {
    struct Row {
        var name: String
        var publicKeyBytes: Int
        var signatureBytes: Int
        /// この方式を描き始める段階
        var step: Int
    }

    var rows: [Row]
    var captions: [String]

    static let legendHeight: CGFloat = 24
    static let rowHeight: CGFloat = 38

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: Self.legendHeight + CGFloat(rows.count) * Self.rowHeight,
            steps: captions.map { SceneStep($0, motion: 1.8) },
            captionPositions: captions.indices.map { step in
                Self.legendHeight + CGFloat(rows.count { $0.step <= step }) * Self.rowHeight
            }
        ) { moment in
            KeySizeDiagramView(diagram: self, moment: moment)
        }
    }
}

private struct KeySizeDiagramView: View {
    let diagram: KeySizeDiagram
    let moment: SceneMoment
    private let nameWidth: CGFloat = 78
    private let valueWidth: CGFloat = 44

    var body: some View {
        let largest = diagram.rows.map { max($0.publicKeyBytes, $0.signatureBytes) }.max() ?? 1
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 14) {
                legend("公開鍵", tone: .request)
                legend("署名", tone: .response)
                Spacer()
                Text("単位：バイト").foregroundStyle(.secondary)
            }
            .font(.system(size: 11.5, weight: .medium))
            .frame(height: KeySizeDiagram.legendHeight, alignment: .top)
            ForEach(diagram.rows.indices, id: \.self) { index in
                let row = diagram.rows[index]
                HStack(spacing: 0) {
                    Text(row.name)
                        .font(.system(size: 12, weight: .semibold))
                        .frame(width: nameWidth, alignment: .leading)
                    VStack(alignment: .leading, spacing: 3) {
                        bar(row.publicKeyBytes, of: largest, tone: .request, progress: moment.progress(of: row.step))
                        bar(row.signatureBytes, of: largest, tone: .response, progress: moment.progress(of: row.step))
                    }
                }
                .frame(height: KeySizeDiagram.rowHeight)
                .opacity(row.step <= moment.step ? 1 : 0.25)
            }
        }
    }

    private func legend(_ text: String, tone: DiagramTone) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 2).fill(tone.color.opacity(0.6)).frame(width: 12, height: 10)
            Text(text)
        }
    }

    private func bar(_ bytes: Int, of largest: Int, tone: DiagramTone, progress: Double) -> some View {
        GeometryReader { geometry in
            let length = (geometry.size.width - valueWidth) * Double(bytes) / Double(largest) * progress.part(0, 0.8)
            HStack(spacing: 5) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(tone.color.opacity(0.6))
                    .frame(width: max(length, 1), height: 11)
                Text(bytes, format: .number)
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .fixedSize()
                    .opacity(progress.part(0.7, 1))
            }
        }
        .frame(height: 13)
    }
}
