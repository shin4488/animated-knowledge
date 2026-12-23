import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// コードを1行ずつ実行し、処理が「実行中」の欄と待ち行列の間を移る様子を描く図
struct EventLoopDiagram {
    /// ある時点の状態。前の状態との違いを、処理の移動や出現として描く
    struct Frame {
        /// 実行している行
        var line: Int?
        /// 欄ごとの処理。待ち行列では、先に取り出されるものを先に並べる。同じ名前は、同じ処理として動かす
        var lanes: [[String]]
        /// この状態で新しく出力した文字
        var output: String?
    }

    struct Step {
        var caption: String
        var frames: [Frame]
    }

    var code: [String]
    /// 欄の名前。最初の欄を「実行中」として扱う
    var laneNames: [String]
    var steps: [Step]

    static let lineHeight: CGFloat = 19
    static let codePadding: CGFloat = 6
    static let laneTitleHeight: CGFloat = 22
    static let chipHeight: CGFloat = 24
    static let chipSpacing: CGFloat = 4
    static let outputHeight: CGFloat = 26
    static let spacing: CGFloat = 12
    static let secondsPerFrame = 1.1

    var codeHeight: CGFloat { CGFloat(code.count) * Self.lineHeight + Self.codePadding * 2 }
    var laneHeight: CGFloat {
        let count = steps.flatMap(\.frames).flatMap(\.lanes).map(\.count).max() ?? 1
        return CGFloat(count) * (Self.chipHeight + Self.chipSpacing) + Self.chipSpacing
    }

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: codeHeight + Self.spacing + Self.laneTitleHeight + laneHeight + Self.spacing + Self.outputHeight,
            steps: steps.map { SceneStep($0.caption, motion: Double($0.frames.count) * Self.secondsPerFrame) }
        ) { moment in
            EventLoopDiagramView(diagram: self, moment: moment)
        }
    }

    /// 直前の状態から現在の状態へ移る途中の様子
    struct Transition {
        var previous: Frame
        var current: Frame
        var progress: Double
        var pastOutputs: [String]
    }

    func transition(at moment: SceneMoment) -> Transition {
        let past = steps[..<moment.step].flatMap(\.frames)
        let frames = steps[moment.step].frames
        let position = moment.progress * Double(frames.count)
        let index = min(Int(position), frames.count - 1)
        let earlier = past + frames[..<index]
        return Transition(
            previous: earlier.last ?? Frame(lanes: laneNames.map { _ in [] }),
            current: frames[index],
            progress: position - Double(index),
            pastOutputs: earlier.compactMap(\.output)
        )
    }
}

private struct EventLoopDiagramView: View {
    let diagram: EventLoopDiagram
    let moment: SceneMoment

    private struct Chip: Identifiable {
        var id: String
        var origin: CGPoint
        var isRunning: Bool
        var opacity: Double
    }

    var body: some View {
        let state = diagram.transition(at: moment)
        let travel = state.progress.part(0, 0.5)
        VStack(alignment: .leading, spacing: EventLoopDiagram.spacing) {
            code(state, travel: travel)
            lanes(state, travel: travel)
            output(state)
        }
    }

