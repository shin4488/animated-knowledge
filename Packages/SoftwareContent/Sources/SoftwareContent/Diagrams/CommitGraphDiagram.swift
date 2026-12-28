import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// コミットを丸、親への参照を矢印、ブランチなどの名前を札で描き、履歴と名前の動きを示す図
struct CommitGraphDiagram {
    struct Commit {
        var id: String
        var text: String
        /// 中心の位置。横は図の幅を 1 とする
        var x: Double
        var y: CGFloat
        var parents: [String] = []
    }

    /// コミットを指す名前
    struct Ref {
        var id: String
        var text: String
        var isAbove = true
        /// 今いる場所を示す HEAD。ブランチを指すと、その札に付いて動く
        var isHead = false
    }

    /// 図の中に書く文字
    struct Label {
        /// `command` は、1行目に実行するコマンド、2行目にその意味を書く。`note` は、起きたことの理由や結果を書く吹き出し
        enum Style: String, SettingChoice { case text, command, note }
        var id: String
        /// 空のときは表示しない
        var text = ""
        /// 左端の位置と幅。図の幅を 1 とする
        var x = 0.0
        var width = 1.0
        /// 上端の位置
        var y: CGFloat
        /// 表示する行の数。途中の段階で増えるときは、最も多い数にする
        var lines = 1
        var alignment = Alignment.center
        var style = Style.text

        var height: CGFloat { (style == .text ? 18 : 26) + (style == .command ? 0 : 14 * CGFloat(lines - 1)) }
    }

    /// 手元と GitHub のように、履歴を分ける枠
    struct Band {
        var title: String
        var y: CGFloat
        var height: CGFloat
    }

    enum Event: Sendable {
        /// コミットが現れ、親へ矢印が伸びる。`copiedFrom` を渡すと、そのコミットの位置から動いてくる
        case commit(String, copiedFrom: String?)
        /// 名前を付ける。すでにあるときは、指す先を変える。HEAD は、コミットのほかに、ブランチの名前も指せる
        case point([String], to: String)
        case remove(String)
        case mark([String], DiagramTone)
        /// どの名前からもたどれなくなったコミットを薄くする
        case fade([String])
        /// 薄くしたコミットを、元に戻す
        case restore([String])
        /// 文字を変える。空にすると消える
        case text(String, String, DiagramTone? = nil)
        /// 同時に起きること
        case together([Event])

        fileprivate var parts: [Event] {
            if case .together(let events) = self { events.flatMap(\.parts) } else { [self] }
        }
    }

    struct Step {
        var caption: String
        /// 段階を始めるときに、すでに終わっていること
        var setup: [Event] = []
        var events: [Event]
        /// それまでの動きを消してから始める
        var startsNewPage = false
    }

    var commits: [Commit]
    var refs: [Ref]
    var labels: [Label] = []
    var bands: [Band] = []
    var height: CGFloat
    var steps: [Step]

