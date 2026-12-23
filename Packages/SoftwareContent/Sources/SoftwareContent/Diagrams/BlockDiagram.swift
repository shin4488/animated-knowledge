import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// テーブルの行、インデックスのノード、サーバーなどを四角で並べ、処理が進む順に色と矢印を付ける図
struct BlockDiagram {
    struct Block {
        enum Style { case box, label }
        var id: String
        /// 空のときは表示しない。後の段階で文字が入ると現れる
        var text: String
        /// 左端の位置と幅。図の幅を 1 とする
        var x: Double
        var width: Double
        /// 上端の位置
        var y: CGFloat
        var style = Style.box
    }

    enum Event {
        case mark([String], DiagramTone)
        /// `isBlocked` は、途中で止まって届かないことを示す
        case link(from: String, to: String, DiagramTone, isBlocked: Bool = false)
        case text(String, String)
    }

    struct Step {
        var caption: String
        var events: [Event]
        /// それまでの色・矢印・文字の変更を消してから始める。先頭に並べた文字の変更は、はじめから表示しておく
        var startsNewPage = false
        var secondsPerEvent = 0.7

        fileprivate var initialTexts: ArraySlice<Event> {
            startsNewPage ? events.prefix { if case .text = $0 { true } else { false } } : []
        }

        fileprivate var timedEvents: ArraySlice<Event> { events.dropFirst(initialTexts.count) }
    }

    var blocks: [Block]
    /// はじめから引いておく線。索引の親子関係など
    var lines: [(from: String, to: String)] = []
    var steps: [Step]

    static let blockHeight: CGFloat = 26

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: (blocks.map(\.y).max() ?? 0) + Self.blockHeight,
            steps: steps.map { SceneStep($0.caption, motion: max(Double($0.timedEvents.count) * $0.secondsPerEvent, 0.8)) }
        ) { moment in
            BlockDiagramView(diagram: self, moment: moment)
        }
    }

    /// 表示中のページで始まった動きと、それぞれの進み具合
    func startedEvents(at moment: SceneMoment) -> [(event: Event, progress: Double)] {
        let firstStep = steps[...moment.step].lastIndex(where: \.startsNewPage) ?? 0
        return (firstStep ... moment.step).flatMap { index in
            let events = steps[index].timedEvents
            return steps[index].initialTexts.map { ($0, 1) } + events.enumerated().compactMap { offset, event in
                let progress = moment.progress(of: index)
                    .part(Double(offset) / Double(events.count), Double(offset + 1) / Double(events.count))
                return progress > 0 ? (event, progress) : nil
            }
        }
    }
}

private struct BlockDiagramView: View {
    let diagram: BlockDiagram
    let moment: SceneMoment

    var body: some View {
        let events = diagram.startedEvents(at: moment)
        GeometryReader { geometry in
            let frames = Dictionary(uniqueKeysWithValues: diagram.blocks.map { ($0.id, frame(of: $0, width: geometry.size.width)) })
            ZStack(alignment: .topLeading) {
                ForEach(diagram.lines.indices, id: \.self) { index in
                    let ends = Self.ends(from: frames[diagram.lines[index].from]!, to: frames[diagram.lines[index].to]!)
                    Path { path in
                        path.move(to: ends.start)
                        path.addLine(to: ends.end)
                    }
                    .stroke(Color.primary.opacity(0.25), lineWidth: 1)
                }
                ForEach(diagram.blocks, id: \.id) { block in
                    blockView(block, events: events)
                        .frame(width: frames[block.id]!.width, height: frames[block.id]!.height)
                        .offset(x: frames[block.id]!.minX, y: frames[block.id]!.minY)
                }
                ForEach(events.indices, id: \.self) { index in
                    if case .link(let from, let to, let tone, let isBlocked) = events[index].event {
                        let ends = Self.ends(from: frames[from]!, to: frames[to]!)
                        BlockArrow(
                            start: ends.start, end: ends.end, color: tone.color,
                            isBlocked: isBlocked, progress: events[index].progress
                        )
                    }
                }
            }
        }
    }

    private func frame(of block: BlockDiagram.Block, width: CGFloat) -> CGRect {
        CGRect(x: block.x * width, y: block.y, width: block.width * width, height: BlockDiagram.blockHeight)
    }

    @ViewBuilder
    private func blockView(_ block: BlockDiagram.Block, events: [(event: BlockDiagram.Event, progress: Double)]) -> some View {
        let text = events.reduce(block.text) { current, item in
            if case .text(block.id, let text) = item.event { text } else { current }
        }
        let mark = events.reduce((color: Color.clear, progress: 0.0)) { current, item in
            if case .mark(let ids, let tone) = item.event, ids.contains(block.id) {
                (tone.color, item.progress.part(0, 0.4))
            } else {
                current
            }
        }
        if !text.isEmpty {
            switch block.style {
            case .box:
                label(text)
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .background(mark.color.opacity(0.28 * mark.progress), in: .rect(cornerRadius: 5))
                    .background(Color.primary.opacity(0.07), in: .rect(cornerRadius: 5))
                    .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(mark.color.opacity(mark.progress), lineWidth: 1.5) }
            case .label:
                label(text)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(mark.progress > 0 ? AnyShapeStyle(mark.color) : AnyShapeStyle(.secondary))
            }
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// 横に離れていれば向かい合う辺の中央どうし、そうでなければ中心を結ぶ線のうち四角の外側にある部分の両端
    private static func ends(from: CGRect, to: CGRect) -> (start: CGPoint, end: CGPoint) {
        if to.minX > from.maxX {
            return (CGPoint(x: from.maxX + 1, y: from.midY), CGPoint(x: to.minX - 1, y: to.midY))
        }
        return (edge(of: from, toward: to), edge(of: to, toward: from))
    }

    private static func edge(of rect: CGRect, toward other: CGRect) -> CGPoint {
        let dx = other.midX - rect.midX, dy = other.midY - rect.midY
        let scale = min(
            dx == 0 ? .infinity : (rect.width / 2 + 1) / abs(dx),
            dy == 0 ? .infinity : (rect.height / 2 + 1) / abs(dy)
        )
        return CGPoint(x: rect.midX + dx * scale, y: rect.midY + dy * scale)
    }
}

private struct BlockArrow: View {
    let start: CGPoint
    let end: CGPoint
    let color: Color
    let isBlocked: Bool
    let progress: Double

    var body: some View {
        let travel = progress.part(0, 0.75) * (isBlocked ? 0.55 : 1)
        let tip = CGPoint(x: start.x + (end.x - start.x) * travel, y: start.y + (end.y - start.y) * travel)
        let length = max(hypot(end.x - start.x, end.y - start.y), 1)
        let unit = CGVector(dx: (end.x - start.x) / length, dy: (end.y - start.y) / length)
        ZStack(alignment: .topLeading) {
            Path { path in
                path.move(to: start)
                path.addLine(to: tip)
            }
            .stroke(color, style: StrokeStyle(lineWidth: 2, dash: isBlocked ? [4, 3] : []))
            if isBlocked, progress >= 0.75 {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(DiagramTone.failure.color)
                    .position(tip)
            } else {
                Path { path in
                    path.move(to: tip)
                    path.addLine(to: CGPoint(x: tip.x - unit.dx * 7 - unit.dy * 4, y: tip.y - unit.dy * 7 + unit.dx * 4))
                    path.addLine(to: CGPoint(x: tip.x - unit.dx * 7 + unit.dy * 4, y: tip.y - unit.dy * 7 - unit.dx * 4))
                    path.closeSubpath()
                }
                .fill(color)
            }
        }
    }
}
