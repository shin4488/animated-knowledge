import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// React DevTools の Profiler と同じ並べ方で、コンポーネントの呼び出しにかかった時間を帯の幅で描く図。
/// 上の段が親で、呼ばれなかったものは灰色にする
struct RenderProfileDiagram {
    struct Bar {
        var name: String
        /// 名前に続けて書く、画面での役割
        var role = ""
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
    }

    struct Latency {
        var name: String
        var value: Double
    }

    struct Step {
        var caption: String
        var record: Int
        /// 選んだ帯の番号。選ぶと、`note` を Profiler が表示する理由として描く
        var selection: Int?
        /// 帯の下に書く、読み取り方や理由。1行ずつ書く
        var note: [String]
        var startsNewPage = false
    }

    var records: [Record]
    var latencyTitle: String
    /// 記録ごとの、文字を打ってから画面に出るまでの時間（ミリ秒）
    var latencies: [Latency]
    var steps: [Step]
    /// 時間の帯の右端
    var maxLatency: Double

    static let titleHeight: CGFloat = 26
    static let barHeight: CGFloat = 28
    static let noteLineHeight: CGFloat = 17
    static let latencyTitleHeight: CGFloat = 24
    static let latencyHeight: CGFloat = 26

    var levels: Int { (records.flatMap(\.bars).map(\.level).max() ?? 0) + 1 }
    var barsHeight: CGFloat { CGFloat(levels) * Self.barHeight }
    var noteHeight: CGFloat { CGFloat(steps.map(\.note.count).max() ?? 0) * Self.noteLineHeight + 12 }

    func scene(id: String) -> KnowledgeScene {
        let sceneSteps = steps.indices.map { index in
            let step = steps[index], record = records[step.record]
            let bars = record.bars.filter { !$0.time.isEmpty }.map { "\($0.name)、\($0.role)、\($0.time)" }
            let latency = latencies[step.record]
            let note = SceneBeat(motion: 0.8, text: step.note.joined(), spokenText: step.note.joined(separator: "、"))
            let beats: [SceneBeat] = isNew(index) ? [
                .init(motion: 1.8, text: record.title, spokenText: ([record.title] + bars).joined(separator: "、")),
                note,
                .init(motion: 1.4, text: latencyTitle, spokenText: "\(latencyTitle)、\(latency.name)は約\(Int(latency.value))ミリ秒"),
            ] : [.init(motion: 0.6, text: "", spokenText: step.selection.map { "\(record.bars[$0].name)を選ぶ" } ?? ""), note]
            return SceneStep(step.caption, beats: beats)
        }
        return KnowledgeScene(
            id: id,
            height: Self.titleHeight + barsHeight + 8 + noteHeight + 6 + Self.latencyTitleHeight + CGFloat(latencies.count) * Self.latencyHeight,
            steps: sceneSteps,
            // 同じ記録を続けて見せる段階では、理由の欄だけが動く
            captionPositions: steps.indices.map { isNew($0) ? .infinity : Self.titleHeight + barsHeight + 8 + noteHeight + 3 }
        ) { moment in
            RenderProfileDiagramView(diagram: self, moment: moment, ranges: sceneSteps[moment.step].beatRanges)
        }
    }

    /// 帯を、はじめから描く段階か
    func isNew(_ step: Int) -> Bool { step == 0 || steps[step].startsNewPage }
}

private struct RenderProfileDiagramView: View {
    let diagram: RenderProfileDiagram
    let moment: SceneMoment
    let ranges: [ClosedRange<Double>]

    private func progress(_ beat: Int) -> Double { moment.progress.part(ranges[beat]) }

