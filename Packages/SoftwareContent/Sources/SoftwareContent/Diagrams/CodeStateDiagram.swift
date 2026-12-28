import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// コードを1行ずつ動かしながら、変数・予約した更新・画面などの中身がどう変わるかを、種類ごとの欄に並べて描く図。
/// 新しい中身は、それを作った行か、もとになった欄から運ぶ
struct CodeStateDiagram {
    struct Lane {
        var name: String
        var tone: DiagramTone
        /// 上下の欄の中身を縦にそろえるときの、中身の幅
        var valueWidth: CGFloat?
    }

    struct Note: Equatable {
        var text: String
        var tone: DiagramTone

        init(_ text: String, _ tone: DiagramTone = .note) {
            self.text = text
            self.tone = tone
        }
    }

    /// ある時点の状態
    struct Frame {
        /// 動いている行
        var line: Int?
        /// 欄ごとの中身。`lanes` と同じ順に並べる
        var values: [[String]]
        /// 新しい中身のもとになった欄。省くと、動いている行から運ぶ
        var source: Int?
        /// 動いている行の右に書く、その行がすること
        var lineNote: Note?
        /// 中身の右に書く、その意味や理由。欄の番号ごとに書く
        var laneNotes: [Int: Note] = [:]
        /// 図の下に書く結果。省くと、前の結果を残す
        var result: Note?
    }

    struct Step {
        var caption: String
        /// 図の上に書く、今の場面。省くと、前の場面が続く
        var title: String?
        /// 指定すると、コードを入れ替え、欄を空にしてから始める
        var code: [String]?
        var frames: [Frame]
    }

    var lanes: [Lane]
    var steps: [Step]

    static let titleHeight: CGFloat = 24
    static let lineHeight: CGFloat = 19
    static let codePadding: CGFloat = 6
    static let laneHeight: CGFloat = 32
    static let spacing: CGFloat = 12
    static let resultHeight: CGFloat = 26

    var codeHeight: CGFloat {
        CGFloat(steps.compactMap { $0.code?.count }.max() ?? 0) * Self.lineHeight + Self.codePadding * 2
    }
    var lanesY: CGFloat { Self.titleHeight + codeHeight + Self.spacing }
    var resultY: CGFloat { lanesY + CGFloat(lanes.count) * Self.laneHeight + 6 }
    private var hasResult: Bool { steps.flatMap(\.frames).contains { $0.result != nil } }

    func scene(id: String) -> KnowledgeScene {
        let sceneSteps = steps.indices.map { index in
            let step = steps[index]
            var opening = [step.title ?? ""] + (step.code ?? [])
            if index == 0 { opening += lanes.map(\.name) }
            return SceneStep(step.caption, opening: opening, beats: step.frames.indices.map { beat(step: index, frame: $0) })
        }
        return KnowledgeScene(
            id: id,
            height: hasResult ? resultY + Self.resultHeight : resultY - 6,
            steps: sceneSteps
        ) { moment in
            CodeStateDiagramView(diagram: self, transition: transition(at: moment, ranges: sceneSteps[moment.step].beatRanges))
        }
    }

    /// 直前の状態から現在の状態へ移る途中の様子
    struct Transition {
        var title: String
        var code: [String]
        var previous: Frame
        var current: Frame
        var previousResult: Note?
        var progress: Double
    }

    private func transition(at moment: SceneMoment, ranges: [ClosedRange<Double>]) -> Transition {
        let frame = ranges.lastIndex { $0.lowerBound <= moment.progress } ?? 0
        return transition(step: moment.step, frame: frame, progress: moment.progress.part(ranges[frame]))
    }

    private func transition(step: Int, frame: Int, progress: Double) -> Transition {
        let firstStep = steps[...step].lastIndex { $0.code != nil } ?? 0
        let earlier = steps[firstStep ..< step].flatMap(\.frames) + steps[step].frames[..<frame]
        return Transition(
            title: steps[...step].last { $0.title != nil }?.title ?? "",
            code: steps[firstStep].code ?? [],
            previous: earlier.last ?? Frame(values: lanes.map { _ in [] }),
            current: steps[step].frames[frame],
            previousResult: earlier.last { $0.result != nil }?.result,
            progress: progress
        )
    }

