import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 文章を数字の並びに変換し、質問と意味の近い文書ほど、中心の近くに置く図
struct SimilarityMapDiagram {
    struct Sentence {
        var role: String
        var text: String
        var translation: String
        /// 変換した数字の並び
        var vector: String
        var tone: DiagramTone
        var height: CGFloat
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
    /// 文章を数字に変換するモデル
    var converter: String
    /// 変換した数字の個数
    var dimension: String
    var mapTitle: String
    /// 選んだ後に書く、分かること。`\n` で2行にできる
    var result: String
    var captions: [String]

    static let titleHeight: CGFloat = 24
    static let mapHeight: CGFloat = 188
    static let resultHeight: CGFloat = 40

    private var sentencesHeight: CGFloat { sentences.reduce(0) { $0 + $1.height } }

    func scene(id: String) -> KnowledgeScene {
        let steps = captions.indices.map { index in
            SceneStep(captions[index], beats: beats(of: index))
        }
        return KnowledgeScene(
            id: id,
            height: sentencesHeight + Self.titleHeight + Self.mapHeight + Self.resultHeight,
            steps: steps,
            captionPositions: captions.indices.map { index in
                index < sentences.count ? sentences[...index].reduce(0) { $0 + $1.height } : .infinity
            }
        ) { moment in
            SimilarityMapView(diagram: self, steps: steps, moment: moment)
        }
    }

    private func beats(of step: Int) -> [SceneBeat] {
        func names(_ points: ArraySlice<Point>) -> String {
            points.map { "\($0.name) \($0.similarity.formatted(.number.precision(.fractionLength(2))))" }.joined(separator: "、")
        }
        switch step - sentences.count {
        case ..<0:
            return [
                SceneBeat(motion: 0.5, text: sentences[step].translation, spokenText: "\(sentences[step].role)：\(sentences[step].translation)"),
                SceneBeat(motion: 1.5, text: converter + dimension, spokenText: "\(converter)で、\(dimension)の数字に変換"),
            ]
        case 0:
            return [
                SceneBeat(motion: 0.5, text: mapTitle),
                SceneBeat(motion: 1.1, text: names(points[..<1])),
                SceneBeat(motion: 1.5, text: names(points[1...])),
            ]
        default:
            return [
                SceneBeat(motion: 1.5, text: (1 ... selectedCount).map { "\($0)位" }.joined()),
                SceneBeat(motion: 0.5, text: result, spokenText: result.replacing("\n", with: "、")),
            ]
        }
    }
}

private struct SimilarityMapView: View {
    let diagram: SimilarityMapDiagram
    let steps: [SceneStep]
    let moment: SceneMoment

    /// 段階の中の、1つの動きの進み具合
    private func progress(step: Int, beat: Int) -> Double {
        moment.progress(of: step).part(steps[step].beatRanges[beat])
    }

    var body: some View {
        let placing = diagram.sentences.count
        VStack(alignment: .leading, spacing: 0) {
            ForEach(diagram.sentences.indices, id: \.self) { index in
                sentenceView(diagram.sentences[index], step: index)
                    .frame(height: diagram.sentences[index].height, alignment: .top)
            }
            Text(diagram.mapTitle)
                .font(.system(size: 11.5, weight: .semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .frame(height: SimilarityMapDiagram.titleHeight)
                .opacity(progress(step: placing, beat: 0))
            GeometryReader { geometry in
                map(center: CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2))
            }
            .frame(height: SimilarityMapDiagram.mapHeight)
            .opacity(progress(step: placing, beat: 0))
            Text(diagram.result)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(DiagramTone.response.color)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .noteBackground(DiagramTone.response.color)
                .frame(height: SimilarityMapDiagram.resultHeight)
                .opacity(progress(step: placing + 1, beat: 1))
        }
    }

    private func sentenceView(_ sentence: SimilarityMapDiagram.Sentence, step: Int) -> some View {
        let conversion = progress(step: step, beat: 1)
        let numbers = "\(sentence.vector)（\(diagram.dimension)）"
        return HStack(alignment: .top, spacing: 0) {
            Text(sentence.role)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(sentence.tone.color)
                .frame(width: 34, height: 24, alignment: .leading)
            VStack(alignment: .leading, spacing: 4) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(sentence.translation).font(.system(size: 11.5, weight: .medium))
                    Text(sentence.text).font(.system(size: 10.5)).foregroundStyle(.secondary)
                }
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.primary.opacity(0.07), in: .rect(cornerRadius: 5))
                HStack(spacing: 4) {
                    Text("↓ \(diagram.converter)").font(.system(size: 11, weight: .medium)).opacity(conversion.part(0, 0.2))
                    Text(numbers.prefix(Int((Double(numbers.count) * conversion.part(0.2, 1)).rounded(.up))))
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundStyle(sentence.tone.color)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            }
        }
        .opacity(progress(step: step, beat: 0))
    }

