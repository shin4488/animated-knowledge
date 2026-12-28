import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 1分ごとに届く件数と処理できる件数から、キューで待つ件数の変化を描く図
struct BacklogChart {
    /// 件数が変わらない期間
    struct Phase {
        /// 期間の上に書く、起きていること
        var name: String
        var minutes: Int
        var arrivals: Int
        var capacity: Int
    }

    /// 図の空いたところに書く、変化の意味
    struct Note {
        enum Plot: String, SettingChoice { case flow, waiting }
        var text: String
        var plot: Plot
        /// 文字の中央を置く位置。図の左端と下端を 0、右端と上端を 1 とする
        var x: Double
        var y: Double
        var tone: DiagramTone
    }

    struct Step {
        var caption: String
        /// 描き進める時刻（分）
        var until: Int
        var motion: TimeInterval
        /// 描き進めた後に、1つずつ出す
        var notes: [Note]
    }

    var phases: [Phase]
    /// 横軸に書く時刻（分）
    var ticks: [Int]
    var steps: [Step]

    static let titleHeight: CGFloat = 22
    static let phaseHeight: CGFloat = 17
    static let plotHeight: CGFloat = 84
    static let axisHeight: CGFloat = 20
    static let spacing: CGFloat = 8

    var arrivals: [Int] { phases.flatMap { Array(repeating: $0.arrivals, count: $0.minutes) } }
    var capacity: [Int] { phases.flatMap { Array(repeating: $0.capacity, count: $0.minutes) } }

    /// 各分の終わりに待っている件数
    var waiting: [Int] {
        var count = 0
        return zip(arrivals, capacity).map { arrived, processed in
            count = max(count + arrived - processed, 0)
            return count
        }
    }

    static let waitingLabel = "キューで待つ依頼"

    func arrivalLabel(at minute: Int) -> String { "届く依頼 \(arrivals[minute])件" }

    func capacityLabel(at minute: Int) -> String { "処理できる \(capacity[minute])件" }

    func scene(id: String) -> KnowledgeScene {
        let waiting = waiting
        let sceneSteps = steps.indices.map { index in
            let step = steps[index]
            let names = phaseNames(before: Double(step.until)).dropFirst(index == 0 ? 0 : phaseNames(before: Double(steps[index - 1].until)).count).map(\.text)
            let opening = index == 0 ? ["1分あたり", arrivalLabel(at: 0), capacityLabel(at: 0), Self.waitingLabel] : []
            return SceneStep(step.caption, opening: opening, beats: [
                SceneBeat(
                    motion: step.motion, text: names.joined() + "\(waiting[step.until - 1])件",
                    spokenText: (names + ["\(step.until)分の時点で、\(waiting[step.until - 1])件が待つ"]).joined(separator: "、")
                ),
            ] + step.notes.map { SceneBeat(motion: 0.5, text: $0.text) })
        }
        return KnowledgeScene(
            id: id,
            height: (Self.titleHeight + Self.plotHeight) * 2 + Self.phaseHeight + Self.spacing + Self.axisHeight,
            steps: sceneSteps
        ) { moment in
            let ranges = sceneSteps[moment.step].beatRanges
            BacklogChartView(
                chart: self,
                playhead: playhead(step: moment.step, progress: moment.progress.part(ranges[0])),
                notes: zip(steps[moment.step].notes, ranges.dropFirst()).map { ($0, moment.progress.part($1)) }
            )
        }
    }

    /// 指定した時刻（分）までに始まった期間の名前と、その中央の時刻
    func phaseNames(before time: Double) -> [(minute: Double, text: String)] {
        var start = 0
        return phases.compactMap { phase in
            defer { start += phase.minutes }
            return Double(start) < time ? (Double(start) + Double(phase.minutes) / 2, phase.name) : nil
        }
    }

    /// 現時点で描く時刻（分）
    private func playhead(step: Int, progress: Double) -> Double {
        let start = step == 0 ? 0 : Double(steps[step - 1].until)
        return start + (Double(steps[step].until) - start) * progress
    }
}

private struct BacklogChartView: View {
    let chart: BacklogChart
    let playhead: Double
    let notes: [(note: BacklogChart.Note, progress: Double)]