    static let radius: CGFloat = 14
    static let refHeight: CGFloat = 19

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(id: id, height: height, steps: steps.indices.map { sceneStep(steps[$0], opening: openingTexts(of: $0)) }) { moment in
            CommitGraphView(diagram: self, state: state(at: moment))
        }
    }

    private func sceneStep(_ step: Step, opening: [String] = []) -> SceneStep {
        SceneStep(step.caption, opening: opening, beats: step.events.map { event in
            let parts = event.parts
            let texts: [String] = parts.compactMap { if case .text(_, let text, _) = $0, !text.isEmpty { text } else { nil } }
            let isMove = parts.contains {
                switch $0 {
                case .commit, .point, .remove, .fade, .restore: true
                case .mark, .text, .together: false
                }
            }
            return SceneBeat(motion: isMove ? 1.2 : 0.5, text: texts.joined(), spokenText: parts.compactMap(spokenText).joined(separator: "、"))
        })
    }

    /// ページの始めに、まとめて現れる文字と、名前が指すコミット。前のページと同じものは除く
    private func openingTexts(of index: Int) -> [String] {
        guard index == 0 || steps[index].startsNewPage else { return [] }
        let previous = index == 0 ? nil : state(at: SceneMoment(step: index - 1, progress: 1))
        var current = State()
        steps[index].setup.forEach { apply($0, progress: 1, to: &current) }
        let texts = labels.compactMap { label in
            let text = current.texts[label.id]?.text ?? label.text
            return previous.map { $0.texts[label.id]?.text ?? label.text } == text ? nil : text
        }
        let pointers = refs.compactMap { ref in
            current.pointers[ref.id]?.to.flatMap { $0 == previous?.pointers[ref.id]?.to ? nil : spokenText(.point([ref.id], to: $0)) }
        }
        return texts + pointers
    }

    /// コミットが入っている枠の名前。枠を分けない図では nil
    private func bandTitle(of id: String) -> String? {
        commits.first { $0.id == id }.flatMap { commit in bands.first { $0.y <= commit.y && commit.y <= $0.y + $0.height } }?.title
    }

    /// 読み上げでは、丸と札の動きも伝える
    private func spokenText(_ event: Event) -> String? {
        /// 同じ名前が2つの枠にあるため、どちらの枠のものかも伝える
        func place(_ id: String?) -> String { id.flatMap(bandTitle).map { "\($0)の" } ?? "" }
        func name(_ id: String) -> String { commits.first { $0.id == id }?.text ?? refs.first { $0.id == id }?.text ?? id }
        func names(_ ids: [String]) -> String { ids.map(name).joined(separator: "と") }
        return switch event {
        case .commit(let id, let source): (source.map { "\(place($0))\(name($0))を写して、" } ?? "") + "\(place(id))コミット\(name(id))ができる"
        case .point(let ids, let target): "\(place(target))\(names(ids))が\(name(target))を指す"
        case .remove(let id): "\(name(id))が消える"
        case .fade(let ids): "\(place(ids.first))\(names(ids))が履歴から外れる"
        case .restore(let ids): "\(place(ids.first))\(names(ids))が履歴に戻る"
        case .text(_, let text, _): text.isEmpty ? nil : text
        case .mark, .together: nil
        }
    }

    struct State {
        struct Pointer {
            var from: String?
            var to: String?
            var progress: Double
        }

        var commits: [String: (progress: Double, source: String?)] = [:]
        var faded: [String: Double] = [:]
        var pointers: [String: Pointer] = [:]
        /// 付けた順に並べた色。付け直すときは、前の色から移る
        var marks: [String: [(tone: DiagramTone, progress: Double)]] = [:]
        var texts: [String: (text: String, progress: Double)] = [:]
    }

    /// 表示中のページで始まった動きを、順に重ねた結果
    func state(at moment: SceneMoment) -> State {
        var state = State()
        let firstStep = steps[...moment.step].lastIndex(where: \.startsNewPage) ?? 0
        for index in firstStep ... moment.step {
            let step = steps[index]
            step.setup.forEach { apply($0, progress: 1, to: &state) }
            for (event, range) in zip(step.events, sceneStep(step).beatRanges) {
                let progress = moment.progress(of: index).part(range)
                if progress > 0 { apply(event, progress: progress, to: &state) }
            }
        }
        return state
    }

    private func apply(_ event: Event, progress: Double, to state: inout State) {
        switch event {
        case .commit(let id, let source): state.commits[id] = (progress, source)
        case .point(let ids, let target):
            for id in ids { state.pointers[id] = .init(from: state.pointers[id]?.to, to: target, progress: progress) }
        case .remove(let id): state.pointers[id] = .init(from: state.pointers[id]?.to, to: nil, progress: progress)
        case .mark(let ids, let tone): ids.forEach { state.marks[$0, default: []].append((tone, progress)) }
        case .fade(let ids): ids.forEach { state.faded[$0] = progress }
        case .restore(let ids): ids.forEach { state.faded[$0] = progress < 1 ? 1 - progress : nil }
        case .text(let id, let text, let tone):
            state.texts[id] = (text, progress)
            state.marks[id] = tone.map { [($0, 1)] }
        case .together(let events): events.forEach { apply($0, progress: progress, to: &state) }
        }
    }
}