    private func code(_ state: EventLoopDiagram.Transition, travel: Double) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(diagram.code.indices, id: \.self) { index in
                let before = state.previous.line == index ? 1 - travel : 0
                let after = state.current.line == index ? travel : 0
                Text(diagram.code[index])
                    .font(.system(size: 11.5, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, minHeight: EventLoopDiagram.lineHeight, maxHeight: EventLoopDiagram.lineHeight, alignment: .leading)
                    .background(DiagramTone.request.color.opacity(0.28 * min(before + after, 1)))
            }
        }
        .padding(.vertical, EventLoopDiagram.codePadding)
        .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 8))
    }

    private func lanes(_ state: EventLoopDiagram.Transition, travel: Double) -> some View {
        GeometryReader { geometry in
            let spacing: CGFloat = 8
            let width = (geometry.size.width - spacing * CGFloat(diagram.laneNames.count - 1)) / CGFloat(diagram.laneNames.count)
            let chips = chips(from: state.previous, to: state.current, travel: travel, laneWidth: width, spacing: spacing)
            ZStack(alignment: .topLeading) {
                ForEach(diagram.laneNames.indices, id: \.self) { index in
                    VStack(spacing: 0) {
                        Text(diagram.laneNames[index])
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(height: EventLoopDiagram.laneTitleHeight)
                        RoundedRectangle(cornerRadius: 7)
                            .strokeBorder(Color.primary.opacity(0.25))
                            .frame(height: diagram.laneHeight)
                    }
                    .frame(width: width)
                    .offset(x: CGFloat(index) * (width + spacing))
                }
                ForEach(chips) { chip in
                    let color = (chip.isRunning ? DiagramTone.request : .waiting).color
                    Text(chip.id)
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 3)
                        .frame(width: width - EventLoopDiagram.chipSpacing * 2, height: EventLoopDiagram.chipHeight)
                        .background(color.opacity(0.25), in: .rect(cornerRadius: 5))
                        .background(StageBackground(), in: .rect(cornerRadius: 5))
                        .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(color) }
                        .opacity(chip.opacity)
                        .offset(x: chip.origin.x, y: chip.origin.y)
                }
            }
        }
        .frame(height: EventLoopDiagram.laneTitleHeight + diagram.laneHeight)
    }

    private func chips(
        from previous: EventLoopDiagram.Frame, to current: EventLoopDiagram.Frame,
        travel: Double, laneWidth: CGFloat, spacing: CGFloat
    ) -> [Chip] {
        func places(_ frame: EventLoopDiagram.Frame) -> [String: (lane: Int, origin: CGPoint)] {
            var result: [String: (lane: Int, origin: CGPoint)] = [:]
            for (lane, names) in frame.lanes.enumerated() {
                for (row, name) in names.enumerated() {
                    result[name] = (lane, CGPoint(
                        x: CGFloat(lane) * (laneWidth + spacing) + EventLoopDiagram.chipSpacing,
                        y: EventLoopDiagram.laneTitleHeight + EventLoopDiagram.chipSpacing
                            + CGFloat(row) * (EventLoopDiagram.chipHeight + EventLoopDiagram.chipSpacing)
                    ))
                }
            }
            return result
        }
        let before = places(previous), after = places(current)
        return Set(before.keys).union(after.keys).sorted().compactMap { name in
            switch (before[name], after[name]) {
            case (let start?, let end?):
                let origin = CGPoint(
                    x: start.origin.x + (end.origin.x - start.origin.x) * travel,
                    y: start.origin.y + (end.origin.y - start.origin.y) * travel
                )
                return Chip(id: name, origin: origin, isRunning: (travel < 0.5 ? start : end).lane == 0, opacity: 1)
            case (let start?, nil):
                // 入れ替わる処理と重ならないよう、先に消す
                return Chip(id: name, origin: start.origin, isRunning: start.lane == 0, opacity: 1 - travel.part(0, 0.4))
            case (nil, let end?):
                return Chip(id: name, origin: end.origin, isRunning: end.lane == 0, opacity: travel.part(0.4, 1))
            case (nil, nil):
                return nil
            }
        }
    }

    private func output(_ state: EventLoopDiagram.Transition) -> some View {
        HStack(spacing: 6) {
            Text("出力")
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.secondary)
            ForEach(Array(state.pastOutputs.enumerated()), id: \.offset) { _, text in outputChip(text) }
            if let text = state.current.output { outputChip(text).opacity(state.progress.part(0.5, 0.8)) }
        }
        .frame(height: EventLoopDiagram.outputHeight)
    }

    private func outputChip(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold, design: .monospaced))
            .frame(width: 28, height: 22)
            .background(DiagramTone.response.color.opacity(0.25), in: .rect(cornerRadius: 5))
            .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(DiagramTone.response.color) }
    }
}