    var body: some View {
        let arrivals = chart.arrivals, capacity = chart.capacity, waiting = chart.waiting
        let current = min(max(Int(playhead.rounded()) - 1, 0), waiting.count - 1)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                legend(chart.arrivalLabel(at: current), .request)
                legend(chart.capacityLabel(at: current), .response)
                Spacer(minLength: 0)
                Text("1分あたり").font(.system(size: 11)).foregroundStyle(.secondary)
            }
            .frame(height: BacklogChart.titleHeight)
            along(chart.phaseNames(before: playhead), color: .primary)
                .frame(height: BacklogChart.phaseHeight)
            plot(.flow, top: max(arrivals.max() ?? 1, capacity.max() ?? 1)) { index, unit, size in
                let handled = min(arrivals[index], capacity[index])
                bar(index, from: 0, to: handled, unit: unit, size: size, color: DiagramTone.request.color.opacity(0.45))
                // 処理しきれず、下の図に積まれる分
                bar(index, from: handled, to: arrivals[index], unit: unit, size: size, color: DiagramTone.note.color.opacity(0.65))
                // 待っていた依頼に回せる分
                if index > 0, waiting[index - 1] > 0 {
                    bar(index, from: handled, to: capacity[index], unit: unit, size: size, color: DiagramTone.response.color.opacity(0.3))
                }
                Rectangle()
                    .fill(DiagramTone.response.color)
                    .frame(width: size.width, height: 2.5)
                    .offset(x: CGFloat(index) * size.width, y: 1 - CGFloat(capacity[index]) * unit)
            }
            HStack {
                Text(BacklogChart.waitingLabel).font(.system(size: 12, weight: .semibold))
                Spacer()
                Text("\((playhead > 0 ? waiting[current] : 0).formatted())件")
                    .font(.system(size: 13, weight: .semibold).monospacedDigit())
            }
            .foregroundStyle(DiagramTone.note.color)
            .frame(height: BacklogChart.titleHeight)
            .padding(.top, BacklogChart.spacing)
            plot(.waiting, top: waiting.max() ?? 1) { index, unit, size in
                bar(index, from: 0, to: waiting[index], unit: unit, size: size, color: DiagramTone.note.color.opacity(0.45))
            }
            along(chart.ticks.map { (Double($0), "\($0)分") }, color: .secondary)
                .frame(height: BacklogChart.axisHeight)
        }
    }

    private func legend(_ text: String, _ tone: DiagramTone) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .semibold).monospacedDigit())
            .foregroundStyle(tone.color)
    }

    /// 時刻に合わせて横に並べた文字
    private func along(_ items: [(minute: Double, text: String)], color: Color) -> some View {
        GeometryReader { geometry in
            ForEach(items.indices, id: \.self) { index in
                Text(items[index].text)
                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                    .foregroundStyle(color)
                    .fixedSize()
                    .modifier(Centered(
                        x: geometry.size.width * items[index].minute / Double(chart.arrivals.count),
                        y: geometry.size.height / 2, size: geometry.size
                    ))
            }
        }
    }

    /// `unit` は1件あたりの高さ、`size` は1分の幅と図の高さ
    private func plot(_ plot: BacklogChart.Note.Plot, top: Int, @ViewBuilder minute: @escaping (Int, CGFloat, CGSize) -> some View) -> some View {
        GeometryReader { geometry in
            let count = chart.arrivals.count
            let size = CGSize(width: geometry.size.width / CGFloat(count), height: geometry.size.height)
            ZStack(alignment: .bottomLeading) {
                Rectangle().fill(Color.primary.opacity(0.05))
                ForEach(0 ..< count, id: \.self) { index in
                    if Double(index) < playhead {
                        minute(index, size.height / CGFloat(top) * 0.94, size)
                    }
                }
            }
            ForEach(notes.indices, id: \.self) { index in
                let note = notes[index].note
                if note.plot == plot {
                    noteView(note)
                        .opacity(notes[index].progress)
                        .modifier(Centered(
                            x: geometry.size.width * note.x, y: geometry.size.height * (1 - note.y), size: geometry.size
                        ))
                }
            }
        }
        .frame(height: BacklogChart.plotHeight)
    }

    private func noteView(_ note: BacklogChart.Note) -> some View {
        Text(note.text)
            .font(.system(size: 11, weight: .medium))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .noteBackground(note.tone.color)
            .background(StageBackground(), in: .rect(cornerRadius: 8))
            .fixedSize()
    }

    private func bar(_ index: Int, from: Int, to: Int, unit: CGFloat, size: CGSize, color: Color) -> some View {
        Rectangle()
            .fill(color)
            .frame(width: size.width, height: CGFloat(max(to - from, 0)) * unit)
            .offset(x: CGFloat(index) * size.width, y: -CGFloat(from) * unit)
    }
}

/// 中央を指定した位置に合わせる。図の外にはみ出すときだけ、収まる位置までずらす
private struct Centered: ViewModifier {
    let x: CGFloat
    let y: CGFloat
    let size: CGSize

    func body(content: Content) -> some View {
        content
            .alignmentGuide(.leading) { $0.width / 2 - min(max(x, $0.width / 2), size.width - $0.width / 2) }
            .alignmentGuide(.top) { $0.height / 2 - y }
            .frame(width: size.width, height: size.height, alignment: .topLeading)
    }
}

extension BacklogChart: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(phases: field("phases"), ticks: field("ticks"), steps: field.list("steps"))
        try field.check("until", steps.map(\.until), in: 1 ..< arrivals.count + 1)
    }
}

extension BacklogChart.Phase: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(name: field("name"), minutes: field("minutes"), arrivals: field("arrivals"), capacity: field("capacity"))
    }
}

extension BacklogChart.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), until: field("until"), motion: field.motion(), notes: field("notes"))
    }
}

extension BacklogChart.Note: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(text: field("text"), plot: field("plot"), x: field("x"), y: field("y"), tone: field("tone"))
    }
}
