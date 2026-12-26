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
    }

    var series: [Series]
    /// 削除する前の棒の数
    var secondsBefore: Int
    var steps: [Step]

    static let titleHeight: CGFloat = 22
    static let plotHeight: CGFloat = 84
    static let axisHeight: CGFloat = 20
    static let spacing: CGFloat = 12

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: bottom(ofSeries: series.count - 1),
            steps: steps.map { SceneStep($0.caption, motion: $0.motion) },
            captionPositions: steps.map { bottom(ofSeries: $0.series) }
        ) { moment in
            OriginLoadChartView(chart: self, moment: moment)
        }
    }

    private func bottom(ofSeries index: Int) -> CGFloat {
        CGFloat(index + 1) * (Self.titleHeight + Self.plotHeight + Self.axisHeight + Self.spacing) - Self.spacing
    }

    /// 現時点で、その系列に描く棒の数
    func playhead(series index: Int, moment: SceneMoment) -> Double {
        var count = 0.0
        for step in 0 ... moment.step where steps[step].series == index {
            count += (Double(steps[step].until) - count) * moment.progress(of: step)
        }
        return count
    }
}

private struct OriginLoadChartView: View {
    let chart: OriginLoadChart
    let moment: SceneMoment

    var body: some View {
        let top = chart.series.flatMap(\.counts).max() ?? 1
        VStack(alignment: .leading, spacing: OriginLoadChart.spacing) {
            ForEach(chart.series.indices, id: \.self) { index in
                let playhead = chart.playhead(series: index, moment: moment)
                plot(chart.series[index], top: top, playhead: playhead)
                    .opacity(chart.steps[...moment.step].contains { $0.series == index } ? 1 : 0.35)
            }
        }
    }

    private func plot(_ series: OriginLoadChart.Series, top: Int, playhead: Double) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(series.title).font(.system(size: 13, weight: .semibold))
                Spacer()
                Text("削除後の最大 \(series.counts[chart.secondsBefore...].max() ?? 0)件/秒")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(series.tone.color)
                    .opacity(playhead >= Double(series.counts.count) ? 1 : 0)
            }
            .frame(height: OriginLoadChart.titleHeight)
            GeometryReader { geometry in
                let width = geometry.size.width / CGFloat(series.counts.count)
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
                    .offset(x: CGFloat(chart.secondsBefore) * width - 0.5)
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