private struct CommitGraphView: View {
    let diagram: CommitGraphDiagram
    let state: CommitGraphDiagram.State

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            ZStack(alignment: .topLeading) {
                ForEach(diagram.bands.indices, id: \.self) { bandView(diagram.bands[$0], width: width) }
                ForEach(diagram.commits, id: \.id) { commit in
                    ForEach(commit.parents, id: \.self) { parent in
                        edge(from: commit, to: self.commit(parent)!, width: width)
                    }
                }
                ForEach(diagram.commits, id: \.id) { circle($0, width: width) }
                ForEach(diagram.labels, id: \.id) { labelView($0, width: width) }
                ForEach(diagram.refs, id: \.id) { refView($0, width: width) }
            }
        }
    }

    private func commit(_ id: String) -> CommitGraphDiagram.Commit? { diagram.commits.first { $0.id == id } }

    private func center(_ commit: CommitGraphDiagram.Commit, width: CGFloat) -> CGPoint {
        CGPoint(x: commit.x * width, y: commit.y)
    }

    private func opacity(of commit: CommitGraphDiagram.Commit) -> Double {
        1 - 0.7 * (state.faded[commit.id] ?? 0)
    }

    private func bandView(_ band: CommitGraphDiagram.Band, width: CGFloat) -> some View {
        Text(band.title)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(width: width, height: band.height, alignment: .topLeading)
            .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 8))
            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Color.primary.opacity(0.3)) }
            .offset(y: band.y)
    }

    @ViewBuilder
    private func edge(from child: CommitGraphDiagram.Commit, to parent: CommitGraphDiagram.Commit, width: CGFloat) -> some View {
        let state = state.commits[child.id]
        let travel = (state?.progress ?? 0).part(state?.source == nil ? 0.3 : 0.65, 1)
        let start = center(child, width: width), end = center(parent, width: width)
        let length = max(hypot(end.x - start.x, end.y - start.y), 1)
        let unit = CGVector(dx: (end.x - start.x) / length, dy: (end.y - start.y) / length)
        let from = CGPoint(x: start.x + unit.dx * CommitGraphDiagram.radius, y: start.y + unit.dy * CommitGraphDiagram.radius)
        let reach = max(length - CommitGraphDiagram.radius * 2 - 2, 0) * travel
        let tip = CGPoint(x: from.x + unit.dx * reach, y: from.y + unit.dy * reach)
        if travel > 0 {
            ZStack(alignment: .topLeading) {
                Path { path in
                    path.move(to: from)
                    path.addLine(to: tip)
                }
                .stroke(Color.primary.opacity(0.55), lineWidth: 1.5)
                Path.arrowHead(at: tip, direction: unit, length: 6, halfWidth: 3.5, travel: reach).fill(Color.primary.opacity(0.7))
            }
            .opacity(opacity(of: child))
        }
    }

    @ViewBuilder
    private func circle(_ commit: CommitGraphDiagram.Commit, width: CGFloat) -> some View {
        let source = state.commits[commit.id]?.source.flatMap(self.commit)
        let progress = state.commits[commit.id]?.progress ?? 0
        let mark = MarkColor(state.marks[commit.id] ?? [])
        let isFaded = (state.faded[commit.id] ?? 0) > 0
        if progress > 0 {
            Text(commit.text)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: CommitGraphDiagram.radius * 2, height: CommitGraphDiagram.radius * 2)
                .background(mark.color.opacity(0.28), in: .circle)
                .background(Color.primary.opacity(0.07), in: .circle)
                .background(StageBackground(), in: .circle)
                .overlay {
                    let style = StrokeStyle(lineWidth: 1.5, dash: isFaded ? [3, 2] : [])
                    Circle().strokeBorder(Color.primary.opacity(0.45 * (1 - mark.coverage)), style: style)
                    Circle().strokeBorder(mark.color, style: style)
                }
                .opacity((source == nil ? progress.part(0, 0.3) : 1) * opacity(of: commit))
                .position(position(of: commit, movingFrom: source, progress: progress, width: width))
        }
    }

    private func position(
        of commit: CommitGraphDiagram.Commit, movingFrom source: CommitGraphDiagram.Commit?, progress: Double, width: CGFloat
    ) -> CGPoint {
        let end = center(commit, width: width)
        guard let source else { return end }
        return Self.interpolate(from: center(source, width: width), to: end, progress: progress.part(0, 0.65))
    }

    @ViewBuilder
    private func refView(_ ref: CommitGraphDiagram.Ref, width: CGFloat) -> some View {
        if let pointer = state.pointers[ref.id], let position = position(of: ref, width: width) {
            let mark = MarkColor(state.marks[ref.id] ?? [])
            Text(ref.text)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .fixedSize()
                .foregroundStyle(ref.isHead ? AnyShapeStyle(StageBackground()) : AnyShapeStyle(.primary))
                .frame(width: Self.width(of: ref.text), height: CommitGraphDiagram.refHeight - 3)
                .background(mark.color.opacity(0.28), in: .rect(cornerRadius: 4))
                .background(ref.isHead ? AnyShapeStyle(Color.primary.opacity(0.75)) : AnyShapeStyle(StageBackground()), in: .rect(cornerRadius: 4))
                .overlay {
                    RoundedRectangle(cornerRadius: 4).strokeBorder(Color.primary.opacity(0.45 * (1 - mark.coverage)))
                    RoundedRectangle(cornerRadius: 4).strokeBorder(mark.color)
                }
                .opacity(pointer.from == nil ? pointer.progress : pointer.to == nil ? 1 - pointer.progress : 1)
                .position(position)
        }
    }

    /// 名前の札の中心。動いている間は、元の指す先と次の指す先の間に置く
    private func position(of ref: CommitGraphDiagram.Ref, width: CGFloat) -> CGPoint? {
        guard let pointer = state.pointers[ref.id], let end = slot(ref, at: pointer.to ?? pointer.from, width: width) else { return nil }
        guard pointer.to != nil, let start = slot(ref, at: pointer.from, width: width) else { return end }
        return Self.interpolate(from: start, to: end, progress: pointer.progress)
    }

    /// `target` を指すときの、札の中心。コミットなら上か下に、ブランチなら、その札の外側に付ける
    private func slot(_ ref: CommitGraphDiagram.Ref, at target: String?, width: CGFloat) -> CGPoint? {
        guard let target else { return nil }
        let half = Self.width(of: ref.text) / 2
        func clamped(_ x: CGFloat) -> CGFloat { min(max(x, half), width - half) }
        if let commit = commit(target) {
            let distance = CommitGraphDiagram.radius + 4 + CommitGraphDiagram.refHeight / 2
            return CGPoint(x: clamped(commit.x * width), y: commit.y + (ref.isAbove ? -distance : distance))
        }
        guard let branch = diagram.refs.first(where: { $0.id == target }), let position = position(of: branch, width: width) else { return nil }
        return CGPoint(x: clamped(position.x), y: position.y + (branch.isAbove ? -1 : 1) * CommitGraphDiagram.refHeight)
    }

    private static func interpolate(from start: CGPoint, to end: CGPoint, progress: Double) -> CGPoint {
        CGPoint(x: start.x + (end.x - start.x) * progress, y: start.y + (end.y - start.y) * progress)
    }

    private static func width(of text: String) -> CGFloat {
        text.reduce(10) { $0 + ($1.isASCII ? 6.8 : 11.2) }
    }

    @ViewBuilder
    private func labelView(_ label: CommitGraphDiagram.Label, width: CGFloat) -> some View {
        let current = state.texts[label.id] ?? (label.text, 1)
        if !current.text.isEmpty {
            styledLabel(label, text: current.text, tone: state.marks[label.id]?.last?.tone)
                .opacity(current.progress.part(0, 0.4))
                .frame(width: width * label.width, height: label.height, alignment: label.alignment)
                .offset(x: width * label.x, y: label.y)
        }
    }

    @ViewBuilder
    private func styledLabel(_ label: CommitGraphDiagram.Label, text: String, tone: DiagramTone?) -> some View {
        switch label.style {
        case .text:
            Text(text)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(tone.map { AnyShapeStyle($0.color) } ?? AnyShapeStyle(.secondary))
                .lineLimit(text.lineCount)
                .multilineTextAlignment(label.alignment == .leading ? .leading : label.alignment == .trailing ? .trailing : .center)
                .minimumScaleFactor(0.8)
        case .command:
            let lines = text.components(separatedBy: "\n")
            HStack(spacing: 8) {
                Text(lines[0])
                    .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                    .padding(.horizontal, 7)
                    .frame(height: 24)
                    .background((tone?.color ?? .primary).opacity(tone == nil ? 0.1 : 0.2), in: .rect(cornerRadius: 5))
                if lines.count > 1 {
                    Text(lines[1]).font(.system(size: 11.5, weight: .medium)).foregroundStyle(.secondary)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.8)
        case .note:
            let color = (tone ?? .note).color
            Text(text)
                .font(.system(size: 11, weight: .medium))
                .lineLimit(text.lineCount)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .noteBackground(color)
        }
    }
}