    private func map(center: CGPoint) -> some View {
        let placing = diagram.sentences.count
        let selecting = progress(step: placing + 1, beat: 0)
        return ZStack(alignment: .topLeading) {
            ForEach([0.3, 0.2], id: \.self) { similarity in
                Circle()
                    .stroke(Color.primary.opacity(0.25), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                    .frame(width: radius(similarity) * 2, height: radius(similarity) * 2)
                    .position(center)
                Text("近さ \(similarity.formatted())")
                    .font(.system(size: 10.5).monospacedDigit())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 3)
                    .background(StageBackground())
                    .position(x: center.x, y: center.y + radius(similarity))
            }
            ForEach(diagram.points.indices, id: \.self) { index in
                let count = Double(diagram.points.count - 1)
                let progress = index == 0
                    ? progress(step: placing, beat: 1)
                    : progress(step: placing, beat: 2).part(Double(index - 1) / count, Double(index) / count)
                let isSelected = index < diagram.selectedCount && selecting > Double(index) / Double(diagram.selectedCount)
                pointView(diagram.points[index], rank: isSelected ? index + 1 : nil, center: center, progress: progress)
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

    /// `rank` は、選ばれた文書の順位
    private func pointView(_ point: SimilarityMapDiagram.Point, rank: Int?, center: CGPoint, progress: Double) -> some View {
        let color = rank == nil ? DiagramTone.waiting.color : DiagramTone.response.color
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
            Circle().fill(color)
                .overlay {
                    if let rank { Text("\(rank)").font(.system(size: 10.5, weight: .bold)).foregroundStyle(.white) }
                }
                .frame(width: rank == nil ? 9 : 16, height: rank == nil ? 9 : 16)
                .position(position)
            Text("\(point.name) \(point.similarity.formatted(.number.precision(.fractionLength(2))))")
                .font(.system(size: 11, weight: .medium))
                .fixedSize()
                .padding(.horizontal, 3)
                .background(StageBackground())
                .frame(width: 130, alignment: isRight ? .leading : .trailing)
                .position(x: position.x + (isRight ? 76 : -76), y: position.y)
                .opacity(progress.part(0.7, 1))
        }
        .opacity(progress > 0 ? 1 : 0)
    }

    /// 近さが低いほど、中心から離す
    private func radius(_ similarity: Double) -> CGFloat {
        (0.46 - similarity) * 320
    }
}

extension SimilarityMapDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(sentences: field("sentences"), points: field("points"), selectedCount: field("selectedCount"), converter: field("converter"), dimension: field("dimension"), mapTitle: field("mapTitle"), result: field("result"), captions: field("captions"))
    }
}

extension SimilarityMapDiagram.Sentence: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(role: field("role"), text: field("text"), translation: field("translation"), vector: field("vector"), tone: field("tone"), height: field("height"))
    }
}

extension SimilarityMapDiagram.Point: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(name: field("name"), similarity: field("similarity"), angle: field("angle"))
    }
}
