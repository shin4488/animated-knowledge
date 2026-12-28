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
        /// 今していることと、その理由。`\n` で2行にできる
        var note: String
        var tone = DiagramTone.request
    }

    struct Step {
        var caption: String
        var frames: [Frame]
    }

    var code: [String]
    /// 欄の名前。2行目に役割を書く。最初の欄を「実行中」として扱う
    var laneNames: [String]
    var steps: [Step]

    static let lineHeight: CGFloat = 19
    static let codePadding: CGFloat = 6
    static let noteHeight: CGFloat = 38
    static let laneTitleHeight: CGFloat = 34
    static let chipHeight: CGFloat = 24
    static let chipSpacing: CGFloat = 4
    static let outputHeight: CGFloat = 26
    static let spacing: CGFloat = 8

    var codeHeight: CGFloat { CGFloat(code.count) * Self.lineHeight + Self.codePadding * 2 }
    var laneHeight: CGFloat {
        let count = steps.flatMap(\.frames).flatMap(\.lanes).map(\.count).max() ?? 1
        return CGFloat(count) * (Self.chipHeight + Self.chipSpacing) + Self.chipSpacing
    }

    func scene(id: String) -> KnowledgeScene {
        let sceneSteps = steps.indices.map { index in
            SceneStep(steps[index].caption, opening: index == 0 ? code + laneNames : [], beats: steps[index].frames.map { frame in
                let output = frame.output.map { "出力：\($0)" } ?? ""
                return SceneBeat(motion: 1.4, text: frame.note + output, spokenText: [frame.note, output].filter { !$0.isEmpty }.joined(separator: "、"))
            })
        }
        return KnowledgeScene(
            id: id,
            height: codeHeight + Self.noteHeight + Self.laneTitleHeight + laneHeight + Self.outputHeight + Self.spacing * 3,
            steps: sceneSteps
        ) { moment in
            EventLoopDiagramView(diagram: self, state: transition(at: moment, ranges: sceneSteps[moment.step].beatRanges))
        }
    }

    /// 直前の状態から現在の状態へ移る途中の様子
    struct Transition {
        var previous: Frame?
        var current: Frame
        var progress: Double
        var pastOutputs: [String]
    }

    private func transition(at moment: SceneMoment, ranges: [ClosedRange<Double>]) -> Transition {
        let frames = steps[moment.step].frames
        let index = ranges.lastIndex { $0.lowerBound <= moment.progress } ?? 0
        let earlier = steps[..<moment.step].flatMap(\.frames) + frames[..<index]
        return Transition(
            previous: earlier.last,
            current: frames[index],
            progress: moment.progress.part(ranges[index]),
            pastOutputs: earlier.compactMap(\.output)
        )
    }
}

private struct EventLoopDiagramView: View {
    let diagram: EventLoopDiagram
    let state: EventLoopDiagram.Transition

    private struct Chip: Identifiable {
        var id: String
        var origin: CGPoint
        var isRunning: Bool
        var opacity: Double
    }

    private var previousLanes: [[String]] { state.previous?.lanes ?? diagram.laneNames.map { _ in [] } }

    var body: some View {
        VStack(alignment: .leading, spacing: EventLoopDiagram.spacing) {
            code(travel: state.progress.part(0, 0.3))
            note
            lanes(travel: state.progress.part(0.25, 0.8))
            output
        }
    }

    private func code(travel: Double) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(diagram.code.indices, id: \.self) { index in
                let before = state.previous?.line == index ? 1 - travel : 0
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

    /// 今していること。コードと欄の間に置き、どちらを見ていても目に入るようにする
    private var note: some View {
        let isLeaving = state.progress < 0.15
        let frame = isLeaving ? state.previous : state.current
        let color = (frame?.tone ?? .request).color
        return Text(frame?.note ?? "")
            .font(.system(size: 11.5, weight: .medium))
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: EventLoopDiagram.noteHeight)
            .noteBackground(color)
            .opacity(frame == nil ? 0 : isLeaving ? 1 - state.progress.part(0, 0.15) : state.progress.part(0.15, 0.3))
    }