extension CommitGraphDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(commits: field.list("commits"), refs: field("refs"), height: field("height"), steps: field.list("steps"))
        try field.update(&labels, "labels")
        try field.update(&bands, "bands")
        let commitIDs = commits.map(\.id), refIDs = refs.map(\.id), labelIDs = labels.map(\.id)
        try field.checkUnique(commitIDs + refIDs + labelIDs)
        try field.check(commits.flatMap(\.parents), in: commitIDs)
        for event in steps.flatMap({ $0.setup + $0.events }).flatMap(\.parts) {
            switch event {
            case .commit(let id, let source): try field.check([id, source ?? id], in: commitIDs)
            case .fade(let ids), .restore(let ids): try field.check(ids, in: commitIDs)
            case .point(let ids, let target):
                try field.check(ids, in: refIDs)
                try field.check([target], in: commitIDs + refIDs.filter { !ids.contains($0) })
            case .remove(let id): try field.check([id], in: refIDs)
            case .text(let id, _, _): try field.check([id], in: labelIDs)
            case .mark(let ids, _): try field.check(ids, in: commitIDs + refIDs + labelIDs)
            case .together: break
            }
        }
    }
}

extension CommitGraphDiagram.Commit: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(id: field("id"), text: field("text"), x: field("x"), y: field("y"))
        try field.update(&parents, "parents")
    }
}

