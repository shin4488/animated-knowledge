import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 値の大きさを横の棒で並べ、上限の位置に線を引く図
struct TokenSizeChart {
    struct Bar {
        var name: String
        var bytes: Int
    }

    struct Step {
        var caption: String
        /// この段階で描く棒
        var bars: [Bar]
        /// 棒を描いた後に、図の下に書く意味
        var note: String
        var tone = DiagramTone.note

        fileprivate func sceneStep(opening: [String] = []) -> SceneStep {
            SceneStep(caption, opening: opening, beats: bars.map { SceneBeat(motion: 1.2, text: "\($0.name) \($0.bytes)バイト") } + [SceneBeat(motion: 0.5, text: note)])
        }
    }

    var limit: Bar
    /// 横軸の右端
    var end: Int
    var steps: [Step]

    static let nameHeight: CGFloat = 20
    static let barHeight: CGFloat = 16
    static let spacing: CGFloat = 10
    static let limitHeight: CGFloat = 24
    static let noteHeight: CGFloat = 40

    var limitLabel: String { "\(limit.name) \(limit.bytes.formatted())バイト" }

    /// 注記の上端。その段階までに描いた棒のすぐ下にする
    func noteY(at step: Int) -> CGFloat {
        Self.limitHeight + CGFloat(steps[...step].flatMap(\.bars).count) * (Self.nameHeight + Self.barHeight + Self.spacing)
    }

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: noteY(at: steps.count - 1) + Self.noteHeight,
            steps: steps.indices.map { steps[$0].sceneStep(opening: $0 == 0 ? [limitLabel] : []) },
            captionPositions: steps.indices.map { noteY(at: $0) + Self.noteHeight }
        ) { moment in
            TokenSizeChartView(chart: self, moment: moment)
        }
    }
}

private struct TokenSizeChartView: View {
    let chart: TokenSizeChart
    let moment: SceneMoment

    private var step: TokenSizeChart.Step { chart.steps[moment.step] }

    var body: some View {
        GeometryReader { geometry in
            let limitX = geometry.size.width * CGFloat(chart.limit.bytes) / CGFloat(chart.end)
            ZStack(alignment: .topLeading) {
                Path { path in
                    path.move(to: CGPoint(x: limitX, y: TokenSizeChart.limitHeight - 4))
                    path.addLine(to: CGPoint(x: limitX, y: chart.noteY(at: moment.step) - 6))
                }
                .stroke(DiagramTone.note.color, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                Text(chart.limitLabel)
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(DiagramTone.note.color)
                    .frame(width: limitX + 40, height: TokenSizeChart.limitHeight - 4, alignment: .trailing)
                VStack(alignment: .leading, spacing: TokenSizeChart.spacing) {
                    ForEach(chart.steps.indices, id: \.self) { step in
                        ForEach(chart.steps[step].bars.indices, id: \.self) { barView(step: step, index: $0, width: geometry.size.width) }
                    }
                }
                .padding(.top, TokenSizeChart.limitHeight)
                Text(step.note)
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(step.note.lineCount)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.8)
                    .frame(width: geometry.size.width, height: TokenSizeChart.noteHeight)
                    .noteBackground(step.tone.color)
                    .opacity(moment.progress.part(step.sceneStep().beatRanges.last!))
                    .offset(y: chart.noteY(at: moment.step))
            }
        }
    }

    private func barView(step: Int, index: Int, width: CGFloat) -> some View {
        let bar = chart.steps[step].bars[index]
        let progress = moment.progress(of: step).part(chart.steps[step].sceneStep().beatRanges[index])
        let tone: DiagramTone = bar.bytes > chart.limit.bytes ? .failure : .request
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text(bar.name).font(.system(size: 12, weight: .medium))
                Text("\(bar.bytes.formatted())バイト")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(tone.color)
            }
            .frame(height: TokenSizeChart.nameHeight)
            RoundedRectangle(cornerRadius: 3)
                .fill(tone.color.opacity(0.75))
                .frame(width: width * CGFloat(bar.bytes) / CGFloat(chart.end) * progress, height: TokenSizeChart.barHeight)
        }
        .opacity(progress.part(0, 0.2))
    }
}

extension TokenSizeChart: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(limit: field("limit"), end: field("end"), steps: field.list("steps"))
    }
}

extension TokenSizeChart.Bar: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(name: field("name"), bytes: field("bytes"))
    }
}

extension TokenSizeChart.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), bars: field("bars"), note: field("note"))
        try field.update(&tone, "tone")
    }
}
