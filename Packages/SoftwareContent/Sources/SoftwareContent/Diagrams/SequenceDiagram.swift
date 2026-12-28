import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 参加者の間のやり取りを、上から下へ時間順に描く図
struct SequenceDiagram {
    enum Event {
        /// `detail` は矢印の下に書く補足で、改行できる。`isLost` は途中で失われたメッセージ
        case message(from: Int, to: Int, String, detail: String? = nil, tone: DiagramTone, isLost: Bool = false)
        /// 参加者の側で起きたこと
        case note(at: Int, String, tone: DiagramTone = .note)
        /// 区切りの線と、その時点の名前
        case marker(String)

        var height: CGFloat {
            switch self {
            case .message(_, _, _, let detail, _, _): 36 + 14 * CGFloat(detail?.lineCount ?? 0)
            case .note(_, let text, _): 16 + 14 * CGFloat(text.lineCount)
            case .marker: 24
            }
        }

        fileprivate func beat(participants: [String]) -> SceneBeat {
            func name(_ index: Int) -> String { participants[index].components(separatedBy: "\n")[0] }
            return switch self {
            case .message(let from, let to, let label, let detail, _, let isLost):
                SceneBeat(
                    motion: 1.1, text: label + (detail ?? ""),
                    spokenText: "\(name(from))から\(name(to))へ、\([label, detail].compactMap(\.self).joined(separator: "、"))\(isLost ? "、届かない" : "")"
                )
            case .note(let index, let text, _): SceneBeat(motion: 0.5, text: text, spokenText: "\(name(index))：\(text)")
            case .marker(let text): SceneBeat(motion: 0.5, text: text)
            }
        }
    }

    struct Step {
        var caption: String
        var events: [Event]
        /// それまでのやり取りを消してから描く
        var startsNewPage = false
    }

    /// 2行目からは、名前の下に小さく書く役割
    var participants: [String]
    var steps: [Step]

    static let headerHeight: CGFloat = 34

    func scene(id: String) -> KnowledgeScene {
        let sceneSteps = steps.indices.map { index in
            SceneStep(steps[index].caption, opening: index == 0 ? participants : [], beats: steps[index].events.map { $0.beat(participants: participants) })
        }
        let pages = steps.indices.map { rows(at: $0, in: sceneSteps) }
        let bottoms = pages.map { Self.headerHeight + 6 + ($0.last?.maxY ?? 0) }
        return KnowledgeScene(
            id: id,
            height: bottoms.max() ?? 0,
            steps: sceneSteps,
            captionPositions: bottoms
        ) { moment in
            SequenceDiagramView(participants: participants, rows: pages[moment.step], moment: moment)
        }
    }

    struct Row: Identifiable {
        var id: Int
        var event: Event
        var minY: CGFloat
        var maxY: CGFloat { minY + event.height }
        var step: Int
        /// 段階の中で、この行が動く範囲
        var range: ClosedRange<Double>
    }

    /// 指定した段階で表示するやり取り
    private func rows(at step: Int, in sceneSteps: [SceneStep]) -> [Row] {
        let firstStep = steps[...step].lastIndex(where: \.startsNewPage) ?? 0
        var rows: [Row] = []
        var y: CGFloat = 0
        for index in firstStep ... step {
            for (event, range) in zip(steps[index].events, sceneSteps[index].beatRanges) {
                rows.append(Row(id: rows.count, event: event, minY: y, step: index, range: range))
                y += event.height
            }
        }
        return rows
    }
}

private struct SequenceDiagramView: View {
    let participants: [String]
    let rows: [SequenceDiagram.Row]
    let moment: SceneMoment

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .topLeading) {
                ForEach(participants.indices, id: \.self) { index in
                    Path { path in
                        path.move(to: CGPoint(x: x(index, width), y: SequenceDiagram.headerHeight))
                        path.addLine(to: CGPoint(x: x(index, width), y: geometry.size.height))
                    }
                    .stroke(Color.primary.opacity(0.25), lineWidth: 1)
                }
                ForEach(rows) { row in
                    let progress = moment.progress(of: row.step).part(row.range)
                    rowView(row.event, progress: progress, emphasis: moment.emphasis(of: row.step), width: width)
                        .frame(width: width, height: row.event.height)
                        .opacity(progress > 0 ? 1 : 0)
                        .offset(y: SequenceDiagram.headerHeight + 6 + row.minY)
                }
                ForEach(participants.indices, id: \.self) { index in
                    ParticipantName(lines: participants[index].components(separatedBy: "\n"))
                        .frame(width: columnWidth(width) - 8, height: SequenceDiagram.headerHeight)
                        .background(Color.primary.opacity(0.09), in: .rect(cornerRadius: 7))
                        .position(x: x(index, width), y: SequenceDiagram.headerHeight / 2)
                }
            }
        }
    }

    private func columnWidth(_ width: CGFloat) -> CGFloat {
        min(width / CGFloat(participants.count), 130)
    }

    /// 参加者の縦線の位置。両端の参加者は、見出しが図の端にそろう位置に置く
    private func x(_ index: Int, _ width: CGFloat) -> CGFloat {
        let half = columnWidth(width) / 2
        return half + (width - half * 2) * CGFloat(index) / CGFloat(max(participants.count - 1, 1))
    }

    /// 文字の背景は薄くせず、後ろの縦線が文字に透けないようにする
    @ViewBuilder
    private func rowView(_ event: SequenceDiagram.Event, progress: Double, emphasis: Double, width: CGFloat) -> some View {
        switch event {
        case .message(let from, let to, let label, let detail, let tone, let isLost):
            MessageArrow(
                from: x(from, width), to: x(to, width), label: label, detail: detail,
                color: tone.color, isLost: isLost, progress: progress, emphasis: emphasis
            )
        case .note(let index, let text, let tone):
            NoteLayout(lineX: x(index, width)) {
                NoteBox(text: text, color: tone.color)
                    .opacity(emphasis)
                    .background(StageBackground(), in: .rect(cornerRadius: 5))
            }
            .opacity(progress)
        case .marker(let text):
            HStack(spacing: 6) {
                Line().stroke(Color.primary.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [3, 3])).frame(height: 1)
                Text(text)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.primary.opacity(0.75))
                    .fixedSize()
                    .padding(.horizontal, 3)
                    .opacity(emphasis)
                    .background(StageBackground())
            }
            .opacity(progress)
        }
    }
}

