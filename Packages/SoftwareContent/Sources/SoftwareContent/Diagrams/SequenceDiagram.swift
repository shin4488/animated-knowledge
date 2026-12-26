import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 参加者の間のやり取りを、上から下へ時間順に描く図
struct SequenceDiagram {
    enum Event {
        /// `detail` は矢印の下に書く補足。`isLost` は途中で失われたメッセージ
        case message(from: Int, to: Int, String, detail: String? = nil, tone: DiagramTone, isLost: Bool = false)
        /// 参加者の側で起きたこと
        case note(at: Int, String, tone: DiagramTone = .note)
        /// 区切りの線と、その時点の名前
        case marker(String)

        var height: CGFloat {
            switch self {
            case .message(_, _, _, let detail, _, _): detail == nil ? 36 : 50
            case .note(_, let text, _): text.contains("\n") ? 44 : 30
            case .marker: 24
            }
        }
    }

    struct Step {
        var caption: String
        var events: [Event]
        /// それまでのやり取りを消してから描く
        var startsNewPage = false
        var secondsPerEvent = 0.9
    }

    var participants: [String]
    var steps: [Step]

    static let headerHeight: CGFloat = 34

    func scene(id: String) -> KnowledgeScene {
        let bottoms = steps.indices.map { Self.headerHeight + 6 + (rows(at: $0).last?.maxY ?? 0) }
        return KnowledgeScene(
            id: id,
            height: bottoms.max() ?? 0,
            steps: steps.map { SceneStep($0.caption, motion: Double($0.events.count) * $0.secondsPerEvent) },
            captionPositions: bottoms
        ) { moment in
            SequenceDiagramView(participants: participants, rows: rows(at: moment.step), moment: moment)
        }
    }

    struct Row: Identifiable {
        var id: Int
        var event: Event
        var minY: CGFloat
        var maxY: CGFloat { minY + event.height }
        var step: Int
        /// 段階の中で、この行が動く範囲
        var start: Double
        var end: Double
    }

    /// 指定した段階で表示するやり取り
    func rows(at step: Int) -> [Row] {
        let firstStep = steps[...step].lastIndex(where: \.startsNewPage) ?? 0
        var rows: [Row] = []
        var y: CGFloat = 0
        for index in firstStep ... step {
            let events = steps[index].events
            for (offset, event) in events.enumerated() {
                rows.append(Row(
                    id: rows.count, event: event, minY: y, step: index,
                    start: Double(offset) / Double(events.count), end: Double(offset + 1) / Double(events.count)
                ))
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
                    let progress = moment.progress(of: row.step).part(row.start, row.end)
                    rowView(row.event, progress: progress, width: width)
                        .frame(width: width, height: row.event.height)
                        .opacity(progress > 0 ? 1 : 0)
                        .offset(y: SequenceDiagram.headerHeight + 6 + row.minY)
                }
                ForEach(participants.indices, id: \.self) { index in
                    Text(participants[index])
                        .font(.system(size: 12, weight: .semibold))
                        .multilineTextAlignment(.center)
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

    @ViewBuilder
    private func rowView(_ event: SequenceDiagram.Event, progress: Double, width: CGFloat) -> some View {
        switch event {
        case .message(let from, let to, let label, let detail, let tone, let isLost):
            MessageArrow(
                from: x(from, width), to: x(to, width), label: label, detail: detail,
                color: tone.color, isLost: isLost, progress: progress
            )
        case .note(let index, let text, let tone):
            NoteLayout(lineX: x(index, width)) {
                NoteBox(text: text, color: tone.color)
            }
            .opacity(progress.part(0, 0.4))
        case .marker(let text):
            HStack(spacing: 6) {
                Line().stroke(Color.primary.opacity(0.35), style: StrokeStyle(lineWidth: 1, dash: [3, 3])).frame(height: 1)
                Text(text)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.secondary)
                    .fixedSize()
                    .padding(.horizontal, 3)
                    .background(StageBackground())
            }
            .opacity(progress.part(0, 0.4))
        }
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

    private let lineY: CGFloat = 26

    var body: some View {
        // 矢印の先が届いた後も、止まって見える時間を残す
        let travel = progress.part(0, 0.75)
        let end = isLost ? from + (to - from) * 0.6 : to
        let tip = from + (end - from) * travel
        let direction: CGFloat = to > from ? 1 : -1
        let labelX = (from + end) / 2
        let labelWidth = abs(end - from) - 12
        ZStack(alignment: .topLeading) {
            Path { path in
                path.move(to: CGPoint(x: from, y: lineY))
                path.addLine(to: CGPoint(x: tip, y: lineY))
            }
            .stroke(color, style: StrokeStyle(lineWidth: 2, dash: isLost ? [4, 3] : []))
            if isLost, travel >= 1 {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(DiagramTone.failure.color)
                    .position(x: tip, y: lineY)
            } else {
                Path { path in
                    path.move(to: CGPoint(x: tip, y: lineY))
                    path.addLine(to: CGPoint(x: tip - 8 * direction, y: lineY - 5))
                    path.addLine(to: CGPoint(x: tip - 8 * direction, y: lineY + 5))
                    path.closeSubpath()
                }
                .fill(color)
            }
            text(label, size: 12, weight: .medium, maxWidth: labelWidth).position(x: labelX, y: lineY - 13)
            if let detail {
                text(detail, size: 11, weight: .regular, maxWidth: labelWidth)
                    .foregroundStyle(.secondary)
                    .position(x: labelX, y: lineY + 13)
            }
        }
    }

    private func text(_ value: String, size: CGFloat, weight: Font.Weight, maxWidth: CGFloat) -> some View {
        Text(value)
            .font(.system(size: size, weight: weight, design: .monospaced))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 3)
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
            .background(StageBackground(), in: .rect(cornerRadius: 5))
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