    /// 1つの状態へ移る動きと、そこで新しく読む文字
    private func beat(step: Int, frame: Int) -> SceneBeat {
        let change = transition(step: step, frame: frame, progress: 1)
        let lineNote = change.previous.lineNote == change.current.lineNote ? nil : change.current.lineNote?.text
        let values = lanes.indices.flatMap { lane in
            let kept = Self.keptCount(from: change.previous.values[lane], to: change.current.values[lane])
            return change.current.values[lane].dropFirst(kept).map { (lane: lanes[lane].name, value: $0) }
        }
        let notes = change.current.laneNotes.sorted { $0.key < $1.key }
            .filter { change.previous.laneNotes[$0.key] != $0.value }.map(\.value.text)
        func joined(_ values: [String], separator: String) -> String {
            ([lineNote].compactMap(\.self) + values + notes + [change.current.result?.text].compactMap(\.self)).joined(separator: separator)
        }
        return SceneBeat(
            motion: 1.6, text: joined(values.map(\.value), separator: ""),
            spokenText: joined(values.map { "\($0.lane)：\($0.value)" }, separator: "、")
        )
    }

    /// 前と同じ中身はそのまま残し、変わったところから後ろだけを入れ替える
    static func keptCount(from previous: [String], to current: [String]) -> Int {
        zip(previous, current).prefix { $0 == $1 }.count
    }
}

private struct CodeStateDiagramView: View {
    let diagram: CodeStateDiagram
    let transition: CodeStateDiagram.Transition

    private var previous: CodeStateDiagram.Frame { transition.previous }
    private var current: CodeStateDiagram.Frame { transition.current }
    /// 行の色、行の意味、中身の移動、中身の意味、結果の順に動かす
    private var lineProgress: Double { transition.progress.part(0, 0.25) }
    private var lineNoteProgress: Double { transition.progress.part(0.2, 0.35) }
    private var travel: Double { transition.progress.part(0.3, 0.75) }
    private var laneNoteProgress: Double { transition.progress.part(0.75, 0.9) }
    private var resultProgress: Double { transition.progress.part(0.85, 1) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Text(transition.title)
                .font(.system(size: 12.5, weight: .semibold))
                .frame(height: CodeStateDiagram.titleHeight, alignment: .top)
            code.offset(y: CodeStateDiagram.titleHeight)
            ForEach(diagram.lanes.indices, id: \.self) { index in
                lane(index).offset(y: diagram.lanesY + CGFloat(index) * CodeStateDiagram.laneHeight)
            }
            ForEach(diagram.lanes.indices, id: \.self) { index in
                values(index).offset(y: diagram.lanesY + CGFloat(index) * CodeStateDiagram.laneHeight)
            }
            result.offset(y: diagram.resultY)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }

    private var code: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(transition.code.indices, id: \.self) { index in
                let before = previous.line == index ? 1 - lineProgress : 0
                let after = current.line == index ? lineProgress : 0
                HStack(spacing: 6) {
                    Text(transition.code[index])
                        .font(.system(size: 11.5, design: .monospaced))
                        .fixedSize()
                    Spacer(minLength: 0)
                    if let note = current.lineNote, current.line == index {
                        noteBubble(note).opacity(previous.lineNote == note && previous.line == index ? 1 : lineNoteProgress)
                    }
                }
                .padding(.leading, 8)
                .padding(.trailing, 4)
                .frame(maxWidth: .infinity, minHeight: CodeStateDiagram.lineHeight, maxHeight: CodeStateDiagram.lineHeight)
                .background(DiagramTone.request.color.opacity(0.28 * min(before + after, 1)))
            }
        }
        .padding(.vertical, CodeStateDiagram.codePadding)
        .frame(maxWidth: .infinity, minHeight: diagram.codeHeight, alignment: .topLeading)
        .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 8))
    }

    private static let nameWidth: CGFloat = 84

    private func lane(_ index: Int) -> some View {
        HStack(spacing: 6) {
            Text(diagram.lanes[index].name)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: Self.nameWidth, alignment: .leading)
            RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.05)).frame(height: 28)
        }
        .frame(height: CodeStateDiagram.laneHeight)
    }

    private func values(_ index: Int) -> some View {
        let kept = CodeStateDiagram.keptCount(from: previous.values[index], to: current.values[index])
        let removed = previous.values[index].dropFirst(kept)
        // 消える中身がまだ見えている間は、前の並びのまま描く
        let isRemoving = !removed.isEmpty && travel < 0.3
        let shown = isRemoving ? previous.values[index] : current.values[index]
        let color = diagram.lanes[index].tone.color, width = diagram.lanes[index].valueWidth
        let note = current.laneNotes[index]
        return HStack(spacing: 4) {
            ForEach(shown.indices, id: \.self) { position in
                let isNew = !isRemoving && position >= kept
                let progress = travel.part(removed.isEmpty ? 0 : 0.3, 1)
                Text(shown[position])
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .fixedSize()
                    .padding(.horizontal, width == nil ? 7 : 0)
                    .frame(width: width, height: 22)
                    .background(color.opacity(0.25), in: .rect(cornerRadius: 5))
                    .background(StageBackground(), in: .rect(cornerRadius: 5))
                    .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(color) }
                    .opacity(position < kept ? 1 : isRemoving ? 1 - travel.part(0, 0.3) : progress.part(0, 0.2))
                    .offset(y: isNew ? sourceDistance(to: index) * (1 - progress) : 0)
            }
            if let note {
                noteBubble(note).opacity(previous.laneNotes[index] == note && !isRemoving ? 1 : laneNoteProgress)
            }
        }
        .padding(.leading, Self.nameWidth + 10)
        .frame(height: CodeStateDiagram.laneHeight)
    }

    /// 欄から、中身を運び始める場所までの距離
    private func sourceDistance(to lane: Int) -> CGFloat {
        if let source = current.source { return CGFloat(source - lane) * CodeStateDiagram.laneHeight }
        guard let line = current.line else { return 0 }
        let lineY = CodeStateDiagram.titleHeight + CodeStateDiagram.codePadding + (CGFloat(line) + 0.5) * CodeStateDiagram.lineHeight
        return lineY - diagram.lanesY - (CGFloat(lane) + 0.5) * CodeStateDiagram.laneHeight
    }

    @ViewBuilder
    private var result: some View {
        if let note = current.result ?? transition.previousResult {
            Text(note.text)
                .font(.system(size: 11.5, weight: .medium))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, minHeight: CodeStateDiagram.resultHeight)
                .noteBackground(note.tone.color)
                .opacity(note == transition.previousResult ? 1 : resultProgress)
        }
    }

    private func noteBubble(_ note: CodeStateDiagram.Note) -> some View {
        Text(note.text)
            .font(.system(size: 10.5, weight: .medium))
            .fixedSize()
            .padding(.horizontal, 5)
            .frame(height: 17)
            .noteBackground(note.tone.color, cornerRadius: 6)
            .background(StageBackground(), in: .rect(cornerRadius: 6))
    }
}

extension CodeStateDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(lanes: field.list("lanes"), steps: field.list("steps"))
        var code: [String] = []
        for step in steps {
            code = step.code ?? code
            for frame in step.frames {
                try field.check("values", frame.values, matches: "lanes", lanes)
                try field.check("line", frame.line.map { [$0] } ?? [], in: code.indices)
                try field.check("source と laneNotes", (frame.source.map { [$0] } ?? []) + frame.laneNotes.keys, in: lanes.indices)
            }
        }
    }
}

extension CodeStateDiagram.Lane: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(name: field("name"), tone: field("tone"))
        try field.update(&valueWidth, "valueWidth")
    }
}

extension CodeStateDiagram.Note: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(field("text"))
        try field.update(&tone, "tone")
    }
}

extension CodeStateDiagram.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), frames: field.list("frames"))
        try field.update(&title, "title")
        try field.update(&code, "code")
    }
}

extension CodeStateDiagram.Frame: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(values: field("values"))
        try field.update(&line, "line")
        try field.update(&source, "source")
        try field.update(&lineNote, "lineNote")
        try field.update(&laneNotes, "laneNotes")
        try field.update(&result, "result")
    }
}