private struct ParticipantName: View {
    let lines: [String]

    var body: some View {
        VStack(spacing: 0) {
            Text(lines[0]).font(.system(size: 12, weight: .semibold))
            ForEach(lines.dropFirst(), id: \.self) { Text($0).font(.system(size: 10.5)).foregroundStyle(.secondary) }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }
}

private struct MessageArrow: View {
    let from: CGFloat
    let to: CGFloat
    let label: String
    let detail: String?
    let color: Color
    let isLost: Bool
    let progress: Double
    let emphasis: Double

    private let lineY: CGFloat = 26

    var body: some View {
        let color = color.opacity(emphasis)
        let end = isLost ? from + (to - from) * 0.6 : to
        let tip = from + (end - from) * progress
        let labelX = (from + end) / 2
        let labelWidth = abs(end - from) - 12
        ZStack(alignment: .topLeading) {
            Path { path in
                path.move(to: CGPoint(x: from, y: lineY))
                path.addLine(to: CGPoint(x: tip, y: lineY))
            }
            .stroke(color, style: StrokeStyle(lineWidth: 2, dash: isLost ? [4, 3] : []))
            if isLost, progress >= 1 {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(DiagramTone.failure.color.opacity(emphasis))
                    .position(x: tip, y: lineY)
            } else {
                Path.arrowHead(
                    at: CGPoint(x: tip, y: lineY), direction: CGVector(dx: to > from ? 1 : -1, dy: 0),
                    length: 8, halfWidth: 5, travel: abs(tip - from)
                )
                .fill(color)
            }
            text(label, size: 12, weight: .medium, maxWidth: labelWidth).position(x: labelX, y: lineY - 13)
            if let detail {
                text(detail, size: 11, weight: .regular, maxWidth: labelWidth)
                    .foregroundStyle(.secondary)
                    .position(x: labelX, y: lineY + 6 + 7 * CGFloat(detail.lineCount))
            }
        }
    }

    private func text(_ value: String, size: CGFloat, weight: Font.Weight, maxWidth: CGFloat) -> some View {
        Text(value)
            .font(.system(size: size, weight: weight, design: .monospaced))
            .lineLimit(value.lineCount)
            .multilineTextAlignment(.center)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 3)
            .opacity(emphasis)
            // 途中の参加者の縦線が文字に重ならないようにする
            .background(StageBackground())
            .frame(maxWidth: maxWidth)
            .fixedSize(horizontal: false, vertical: true)
            .opacity(progress.part(0, 0.3))
    }
}

private struct NoteBox: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(color.opacity(0.2), in: .rect(cornerRadius: 5))
            .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(color.opacity(0.7)) }
            .fixedSize()
    }
}

/// 注記の中央を縦線に合わせる。図の外にはみ出すときだけ、収まる位置までずらす
private struct NoteLayout: Layout {
    /// 参加者の縦線の位置
    let lineX: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        proposal.replacingUnspecifiedDimensions()
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews {
            let halfWidth = subview.sizeThatFits(.unspecified).width / 2
            let x = max(halfWidth, min(lineX, bounds.width - halfWidth))
            subview.place(at: CGPoint(x: bounds.minX + x, y: bounds.midY), anchor: .center, proposal: .unspecified)
        }
    }
}

private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}

extension SequenceDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(participants: field("participants"), steps: field("steps"))
        for event in steps.flatMap(\.events) {
            let indices = switch event {
            case .message(let from, let to, _, _, _, _): [from, to]
            case .note(let index, _, _): [index]
            case .marker: [Int]()
            }
            guard indices.allSatisfy(participants.indices.contains) else { throw field.error("参加者の番号が、0〜\(participants.count - 1)の外にあります：\(event)") }
        }
    }
}

extension SequenceDiagram.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), events: field("events"))
        try field.update(&startsNewPage, "startsNewPage")
    }
}

extension SequenceDiagram.Event: SettingValue {
    init(_ field: SettingFields) throws {
        switch try field.first(of: ["message", "note", "marker"]) {
        case "message":
            let ends: (from: Int, to: Int) = try field.pair("message")
            var detail: String?, isLost = false
            try field.update(&detail, "detail")
            try field.update(&isLost, "isLost")
            self = try .message(from: ends.from, to: ends.to, field("text"), detail: detail, tone: field("tone"), isLost: isLost)
        case "note":
            var tone = DiagramTone.note
            try field.update(&tone, "tone")
            self = try .note(at: field("note"), field("text"), tone: tone)
        default:
            self = try .marker(field("marker"))
        }
    }
}
