import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// React DevTools の Profiler と同じ並べ方で、コンポーネントの呼び出しにかかった時間を帯の幅で描く図。
/// 上の段が親で、呼ばれなかったものは灰色にする
struct RenderProfileDiagram {
    struct Bar {
        var name: String
        /// 帯に書く時間。空のときは名前だけを書く
        var time = ""
        /// 上から何段目か
        var level: Int
        /// 左端の位置と幅。図の幅を 1 とする
        var x: Double
        var width: Double
        /// 時間のかかったものは橙、短いものは青
        var tone = DiagramTone.note
    }

    struct Record {
        var title: String
        var bars: [Bar]
        /// 呼ばれなかった帯の番号
        var skipped: Set<Int> = []
        /// 文字を打ってから、画面に出るまでの時間（ミリ秒）
        var latency: Double
    }

    struct Step {
        var caption: String
        var record: Int
        /// 選んだ帯の番号と、Profiler に表示される理由
        var selection: (bar: Int, reason: String)?
        var startsNewPage = false
    }

    var records: [Record]
    var steps: [Step]
    /// 時間の帯の右端
    var maxLatency: Double

    static let titleHeight: CGFloat = 24
    static let barHeight: CGFloat = 26
    static let reasonHeight: CGFloat = 58
    static let latencyHeight: CGFloat = 46

    var levels: Int { (records.flatMap(\.bars).map(\.level).max() ?? 0) + 1 }

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: Self.titleHeight + CGFloat(levels) * Self.barHeight + Self.reasonHeight + Self.latencyHeight,
            steps: steps.map { SceneStep($0.caption, motion: 2) },
            captionPositions: steps.indices.map { index in
                // 同じ記録を続けて見せる段階では、理由の欄だけが動く
                index == 0 || steps[index].startsNewPage
                    ? .infinity : Self.titleHeight + CGFloat(levels) * Self.barHeight + Self.reasonHeight
            }
        ) { moment in
            RenderProfileDiagramView(diagram: self, moment: moment)
        }
    }
}

private struct RenderProfileDiagramView: View {
    let diagram: RenderProfileDiagram
    let moment: SceneMoment

    var body: some View {
        let step = diagram.steps[moment.step]
        let record = diagram.records[step.record]
        // 同じ記録を続けて見せる段階では、描き直さない
        let isNew = moment.step == 0 || step.startsNewPage
        let progress = isNew ? moment.progress : 1
        VStack(alignment: .leading, spacing: 0) {
            Text(record.title)
                .font(.system(size: 13, weight: .semibold))
                .frame(height: RenderProfileDiagram.titleHeight)
            GeometryReader { geometry in
                ForEach(record.bars.indices, id: \.self) { index in
                    let bar = record.bars[index]
                    barView(bar, isSkipped: record.skipped.contains(index), selection: step.selection?.bar == index ? moment.progress.part(0, 0.3) : 0)
                        .frame(width: bar.width * geometry.size.width - 2, height: RenderProfileDiagram.barHeight - 3)
                        .opacity(progress.part(Double(bar.level) * 0.2, Double(bar.level) * 0.2 + 0.2))
                        .offset(x: bar.x * geometry.size.width, y: CGFloat(bar.level) * RenderProfileDiagram.barHeight)
                }
            }
            .frame(height: CGFloat(diagram.levels) * RenderProfileDiagram.barHeight)
            reason(step.selection?.reason)
            latency(record.latency, progress: progress.part(0.6, 1))
        }
    }

    private func barView(_ bar: RenderProfileDiagram.Bar, isSkipped: Bool, selection: Double) -> some View {
        let color = (isSkipped ? DiagramTone.waiting : bar.tone).color
        return HStack(spacing: 6) {
            Text(bar.name).font(.system(size: 11.5, weight: .medium, design: .monospaced))
            if !bar.time.isEmpty { Text(bar.time).font(.system(size: 11)) }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .foregroundStyle(isSkipped ? .secondary : .primary)
        .background(color.opacity(isSkipped ? 0.15 : 0.35), in: .rect(cornerRadius: 3))
        .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(Color.primary.opacity(selection), lineWidth: 2) }
    }

    /// Profiler の右側に出る「Why did this render?」の欄
    @ViewBuilder
    private func reason(_ text: String?) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            if let text {
                Text("Why did this render?").font(.system(size: 11.5, weight: .semibold))
                Text(text).font(.system(size: 11.5, design: .monospaced))
            }
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, minHeight: RenderProfileDiagram.reasonHeight - 14, alignment: .leading)
        .background(Color.primary.opacity(text == nil ? 0 : 0.05), in: .rect(cornerRadius: 7))
        .opacity(moment.progress.part(0.2, 0.5))
        .frame(height: RenderProfileDiagram.reasonHeight)
    }

    private func latency(_ value: Double, progress: Double) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("文字を打ってから、画面に出るまで").font(.system(size: 11.5, weight: .semibold)).foregroundStyle(.secondary)
            GeometryReader { geometry in
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(DiagramTone.request.color.opacity(0.45))
                        .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(DiagramTone.request.color) }
                        .frame(width: max(geometry.size.width * value / diagram.maxLatency * progress, 1))
                    Text("約\(Int(value))ミリ秒").font(.system(size: 12, weight: .semibold)).fixedSize().opacity(progress >= 1 ? 1 : 0)
                }
            }
            .frame(height: 20)
        }
        .frame(height: RenderProfileDiagram.latencyHeight, alignment: .bottomLeading)
    }
}
