import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 値の大きさを横の棒で並べ、上限の位置に線を引く図
struct TokenSizeChart {
    struct Bar {
        var name: String
        var bytes: Int
        /// 棒を描く段階
        var step: Int
    }

    var bars: [Bar]
    var limit: (name: String, bytes: Int)
    /// 横軸の右端
    var end: Int
    var captions: [String]

    static let nameHeight: CGFloat = 20
    static let barHeight: CGFloat = 16
    static let spacing: CGFloat = 10
    static let limitHeight: CGFloat = 24

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: Self.limitHeight + CGFloat(bars.count) * (Self.nameHeight + Self.barHeight + Self.spacing),
            steps: captions.map { SceneStep($0, motion: 2) },
            captionPositions: captions.indices.map { step in
                Self.limitHeight + CGFloat(bars.count { $0.step <= step }) * (Self.nameHeight + Self.barHeight + Self.spacing)
            }
        ) { moment in
            TokenSizeChartView(chart: self, moment: moment)
        }
    }
}

private struct TokenSizeChartView: View {
    let chart: TokenSizeChart
    let moment: SceneMoment

    var body: some View {
        GeometryReader { geometry in
            let limitX = geometry.size.width * CGFloat(chart.limit.bytes) / CGFloat(chart.end)
            ZStack(alignment: .topLeading) {
                Path { path in
                    path.move(to: CGPoint(x: limitX, y: TokenSizeChart.limitHeight - 4))
                    path.addLine(to: CGPoint(x: limitX, y: geometry.size.height))
                }
                .stroke(DiagramTone.note.color, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                Text("\(chart.limit.name) \(chart.limit.bytes.formatted())バイト")
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .foregroundStyle(DiagramTone.note.color)
                    .frame(width: limitX + 40, height: TokenSizeChart.limitHeight - 4, alignment: .trailing)
                VStack(alignment: .leading, spacing: TokenSizeChart.spacing) {
                    ForEach(Array(chart.bars.enumerated()), id: \.offset) { _, bar in
                        barView(bar, width: geometry.size.width)
                    }
                }
                .padding(.top, TokenSizeChart.limitHeight)
            }
        }
    }

    private func barView(_ bar: TokenSizeChart.Bar, width: CGFloat) -> some View {
        let peers = chart.bars.filter { $0.step == bar.step }
        let order = Double(peers.firstIndex { $0.name == bar.name } ?? 0) / Double(peers.count)
        let progress = moment.progress(of: bar.step).part(order, order + 1 / Double(peers.count))
        let tone: DiagramTone = bar.bytes > chart.limit.bytes ? .failure : .request
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Text(bar.name).font(.system(size: 12, weight: .medium))
                Text("\(bar.bytes.formatted())バイト")
                    .font(.system(size: 12, weight: .semibold).monospacedDigit())
                    .foregroundStyle(tone.color)
                    .opacity(progress.part(0.7, 1))
            }
            .frame(height: TokenSizeChart.nameHeight)
            RoundedRectangle(cornerRadius: 3)
                .fill(tone.color.opacity(0.75))
                .frame(width: max(width * CGFloat(bar.bytes) / CGFloat(chart.end) * progress.part(0, 0.8), 0), height: TokenSizeChart.barHeight)
        }
        .opacity(moment.step >= bar.step ? 1 : 0.35)
    }
}