    private func lanes(travel: Double) -> some View {
        GeometryReader { geometry in
            let spacing: CGFloat = 8
            let width = (geometry.size.width - spacing * CGFloat(diagram.laneNames.count - 1)) / CGFloat(diagram.laneNames.count)
            ZStack(alignment: .topLeading) {
                ForEach(diagram.laneNames.indices, id: \.self) { index in
                    VStack(spacing: 0) {
                        laneName(diagram.laneNames[index].components(separatedBy: "\n"))
                            .frame(height: EventLoopDiagram.laneTitleHeight)
                        RoundedRectangle(cornerRadius: 7)
                            .strokeBorder(Color.primary.opacity(0.25))
                            .frame(height: diagram.laneHeight)
                    }
                    .frame(width: width)
                    .offset(x: CGFloat(index) * (width + spacing))
                }
                ForEach(chips(travel: travel, laneWidth: width, spacing: spacing)) { chip in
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

    private func laneName(_ lines: [String]) -> some View {
        VStack(spacing: 0) {
            Text(lines[0]).font(.system(size: 11.5, weight: .semibold))
            ForEach(lines.dropFirst(), id: \.self) { Text($0).font(.system(size: 10.5)).foregroundStyle(.secondary) }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }

    private func chips(travel: Double, laneWidth: CGFloat, spacing: CGFloat) -> [Chip] {
        func origin(lane: Int, row: Int) -> CGPoint {
            CGPoint(
                x: CGFloat(lane) * (laneWidth + spacing) + EventLoopDiagram.chipSpacing,
                y: EventLoopDiagram.laneTitleHeight + EventLoopDiagram.chipSpacing
                    + CGFloat(row) * (EventLoopDiagram.chipHeight + EventLoopDiagram.chipSpacing)
            )
        }
        func places(_ lanes: [[String]]) -> [String: (lane: Int, origin: CGPoint)] {
            var result: [String: (lane: Int, origin: CGPoint)] = [:]
            for (lane, names) in lanes.enumerated() {
                for (row, name) in names.enumerated() { result[name] = (lane, origin(lane: lane, row: row)) }
            }
            return result
        }
        let before = places(previousLanes), after = places(state.current.lanes)
        let isRunning = previousLanes[0].isEmpty == false
        return Set(before.keys).union(after.keys).sorted().compactMap { name in
            switch (before[name], after[name]) {
            case (let start?, let end?):
                return Chip(id: name, origin: point(from: start.origin, to: end.origin, travel), isRunning: (travel < 0.5 ? start : end).lane == 0, opacity: 1)
            case (let start?, nil):
                // 入れ替わる処理と重ならないよう、先に消す
                return Chip(id: name, origin: start.origin, isRunning: start.lane == 0, opacity: 1 - travel.part(0, 0.4))
            case (nil, let end?) where end.lane != 0 && isRunning:
                // 待ち行列へは、実行中の処理から追加する
                return Chip(id: name, origin: point(from: origin(lane: 0, row: 0), to: end.origin, travel), isRunning: false, opacity: travel.part(0, 0.2))
            case (nil, let end?):
                return Chip(id: name, origin: end.origin, isRunning: end.lane == 0, opacity: travel.part(0.4, 1))
            case (nil, nil):
                return nil
            }
        }
    }

    private func point(from start: CGPoint, to end: CGPoint, _ travel: Double) -> CGPoint {
        CGPoint(x: start.x + (end.x - start.x) * travel, y: start.y + (end.y - start.y) * travel)
    }

    private var output: some View {
        HStack(spacing: 6) {
            Text("出力")
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.secondary)
            ForEach(Array(state.pastOutputs.enumerated()), id: \.offset) { _, text in outputChip(text) }
            if let text = state.current.output { outputChip(text).opacity(state.progress.part(0.8, 1)) }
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

extension EventLoopDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(code: field("code"), laneNames: field("laneNames"), steps: field.list("steps"))
        for frame in steps.flatMap(\.frames) {
            try field.check("lanes", frame.lanes, matches: "laneNames", laneNames)
            try field.check("line", frame.line.map { [$0] } ?? [], in: code.indices)
        }
    }
}

extension EventLoopDiagram.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), frames: field.list("frames"))
    }
}

extension EventLoopDiagram.Frame: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(lanes: field("lanes"), note: field("note"))
        try field.update(&line, "line")
        try field.update(&output, "output")
        try field.update(&tone, "tone")
    }
}
