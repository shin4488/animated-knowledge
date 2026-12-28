import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 期限切れになるキーの数を、1秒ごとの棒で比べる図。時間が進む線が左から右へ動き、通り過ぎたところに棒が立つ
struct ExpiryChart {
    struct Series {
        var title: String
        /// 先頭の棒の時刻（秒）
        var start: Int
        var counts: [Int]
        var tone: DiagramTone
    }

    struct Step {
        var caption: String
        /// 棒を描いた後に、空いたところに書く意味
        var note: String
    }

    /// 前提と、棒の高さが何の数か
    var heading: String
    var series: [Series]
    /// 1段階に、系列を1つずつ描く
    var steps: [Step]
    /// 横軸の範囲（秒）
    var range: ClosedRange<Int>

    static let headingHeight: CGFloat = 40
    static let titleHeight: CGFloat = 22
    static let plotHeight: CGFloat = 90
    static let axisHeight: CGFloat = 20
    static let spacing: CGFloat = 10

    func scene(id: String) -> KnowledgeScene {
        let sceneSteps = steps.indices.map { index in
            SceneStep(
                steps[index].caption, opening: [index == 0 ? heading : "", series[index].title],
                beats: [SceneBeat(motion: 5, text: ""), SceneBeat(motion: 0.5, text: steps[index].note)]
            )
        }
        return KnowledgeScene(
            id: id,
            height: bottom(ofSeries: series.count - 1),
            steps: sceneSteps,
            captionPositions: steps.indices.map(bottom)
        ) { moment in
            ExpiryChartView(chart: self, progress: steps.indices.map { step in
                sceneSteps[step].beatRanges.map { moment.progress(of: step).part($0) }
            }, currentStep: moment.step)
        }
    }

    private func bottom(ofSeries index: Int) -> CGFloat {
        Self.headingHeight + CGFloat(index + 1) * (Self.titleHeight + Self.plotHeight + Self.axisHeight + Self.spacing) - Self.spacing
    }
}

private struct ExpiryChartView: View {
    let chart: ExpiryChart
    /// 系列ごとの、棒と意味の進み具合
    let progress: [[Double]]
    let currentStep: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(chart.heading)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .lineSpacing(1)
                .frame(height: ExpiryChart.headingHeight, alignment: .top)
            VStack(alignment: .leading, spacing: ExpiryChart.spacing) {
                ForEach(chart.series.indices, id: \.self) { index in
                    plot(index).opacity(currentStep >= index ? 1 : 0.35)
                }
            }
        }
    }

    private func plot(_ index: Int) -> some View {
        let series = chart.series[index]
        return VStack(alignment: .leading, spacing: 0) {
            Text(series.title)
                .font(.system(size: 13, weight: .semibold))
                .frame(height: ExpiryChart.titleHeight)
            GeometryReader { geometry in bars(of: series, playhead: progress[index][0], size: geometry.size) }
                .frame(height: ExpiryChart.plotHeight)
                .background(Color.primary.opacity(0.05))
                .overlay(alignment: .topLeading) {
                    Text(chart.steps[index].note)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(series.tone.color)
                        .padding(6)
                        .opacity(progress[index][1])
                }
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

    private func bars(of series: ExpiryChart.Series, playhead: Double, size: CGSize) -> some View {
        let top = chart.series.flatMap(\.counts).max() ?? 1
        let width = size.width / CGFloat(chart.range.count)
        return ZStack(alignment: .bottomLeading) {
            Color.clear
            ForEach(series.counts.indices, id: \.self) { offset in
                let order = Double(series.start + offset - chart.range.lowerBound) / Double(chart.range.count)
                Rectangle()
                    .fill(series.tone.color)
                    .frame(width: max(width - 0.8, 1), height: size.height * CGFloat(series.counts[offset]) / CGFloat(top) * playhead.part(order, order + 0.05))
                    .offset(x: CGFloat(order) * size.width)
            }
            if playhead > 0, playhead < 1 {
                Rectangle()
                    .fill(Color.primary.opacity(0.5))
                    .frame(width: 1, height: size.height)
                    .offset(x: playhead * size.width)
            }
        }
    }
}

extension ExpiryChart: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(heading: field("heading"), series: field("series"), steps: field.list("steps"), range: field("range"))
        try field.check("steps", steps, matches: "series", series)
    }
}

extension ExpiryChart.Series: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(title: field("title"), start: field("start"), counts: field("counts"), tone: field("tone"))
    }
}

extension ExpiryChart.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), note: field("note"))
    }
}
