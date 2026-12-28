import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 処理にかかる時間を、横軸を時間にした帯で比べる図
struct TimelineDiagram {
    struct Segment {
        /// `text` は、帯を描かずに、空いている時間の意味だけを書く
        enum Style: String, SettingChoice { case bar, waiting, lost, text }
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
    }

    var groups: [Group]
    var steps: [Step]
    /// 横軸の右端の時刻
    var end: Double
    var axisLabel: String
    /// 1段階を描く秒数。細かい帯が多く、帯の数から決めると長くなりすぎるときに指定する
    var motion: TimeInterval?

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
            steps: steps.indices.map { index in
                // 同時に描き終わる帯は、まとめて見られる
                let ends = Set(segments(at: index, reaching: \.end).map(\.end))
                let group = groups[steps[index].group]
                let isFirst = !steps[..<index].contains { $0.group == steps[index].group }
                return SceneStep(
                    steps[index].caption, opening: isFirst ? [group.title] + group.lanes.map(\.name) : [],
                    motion: motion ?? max(Double(ends.count) * 1.5, 3), text: labels(at: index).joined(separator: "、"),
                    lastText: group.lanes.flatMap(\.segments).map(\.end).max().flatMap { ends.contains($0) ? group.result : nil } ?? ""
                )
            },
            captionPositions: steps.map { step in
                step.group == groups.count - 1 ? .infinity : groups[...step.group].reduce(-Self.groupSpacing) {
                    $0 + Self.titleHeight + CGFloat($1.lanes.count) * Self.laneHeight + Self.groupSpacing
                }
            }
        ) { moment in
            TimelineDiagramView(diagram: self, moment: moment)
        }
    }

    /// 段階の中で、帯のうち `time` の時刻まで描き進む帯
    private func segments(at step: Int, reaching time: (Segment) -> Double) -> [Segment] {
        let start = steps[..<step].filter { $0.group == steps[step].group }.map(\.until).max() ?? 0
        return groups[steps[step].group].lanes.flatMap(\.segments).filter { start < time($0) && time($0) <= steps[step].until }
    }

    /// 段階の中で読めるようになる帯の文字。半分まで描いた段階で読めるものとする
    private func labels(at step: Int) -> [String] {
        segments(at: step, reaching: { ($0.start + $0.end) / 2 }).map(\.label).filter { !$0.isEmpty }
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
                    let fullWidth = max((segment.end - segment.start) * scale - 1, 1)
                    let textWidth = segment.label.estimatedWidth
                    let padding = min(max((fullWidth - textWidth) / 2, 1), 4)
                    let labelWidth = min(textWidth + padding * 2, fullWidth)
                    segmentView(segment)
                        .frame(width: max(visible * scale - 1, 1), height: TimelineDiagram.laneHeight - 4)
                        // 文字は動かないよう帯の始まりに寄せ、帯が文字の幅まで伸びたら出す。長い帯の意味を、途中でも読めるようにする
                        .overlay(alignment: .leading) {
                            segmentLabel(segment)
                                .padding(.horizontal, padding)
                                .frame(width: labelWidth, alignment: .leading)
                                .opacity(visible * scale >= labelWidth ? 1 : 0)
                        }
                        .offset(x: segment.start * scale)
                }
            }
            if playhead > 0 {
                Rectangle()
                    .fill(Color.primary.opacity(0.5))
                    .frame(width: 1, height: TimelineDiagram.laneHeight)
                    // 右端に着いたときも、帯の範囲に収める
                    .offset(x: min(playhead * scale, width - 1))
            }
        }
    }

    private func segmentLabel(_ segment: TimelineDiagram.Segment) -> some View {
        Text(segment.label)
            .font(.system(size: 10.5, weight: .medium))
            .foregroundStyle(segment.style == .text ? segment.color : .primary)
            .lineLimit(1)
            .minimumScaleFactor(0.65)
    }

    private func segmentView(_ segment: TimelineDiagram.Segment) -> some View {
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
            case .text: EmptyView()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private extension String {
    /// 帯の文字の幅の目安。全角と半角で分ける
    var estimatedWidth: CGFloat { reduce(0) { $0 + ($1.isASCII ? 6.5 : 10.6) } }
}

extension TimelineDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(groups: field.list("groups"), steps: field.list("steps"), end: field("end"), axisLabel: field("axisLabel"))
        try field.update(&motion, "motion")
        try field.check("group", steps.map(\.group), in: groups.indices)
    }
}

extension TimelineDiagram.Group: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(title: field("title"), lanes: field("lanes"))
        try field.update(&result, "result")
    }
}

extension TimelineDiagram.Lane: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(name: field("name"), segments: field("segments"))
    }
}

extension TimelineDiagram.Segment: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(start: field("start"), end: field("end"), color: field("color", in: Color.diagramColors))
        try field.update(&label, "label")
        try field.update(&style, "style")
    }
}

extension TimelineDiagram.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), group: field("group"), until: field("until"))
    }
}
