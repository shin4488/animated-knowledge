import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 処理にかかる時間を、横軸を時間にした帯で比べる図
struct TimelineDiagram {
    struct Segment {
        enum Style { case bar, waiting, lost }
        var start: Double
        var end: Double
        var label = ""
        var color: Color
        var style = Style.bar
    }

    struct Lane {
        var name: String
        var segments: [Segment]
    }

    struct Group {
        var title: String
        var lanes: [Lane]
        /// 帯の右に出す結果
        var result: String?
    }

    struct Step {
        var caption: String
        /// 描き進めるグループと時刻
        var group: Int
        var until: Double
        var motion: TimeInterval
    }

    var groups: [Group]
    var steps: [Step]
    /// 横軸の右端の時刻
    var end: Double
    var axisLabel: String

    static let titleHeight: CGFloat = 24
    static let laneHeight: CGFloat = 26
    static let groupSpacing: CGFloat = 14
    static let axisHeight: CGFloat = 20

    func scene(id: String) -> KnowledgeScene {
        let lanes = groups.reduce(0) { $0 + $1.lanes.count }
        return KnowledgeScene(
            id: id,
            height: CGFloat(groups.count) * (Self.titleHeight + Self.groupSpacing)
                + CGFloat(lanes) * Self.laneHeight + Self.axisHeight,
            steps: steps.map { SceneStep($0.caption, motion: $0.motion) },
            captionPositions: steps.map { step in
                step.group == groups.count - 1 ? .infinity : groups[...step.group].reduce(-Self.groupSpacing) {
                    $0 + Self.titleHeight + CGFloat($1.lanes.count) * Self.laneHeight + Self.groupSpacing
                }
            }
        ) { moment in
            TimelineDiagramView(diagram: self, moment: moment)
        }
    }

    /// 現時点でそのグループをどこまで描くかを表す時刻
    func playhead(group: Int, moment: SceneMoment) -> Double {
        var time = 0.0
        for index in 0 ... moment.step where steps[index].group == group {
            time += (steps[index].until - time) * moment.progress(of: index)
        }
        return time
    }
}

private struct TimelineDiagramView: View {
    let diagram: TimelineDiagram
    let moment: SceneMoment
    private let nameWidth: CGFloat = 52

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(diagram.groups.indices, id: \.self) { index in
                groupView(diagram.groups[index], playhead: diagram.playhead(group: index, moment: moment))
                    .opacity(isStarted(index) ? 1 : 0.35)
                    .padding(.bottom, TimelineDiagram.groupSpacing)
            }
            HStack(spacing: 4) {
                Text(diagram.axisLabel)
                Image(systemName: "arrow.right")
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .padding(.leading, nameWidth)
            .frame(height: TimelineDiagram.axisHeight)
        }
    }

    private func isStarted(_ group: Int) -> Bool {
        diagram.steps[...moment.step].contains { $0.group == group }
    }

    private func groupView(_ group: TimelineDiagram.Group, playhead: Double) -> some View {
        let groupEnd = group.lanes.flatMap(\.segments).map(\.end).max() ?? 0
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(group.title).font(.system(size: 13, weight: .semibold))
                Spacer()
                if let result = group.result, playhead >= groupEnd {
                    Text(result).font(.system(size: 12, weight: .semibold).monospacedDigit())
                }
            }
            .frame(height: TimelineDiagram.titleHeight)
            ForEach(group.lanes.indices, id: \.self) { index in
                HStack(spacing: 0) {
                    Text(group.lanes[index].name)
                        .font(.system(size: 11, design: .monospaced))
                        .frame(width: nameWidth, alignment: .leading)
                    GeometryReader { geometry in
                        lane(group.lanes[index], playhead: playhead, width: geometry.size.width)
                    }
                }
                .frame(height: TimelineDiagram.laneHeight)
            }
        }
    }

    private func lane(_ lane: TimelineDiagram.Lane, playhead: Double, width: CGFloat) -> some View {
        let scale = width / diagram.end
        return ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Color.primary.opacity(0.05))
                .frame(height: TimelineDiagram.laneHeight - 4)
            ForEach(lane.segments.indices, id: \.self) { index in
                let segment = lane.segments[index]
                let visible = min(playhead, segment.end) - segment.start
                if visible > 0 {
                    segmentView(segment, isComplete: playhead >= segment.end)
                        .frame(width: max(visible * scale - 1, 1), height: TimelineDiagram.laneHeight - 4)
                        .offset(x: segment.start * scale)
                }
            }
            if playhead > 0 {
                Rectangle()
                    .fill(Color.primary.opacity(0.5))
                    .frame(width: 1, height: TimelineDiagram.laneHeight)
                    // 図の枠の外は切り取られるため、右端に着いたときも枠の中に置く
                    .offset(x: min(playhead * scale, width - 1))
            }
        }
    }

    private func segmentView(_ segment: TimelineDiagram.Segment, isComplete: Bool) -> some View {
        ZStack {
            switch segment.style {
            case .bar:
                RoundedRectangle(cornerRadius: 3).fill(segment.color.opacity(0.45))
                    .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(segment.color) }
            case .waiting:
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(DiagramTone.waiting.color, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
            case .lost:
                RoundedRectangle(cornerRadius: 3).strokeBorder(DiagramTone.failure.color, lineWidth: 1.5)
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(DiagramTone.failure.color)
            }
        }
        // 文字の幅が帯の位置に影響しないよう、重ねて表示する
        .overlay {
            Text(segment.label)
                .font(.system(size: 10.5, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .padding(.horizontal, 1)
                .opacity(isComplete ? 1 : 0)
        }
    }
}
