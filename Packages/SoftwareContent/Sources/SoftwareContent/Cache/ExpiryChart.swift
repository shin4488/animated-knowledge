import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 期限切れになるキーの数を、1秒ごとの棒で比べる図
struct ExpiryChart {
    struct Series {
        var title: String
        /// 先頭の棒の時刻（秒）
        var start: Int
        var counts: [Int]
        var tone: DiagramTone
    }

    /// 1段階に1つずつ描く
    var series: [Series]
    var captions: [String]
    /// 横軸の範囲（秒）
    var range: ClosedRange<Int>

    static let titleHeight: CGFloat = 22
    static let plotHeight: CGFloat = 90
    static let axisHeight: CGFloat = 20
    static let spacing: CGFloat = 10

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: bottom(ofSeries: series.count - 1),
            steps: captions.map { SceneStep($0, motion: 2) },
            captionPositions: captions.indices.map(bottom)
        ) { moment in
            ExpiryChartView(chart: self, moment: moment)
        }
    }

    private func bottom(ofSeries index: Int) -> CGFloat {
        CGFloat(index + 1) * (Self.titleHeight + Self.plotHeight + Self.axisHeight + Self.spacing) - Self.spacing
    }
}

private struct ExpiryChartView: View {
    let chart: ExpiryChart
    let moment: SceneMoment

    var body: some View {
        let top = chart.series.flatMap(\.counts).max() ?? 1
        VStack(alignment: .leading, spacing: ExpiryChart.spacing) {
            ForEach(chart.series.indices, id: \.self) { index in
                let progress = moment.progress(of: index)
                plot(chart.series[index], top: top, progress: progress)
                    .opacity(moment.step >= index ? 1 : 0.35)
            }
        }
    }

    private func plot(_ series: ExpiryChart.Series, top: Int, progress: Double) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(series.title).font(.system(size: 13, weight: .semibold))
                Spacer()
                Text("最大 \((series.counts.max() ?? 0).formatted())件/秒")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(series.tone.color)
                    .opacity(progress.part(0.8, 1))
            }
            .frame(height: ExpiryChart.titleHeight)
            GeometryReader { geometry in
                let width = geometry.size.width / CGFloat(chart.range.count)
                ZStack(alignment: .bottomLeading) {
                    Rectangle().fill(Color.primary.opacity(0.05))
                    ForEach(series.counts.indices, id: \.self) { offset in
                        // 時刻の順に、左から伸びる
                        let order = Double(offset) / Double(series.counts.count) * 0.6
                        let height = geometry.size.height * CGFloat(series.counts[offset]) / CGFloat(top)
                        Rectangle()
                            .fill(series.tone.color)
                            .frame(width: max(width - 0.8, 1), height: height * progress.part(order, order + 0.4))
                            .offset(x: CGFloat(series.start + offset - chart.range.lowerBound) * width)
                    }
                }
            }
            .frame(height: ExpiryChart.plotHeight)
            HStack {
                Text("\(chart.range.lowerBound)秒後")
                Spacer()
                Text("保存してからの時間")
                Spacer()
                Text("\(chart.range.upperBound)秒後")
            }
            .font(.system(size: 11).monospacedDigit())
            .foregroundStyle(.secondary)
            .frame(height: ExpiryChart.axisHeight)
        }
    }
}
