import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 1分ごとに届く件数と処理できる件数から、キューで待つ件数の変化を描く図
struct BacklogChart {
    /// 件数が変わらない期間
    struct Phase {
        var minutes: Int
        var arrivals: Int
        var capacity: Int
    }

    struct Step {
        var caption: String
        /// 描き進める時刻（分）
        var until: Int
        var motion: TimeInterval
    }

    var phases: [Phase]
    var steps: [Step]

    static let titleHeight: CGFloat = 22
    static let plotHeight: CGFloat = 74
    static let axisHeight: CGFloat = 20
    static let spacing: CGFloat = 10

    var arrivals: [Int] { phases.flatMap { Array(repeating: $0.arrivals, count: $0.minutes) } }
    var capacity: [Int] { phases.flatMap { Array(repeating: $0.capacity, count: $0.minutes) } }

    /// 各分の終わりに待っている件数
    var waiting: [Int] {
        var count = 0
        return zip(arrivals, capacity).map { arrived, processed in
            count = max(count + arrived - processed, 0)
            return count
        }
    }

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: (Self.titleHeight + Self.plotHeight) * 2 + Self.spacing + Self.axisHeight,
            steps: steps.map { SceneStep($0.caption, motion: $0.motion) },
            // 待つ件数が0の間は、上の件数の図だけが動く
            captionPositions: steps.map { step in
                waiting[..<step.until].contains { $0 > 0 } ? .infinity : Self.titleHeight + Self.plotHeight
            }
        ) { moment in
            BacklogChartView(chart: self, playhead: playhead(at: moment))
        }
    }

    /// 現時点で描く時刻（分）
    func playhead(at moment: SceneMoment) -> Double {
        let start = moment.step == 0 ? 0 : Double(steps[moment.step - 1].until)
        return start + (Double(steps[moment.step].until) - start) * moment.progress
    }
}

private struct BacklogChartView: View {
    let chart: BacklogChart
    let playhead: Double

    var body: some View {
        let arrivals = chart.arrivals, capacity = chart.capacity, waiting = chart.waiting
        let current = min(max(Int(playhead.rounded()) - 1, 0), waiting.count - 1)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                legend("届く", arrivals[current], .request)
                legend("処理できる", capacity[current], .response)
                Spacer(minLength: 0)
                Text("1分あたり").font(.system(size: 11)).foregroundStyle(.secondary)
            }
            .frame(height: BacklogChart.titleHeight)
            plot(top: max(arrivals.max() ?? 1, capacity.max() ?? 1)) { index, unit, size in
                bar(index, value: arrivals[index], unit: unit, size: size, tone: .request)
                Rectangle()
                    .fill(DiagramTone.response.color)
                    .frame(width: size.width, height: 2.5)
                    .offset(x: CGFloat(index) * size.width, y: 1 - CGFloat(capacity[index]) * unit)
            }
            HStack {
                Text("待っている件数").font(.system(size: 13, weight: .semibold))
                Spacer()
                Text("\((playhead > 0 ? waiting[current] : 0).formatted())件")
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
                    .foregroundStyle(DiagramTone.note.color)
            }
            .frame(height: BacklogChart.titleHeight)
            .padding(.top, BacklogChart.spacing)
            plot(top: waiting.max() ?? 1) { index, unit, size in
                bar(index, value: waiting[index], unit: unit, size: size, tone: .note)
            }
            HStack {
                Text("0分")
                Spacer()
                Text("\(waiting.count)分")
            }
            .font(.system(size: 11).monospacedDigit())
            .foregroundStyle(.secondary)
            .frame(height: BacklogChart.axisHeight)
        }
    }

    private func legend(_ name: String, _ value: Int, _ tone: DiagramTone) -> some View {
        Text("\(name) \(value)件")
            .font(.system(size: 12, weight: .semibold).monospacedDigit())
            .foregroundStyle(tone.color)
    }

    /// `unit` は1件あたりの高さ、`size` は1分の幅と図の高さ
    private func plot(top: Int, @ViewBuilder minute: @escaping (Int, CGFloat, CGSize) -> some View) -> some View {
        GeometryReader { geometry in
            let count = chart.arrivals.count
            let size = CGSize(width: geometry.size.width / CGFloat(count), height: geometry.size.height)
            ZStack(alignment: .bottomLeading) {
                Rectangle().fill(Color.primary.opacity(0.05))
                ForEach(0 ..< count, id: \.self) { index in
                    if Double(index) < playhead {
                        minute(index, size.height / CGFloat(top) * 0.94, size)
                    }
                }
            }
        }
        .frame(height: BacklogChart.plotHeight)
    }

    private func bar(_ index: Int, value: Int, unit: CGFloat, size: CGSize, tone: DiagramTone) -> some View {
        Rectangle()
            .fill(tone.color.opacity(0.45))
            .frame(width: size.width, height: CGFloat(value) * unit)
            .offset(x: CGFloat(index) * size.width)
    }
}