extension CommitGraphDiagram.Ref: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(id: field("id"), text: field("text"))
        try field.update(&isAbove, "isAbove")
        try field.update(&isHead, "isHead")
    }
}

extension CommitGraphDiagram.Label: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(id: field("id"), y: field("y"))
        try field.update(&text, "text")
        try field.update(&x, "x")
        try field.update(&width, "width")
        try field.update(&lines, "lines")
        try field.update(&alignment, "alignment", in: ["leading": .leading, "center": .center, "trailing": .trailing])
        try field.update(&style, "style")
    }
}

extension CommitGraphDiagram.Band: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(title: field("title"), y: field("y"), height: field("height"))
    }
}

extension CommitGraphDiagram.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), events: field("events"))
        try field.update(&setup, "setup")
        try field.update(&startsNewPage, "startsNewPage")
    }
}

extension CommitGraphDiagram.Event: SettingValue {
    init(_ field: SettingFields) throws {
        switch try field.first(of: ["commit", "point", "remove", "mark", "fade", "restore", "set", "together"]) {
        case "commit":
            var source: String?
            try field.update(&source, "copiedFrom")
            self = try .commit(field("commit"), copiedFrom: source)
        case "point": self = try .point(field("point"), to: field("to"))
        case "remove": self = try .remove(field("remove"))
        case "mark": self = try .mark(field("mark"), field("tone"))
        case "fade": self = try .fade(field("fade"))
        case "restore": self = try .restore(field("restore"))
        case "set":
            var tone: DiagramTone?
            try field.update(&tone, "tone")
            self = try .text(field("set"), field("text"), tone)
        default: self = try .together(field("together"))
        }
    }
}
