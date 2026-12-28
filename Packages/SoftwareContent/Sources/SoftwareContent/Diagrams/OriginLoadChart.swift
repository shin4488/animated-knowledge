import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// CDNから削除した前後で、オリジンに届いたリクエストの数を、1秒ごとの棒で比べる図
struct OriginLoadChart {
    struct Series {
        var title: String
        var counts: [Int]
        var tone: DiagramTone
    }

    struct Step {
        var caption: String
        /// 描き進める系列と、そこまでに描く棒の数
        var series: Int
        var until: Int
        var motion: TimeInterval
        /// 棒を描いた後に、棒の上の空いたところに書く意味
        var note: String
    }

    /// 棒の高さが何の件数かと、その前提
    var heading: String
    var series: [Series]
    /// 削除する前の棒の数
    var secondsBefore: Int
    var steps: [Step]

    static let headingHeight: CGFloat = 40
    static let titleHeight: CGFloat = 22
    static let plotHeight: CGFloat = 96
    static let axisHeight: CGFloat = 20
    static let spacing: CGFloat = 12

    func scene(id: String) -> KnowledgeScene {
        let sceneSteps = steps.indices.map { index in
            let step = steps[index], series = series[step.series]
            let peak = step.until == series.counts.count ? peakLabel(of: series) : ""
            return SceneStep(
                step.caption, opening: index == 0 ? [heading] + self.series.map(\.title) : [],
                beats: [SceneBeat(motion: step.motion, text: peak), SceneBeat(motion: 0.5, text: step.note)]
            )
        }
        return KnowledgeScene(
            id: id,
            height: bottom(ofSeries: series.count - 1),
            steps: sceneSteps,
            captionPositions: steps.map { bottom(ofSeries: $0.series) }
        ) { moment in
            OriginLoadChartView(chart: self, progress: steps.indices.map { step in
                sceneSteps[step].beatRanges.map { moment.progress(of: step).part($0) }
            }, currentStep: moment.step)
        }
    }

    func peakLabel(of series: Series) -> String { "削除後の最大 \(series.counts[secondsBefore...].max() ?? 0)件/秒" }

    private func bottom(ofSeries index: Int) -> CGFloat {
        Self.headingHeight + CGFloat(index + 1) * (Self.titleHeight + Self.plotHeight + Self.axisHeight + Self.spacing) - Self.spacing
    }
}

private struct OriginLoadChartView: View {
    let chart: OriginLoadChart
    /// 段階ごとの、棒と意味の進み具合
    let progress: [[Double]]
    let currentStep: Int

    var body: some View {
        let top = chart.series.flatMap(\.counts).max() ?? 1
        VStack(alignment: .leading, spacing: 0) {
            Text(chart.heading)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .lineSpacing(1)
                .frame(height: OriginLoadChart.headingHeight, alignment: .top)
            VStack(alignment: .leading, spacing: OriginLoadChart.spacing) {
                ForEach(chart.series.indices, id: \.self) { index in
                    plot(index, top: top, playhead: playhead(series: index))
                        .opacity(chart.steps[...currentStep].contains { $0.series == index } ? 1 : 0.35)
                }
            }
        }
    }

    /// 現時点で、その系列に描く棒の数
    private func playhead(series index: Int) -> Double {
        chart.steps.indices.filter { chart.steps[$0].series == index }
            .reduce(0) { $0 + (Double(chart.steps[$1].until) - $0) * progress[$1][0] }
    }

    private func plot(_ index: Int, top: Int, playhead: Double) -> some View {
        let series = chart.series[index]
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(series.title).font(.system(size: 13, weight: .semibold))
                Spacer()
                Text(chart.peakLabel(of: series))
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(series.tone.color)
                    .opacity(playhead >= Double(series.counts.count) ? 1 : 0)
            }
            .frame(height: OriginLoadChart.titleHeight)
            GeometryReader { geometry in
                let width = geometry.size.width / CGFloat(series.counts.count)
                let border = CGFloat(chart.secondsBefore) * width
                ZStack(alignment: .bottomLeading) {
                    Rectangle().fill(Color.primary.opacity(0.05))
                    ForEach(series.counts.indices, id: \.self) { index in
                        Rectangle()
                            .fill(index < chart.secondsBefore ? DiagramTone.request.color : series.tone.color)
                            .frame(
                                width: width - 1,
                                height: geometry.size.height * 0.94 * CGFloat(series.counts[index]) / CGFloat(top)
                                    * (playhead - Double(index)).part(0, 1)
                            )
                            .offset(x: CGFloat(index) * width)
                    }
                    Path { path in
                        path.move(to: .zero)
                        path.addLine(to: CGPoint(x: 0, y: geometry.size.height))
                    }
                    .stroke(Color.primary.opacity(0.6), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .offset(x: border - 0.5)
                    ForEach(chart.steps.indices.filter { chart.steps[$0].series == index }, id: \.self) { step in
                        let isBefore = chart.steps[step].until <= chart.secondsBefore
                        Text(chart.steps[step].note)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(isBefore ? DiagramTone.request.color : series.tone.color)
                            .multilineTextAlignment(isBefore ? .center : .trailing)
                            .fixedSize()
                            .padding(.top, 6)
                            .padding(.trailing, isBefore ? 0 : 6)
                            .frame(width: isBefore ? border : geometry.size.width, height: geometry.size.height, alignment: isBefore ? .top : .topTrailing)
                            .opacity(progress[step][1])
                    }
                }
            }
            .frame(height: OriginLoadChart.plotHeight)
            GeometryReader { geometry in
                let width = geometry.size.width / CGFloat(series.counts.count)
                ZStack {
                    Text("\(chart.secondsBefore)秒前").frame(maxWidth: .infinity, alignment: .leading)
                    Text("\(series.counts.count - chart.secondsBefore)秒後").frame(maxWidth: .infinity, alignment: .trailing)
                    Text("削除").position(x: CGFloat(chart.secondsBefore) * width, y: OriginLoadChart.axisHeight / 2)
                }
                .frame(height: OriginLoadChart.axisHeight)
            }
            .font(.system(size: 11).monospacedDigit())
            .foregroundStyle(.secondary)
            .frame(height: OriginLoadChart.axisHeight)
        }
    }
}

extension OriginLoadChart: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(heading: field("heading"), series: field("series"), secondsBefore: field("secondsBefore"), steps: field.list("steps"))
        try field.check("series", steps.map(\.series), in: series.indices)
    }
}

extension OriginLoadChart.Series: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(title: field("title"), counts: field("counts"), tone: field("tone"))
    }
}

extension OriginLoadChart.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), series: field("series"), until: field("until"), motion: field.motion(), note: field("note"))
    }
}
