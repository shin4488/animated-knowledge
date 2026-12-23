import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 1往復で送れる量の移り変わりを、往復ごとの棒で描く図
struct CongestionChart {
    struct Step {
        var caption: String
        /// この段階の終わりまでに描く棒の数
        var until: Int
    }

    /// 往復ごとの、確認応答を待たずに送れるパケットの数
    var windows: [Int]
    /// パケットが失われた往復
    var lostAt: Int
    var steps: [Step]

    static let titleHeight: CGFloat = 22
    static let valueHeight: CGFloat = 32
    static let barHeight: CGFloat = 130
    static let axisHeight: CGFloat = 22

    func scene(id: String) -> KnowledgeScene {
        let starts = [0] + steps.dropLast().map(\.until)
        return KnowledgeScene(
            id: id,
            height: Self.titleHeight + Self.valueHeight + Self.barHeight + Self.axisHeight,
            steps: zip(steps, starts).map { SceneStep($0.caption, motion: max(Double($0.until - $1) * 0.5, 1)) }
        ) { moment in
            CongestionChartView(chart: self, drawn: drawn(at: moment))
        }
    }

    /// 描き終えた棒の数。小数は、描いている途中の棒の進み具合
    func drawn(at moment: SceneMoment) -> Double {
        let start = moment.step == 0 ? 0 : steps[moment.step - 1].until
        return Double(start) + Double(steps[moment.step].until - start) * moment.progress
    }
}

private struct CongestionChartView: View {
    let chart: CongestionChart
    let drawn: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("1往復で送れるパケットの数")
                .font(.system(size: 12, weight: .semibold))
                .frame(height: CongestionChart.titleHeight, alignment: .top)
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(chart.windows.indices, id: \.self) { index in
                    // 失われた次の往復は、×が出てから描く
                    bar(index, progress: (drawn - Double(index)).part(index == chart.lostAt + 1 ? 0.4 : 0, 1))
                }
            }
            .frame(height: CongestionChart.valueHeight + CongestionChart.barHeight, alignment: .bottom)
            Rectangle().fill(Color.primary.opacity(0.35)).frame(height: 1)
            HStack(spacing: 4) {
                Text("往復の回数")
                Image(systemName: "arrow.right")
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .frame(height: CongestionChart.axisHeight - 1)
        }
    }

    private func bar(_ index: Int, progress: Double) -> some View {
        let isLost = index == chart.lostAt && drawn > Double(index + 1)
        let color = isLost ? DiagramTone.failure.color : DiagramTone.request.color
        let height = CongestionChart.barHeight * CGFloat(chart.windows[index]) / CGFloat(chart.windows.max() ?? 1)
        return VStack(spacing: 2) {
            if isLost {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(color)
            }
            Text("\(chart.windows[index])")
                .font(.system(size: 10, weight: .medium).monospacedDigit())
                .fixedSize()
                .opacity(progress.part(0.6, 1))
            RoundedRectangle(cornerRadius: 2)
                .fill(color.opacity(0.45))
                .overlay { RoundedRectangle(cornerRadius: 2).strokeBorder(color) }
                .frame(height: max(height * progress, 1))
                .opacity(progress > 0 ? 1 : 0)
        }
        .frame(maxWidth: .infinity)
    }
}
