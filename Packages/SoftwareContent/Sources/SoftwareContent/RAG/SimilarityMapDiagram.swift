import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 文章を数字の並びに変換し、質問と意味の近い文書ほど、中心の近くに置く図
struct SimilarityMapDiagram {
    struct Sentence {
        var role: String
        var text: String
        /// 変換した数字の並び
        var vector: String
        var tone: DiagramTone
    }

    struct Point {
        var name: String
        var similarity: Double
        /// 中心から見た向き（度）。近さとは関係なく、文字が重ならないように決める
        var angle: Double
    }

    /// 1段階に1つずつ変換する。その後の2段階で、文書を置き、近いものを選ぶ
    var sentences: [Sentence]
    /// 近い順に並べる
    var points: [Point]
    /// モデルに渡す件数
    var selectedCount: Int
    var captions: [String]

    static let sentenceHeight: CGFloat = 62
    static let mapHeight: CGFloat = 190

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: CGFloat(sentences.count) * Self.sentenceHeight + Self.mapHeight,
            steps: captions.map { SceneStep($0, motion: 2) },
            captionPositions: captions.indices.map { $0 < sentences.count ? CGFloat($0 + 1) * Self.sentenceHeight : .infinity }
        ) { moment in
            SimilarityMapView(diagram: self, moment: moment)
        }
    }
}

private struct SimilarityMapView: View {
    let diagram: SimilarityMapDiagram
    let moment: SceneMoment

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(diagram.sentences.indices, id: \.self) { index in
                sentenceView(diagram.sentences[index], progress: moment.progress(of: index))
                    .frame(height: SimilarityMapDiagram.sentenceHeight, alignment: .top)
            }
            GeometryReader { geometry in
                map(center: CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2))
            }
            .frame(height: SimilarityMapDiagram.mapHeight)
            .opacity(moment.step >= diagram.sentences.count ? 1 : 0.35)
        }
    }

    private func sentenceView(_ sentence: SimilarityMapDiagram.Sentence, progress: Double) -> some View {
        HStack(alignment: .top, spacing: 0) {
            Text(sentence.role)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(sentence.tone.color)
                .frame(width: 34, height: 24, alignment: .leading)
            VStack(alignment: .leading, spacing: 4) {
                Text(sentence.text)
                    .font(.system(size: 11))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.primary.opacity(0.07), in: .rect(cornerRadius: 5))
                Text(sentence.vector.prefix(Int((Double(sentence.vector.count) * progress.part(0.2, 1)).rounded(.up))))
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .foregroundStyle(sentence.tone.color)
                    .lineLimit(1)
            }
        }
        .opacity(progress > 0 ? 1 : 0.35)
    }

    private func map(center: CGPoint) -> some View {
        let placing = moment.progress(of: diagram.sentences.count)
        let selecting = moment.progress(of: diagram.sentences.count + 1)
        return ZStack(alignment: .topLeading) {
            ForEach([0.3, 0.2], id: \.self) { similarity in
                Circle()
                    .stroke(Color.primary.opacity(0.25), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .frame(width: radius(similarity) * 2, height: radius(similarity) * 2)
                    .position(center)
                Text(similarity.formatted())
                    .font(.system(size: 10.5).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 3)
                    .background(StageBackground())
                    .position(x: center.x, y: center.y + radius(similarity))
            }
            ForEach(diagram.points.indices, id: \.self) { index in
                let count = Double(diagram.points.count)
                let progress = placing.part(Double(index) / count, Double(index + 1) / count)
                let isSelected = index < diagram.selectedCount && selecting > Double(index) / Double(diagram.selectedCount)
                pointView(diagram.points[index], center: center, progress: progress, color: isSelected ? DiagramTone.response.color : DiagramTone.waiting.color)
            }
            Text("質問")
                .font(.system(size: 11, weight: .semibold))
                .padding(.horizontal, 5)
                .padding(.vertical, 2)
                .background(DiagramTone.request.color.opacity(0.28), in: .rect(cornerRadius: 5))
                .background(StageBackground(), in: .rect(cornerRadius: 5))
                .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(DiagramTone.request.color, lineWidth: 1.5) }
                .position(center)
        }
    }

    private func pointView(_ point: SimilarityMapDiagram.Point, center: CGPoint, progress: Double, color: Color) -> some View {
        let distance = radius(point.similarity) * progress.part(0, 0.7)
        let angle = point.angle * .pi / 180
        let position = CGPoint(x: center.x + cos(angle) * distance, y: center.y + sin(angle) * distance)
        let isRight = cos(angle) > 0
        return ZStack(alignment: .topLeading) {
            Path { path in
                path.move(to: center)
                path.addLine(to: position)
            }
            .stroke(color, lineWidth: 1.5)
            Circle().fill(color).frame(width: 9, height: 9).position(position)
            Text("\(point.name) \(point.similarity.formatted(.number.precision(.fractionLength(2))))")
                .font(.system(size: 11, weight: .medium))
                .fixedSize()
                .padding(.horizontal, 3)
                .background(StageBackground())
                .frame(width: 130, alignment: isRight ? .leading : .trailing)
                .position(x: position.x + (isRight ? 73 : -73), y: position.y)
                .opacity(progress.part(0.7, 1))
        }
        .opacity(progress > 0 ? 1 : 0)
    }

    /// 近さが低いほど、中心から離す
    private func radius(_ similarity: Double) -> CGFloat {
        (0.46 - similarity) * 320
    }
}