    var body: some View {
        let step = diagram.steps[moment.step]
        let record = diagram.records[step.record]
        let isNew = diagram.isNew(moment.step)
        VStack(alignment: .leading, spacing: 0) {
            Text(record.title)
                .font(.system(size: 13, weight: .semibold))
                .frame(height: RenderProfileDiagram.titleHeight)
            bars(record, selection: step.selection, progress: isNew ? progress(0) : 1)
                .padding(.bottom, 8)
            note(step.note, isReason: step.selection != nil)
                .opacity(progress(1))
                .padding(.bottom, 6)
            latencies(until: step.record, progress: isNew ? progress(2) : 1)
        }
        // 直した後の時間が加わっても、上の帯の位置が動かないようにする
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func bars(_ record: RenderProfileDiagram.Record, selection: Int?, progress: Double) -> some View {
        GeometryReader { geometry in
            ForEach(record.bars.indices, id: \.self) { index in
                let bar = record.bars[index]
                barView(bar, isSkipped: record.skipped.contains(index), selection: selection == index ? self.progress(0) : 0)
                    .frame(width: bar.width * geometry.size.width - 2, height: RenderProfileDiagram.barHeight - 3)
                    .opacity(progress.part(Double(bar.level) * 0.33, Double(bar.level) * 0.33 + 0.33))
                    .offset(x: bar.x * geometry.size.width, y: CGFloat(bar.level) * RenderProfileDiagram.barHeight)
            }
        }
        .frame(height: diagram.barsHeight)
    }

    private func barView(_ bar: RenderProfileDiagram.Bar, isSkipped: Bool, selection: Double) -> some View {
        let color = (isSkipped ? DiagramTone.waiting : bar.tone).color
        return HStack(spacing: 6) {
            Text(bar.name).font(.system(size: 11.5, weight: .semibold, design: .monospaced))
            if !bar.role.isEmpty { Text(bar.role).font(.system(size: 11)).foregroundStyle(.secondary) }
            Spacer(minLength: 0)
            if !bar.time.isEmpty { Text(bar.time).font(.system(size: 11.5, weight: .semibold)) }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .foregroundStyle(isSkipped ? .secondary : .primary)
        .background(color.opacity(isSkipped ? 0.15 : 0.35), in: .rect(cornerRadius: 3))
        .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(Color.primary.opacity(selection), lineWidth: 2) }
    }

    /// 帯の読み取り方か、Profiler の右側に出る「Why did this render?」の欄
    private func note(_ lines: [String], isReason: Bool) -> some View {
        let color = isReason ? Color.primary.opacity(0.35) : DiagramTone.note.color.opacity(0.7)
        return VStack(alignment: isReason ? .leading : .center, spacing: 0) {
            ForEach(lines.indices, id: \.self) { index in
                Text(lines[index])
                    .font(.system(size: 11.5, weight: isReason && index == 0 ? .semibold : .medium, design: isReason && index == 1 ? .monospaced : .default))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(height: RenderProfileDiagram.noteLineHeight)
            }
        }
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, minHeight: CGFloat(lines.count) * RenderProfileDiagram.noteLineHeight + 8, alignment: isReason ? .leading : .center)
        .background(isReason ? Color.primary.opacity(0.05) : DiagramTone.note.color.opacity(0.14), in: .rect(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(color, style: .init(lineWidth: 1, dash: isReason ? [] : [3, 2])) }
        .frame(height: diagram.noteHeight, alignment: .top)
    }

    /// 直した後の段階では、直す前と並べて比べる
    private func latencies(until record: Int, progress: Double) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(diagram.latencyTitle)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(height: RenderProfileDiagram.latencyTitleHeight)
            ForEach(diagram.latencies.indices.prefix(record + 1), id: \.self) { index in
                let latency = diagram.latencies[index], grown = index < record ? 1 : progress
                let color = (record > 0 && index == record ? DiagramTone.response : .note).color
                HStack(spacing: 6) {
                    Text(latency.name).font(.system(size: 11.5, weight: .medium)).frame(width: 50, alignment: .leading)
                    GeometryReader { geometry in
                        HStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(color.opacity(0.4))
                                .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(color) }
                                .frame(width: max(geometry.size.width * latency.value / diagram.maxLatency * grown, 1))
                            Text("約\(Int(latency.value))ミリ秒").font(.system(size: 12, weight: .semibold)).fixedSize().opacity(grown >= 1 ? 1 : 0)
                        }
                    }
                    .frame(height: 20)
                }
                .frame(height: RenderProfileDiagram.latencyHeight)
                .opacity(grown > 0 ? 1 : 0)
            }
        }
    }
}

extension RenderProfileDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(records: field("records"), latencyTitle: field("latencyTitle"), latencies: field("latencies"), steps: field.list("steps"), maxLatency: field("maxLatency"))
        try field.check("record", steps.map(\.record), in: 0 ..< min(records.count, latencies.count))
        for step in steps { try field.check("selection", step.selection.map { [$0] } ?? [], in: records[step.record].bars.indices) }
        for record in records { try field.check("skipped", record.skipped, in: record.bars.indices) }
    }
}

extension RenderProfileDiagram.Record: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(title: field("title"), bars: field("bars"))
        try field.update(&skipped, "skipped")
    }
}

extension RenderProfileDiagram.Bar: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(name: field("name"), level: field("level"), x: field("x"), width: field("width"))
        try field.update(&role, "role")
        try field.update(&time, "time")
        try field.update(&tone, "tone")
    }
}

extension RenderProfileDiagram.Latency: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(name: field("name"), value: field("value"))
    }
}

extension RenderProfileDiagram.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), record: field("record"), note: field("note"))
        try field.update(&selection, "selection")
        try field.update(&startsNewPage, "startsNewPage")
    }
}
