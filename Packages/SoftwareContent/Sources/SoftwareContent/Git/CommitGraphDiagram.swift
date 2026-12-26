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
        /// コミットから数えた段。同じコミットを指す名前が重ならないようにする
        var row = 0
        /// 今いる場所を示す HEAD
        var isHead = false
    }

    struct Label {
        var id: String
        var text: String
        var y: CGFloat
        var alignment = Alignment.center
    }

    /// 手元と GitHub のように、履歴を分ける枠
    struct Band {
        var title: String
        var y: CGFloat
        var height: CGFloat
    }

    enum Event: Sendable {
        /// コミットが現れ、親へ矢印が伸びる
        case commit(String)
        /// 名前を付ける。すでにあるときは、指すコミットを変える
        case point([String], to: String)
        case remove(String)
        case mark([String], DiagramTone)
        /// どの名前からもたどれなくなったコミットを薄くする
        case fade([String])
        /// 薄くしたコミットを、元に戻す
        case restore([String])
        case text(String, String)
        /// 同時に起きること
        case together([Event])

        fileprivate var texts: [String] {
            switch self {
            case .text(_, let text): text.isEmpty ? [] : [text]
            case .together(let events): events.flatMap(\.texts)
            default: []
            }
        }
    }

    struct Step {
        var caption: String
        /// 段階を始めるときに、すでに終わっていること
        var setup: [Event] = []
        var events: [Event]
        /// それまでの動きを消してから始める
        var startsNewPage = false
        /// 図の上端から説明文を差し込む位置まで。省くと、図の下に置く
        var captionPosition: CGFloat = .infinity

        fileprivate var sceneStep: SceneStep {
            SceneStep(caption, beats: events.map { event in
                SceneBeat(motion: 1, text: event.texts.joined(), spokenText: event.texts.joined(separator: "、"))
            })
        }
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
        KnowledgeScene(
            id: id,
            height: height,
            steps: steps.map(\.sceneStep),
            captionPositions: steps.map(\.captionPosition)
        ) { moment in
            CommitGraphView(diagram: self, state: state(at: moment))
        }
    }

    struct State {
        struct Pointer {
            var from: String?
            var to: String?
            var progress: Double
        }

        var commits: [String: Double] = [:]
        var faded: [String: Double] = [:]
        var pointers: [String: Pointer] = [:]
        var marks: [String: (tone: DiagramTone, progress: Double)] = [:]
        var texts: [String: String] = [:]
    }

    /// 表示中のページで始まった動きを、順に重ねた結果
    func state(at moment: SceneMoment) -> State {
        var state = State()
        let firstStep = steps[...moment.step].lastIndex(where: \.startsNewPage) ?? 0
        for index in firstStep ... moment.step {
            let step = steps[index]
            step.setup.forEach { apply($0, progress: 1, to: &state) }
            for (event, range) in zip(step.events, step.sceneStep.beatRanges) {
                let progress = moment.progress(of: index).part(range)
                if progress > 0 { apply(event, progress: progress, to: &state) }
            }
        }
        return state
    }

    private func apply(_ event: Event, progress: Double, to state: inout State) {
        switch event {
        case .commit(let id): state.commits[id] = progress
        case .point(let ids, let commit):
            for id in ids { state.pointers[id] = .init(from: state.pointers[id]?.to, to: commit, progress: progress) }
        case .remove(let id): state.pointers[id] = .init(from: state.pointers[id]?.to, to: nil, progress: progress)
        case .mark(let ids, let tone): ids.forEach { state.marks[$0] = (tone, progress) }
        case .fade(let ids): ids.forEach { state.faded[$0] = progress }
        case .restore(let ids): ids.forEach { state.faded[$0] = progress < 1 ? 1 - progress : nil }
        case .text(let id, let text): state.texts[id] = text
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
                        edge(from: commit, to: self.commit(parent), width: width)
                    }
                }
                ForEach(diagram.commits, id: \.id) { circle($0, width: width) }
                ForEach(diagram.labels, id: \.id) { labelView($0, width: width) }
                ForEach(diagram.refs, id: \.id) { refView($0, width: width) }
            }
        }
    }

    private func commit(_ id: String) -> CommitGraphDiagram.Commit { diagram.commits.first { $0.id == id }! }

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
        let travel = (state.commits[child.id] ?? 0).part(0.3, 1)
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
                Path { path in
                    path.move(to: tip)
                    path.addLine(to: CGPoint(x: tip.x - unit.dx * 6 - unit.dy * 3.5, y: tip.y - unit.dy * 6 + unit.dx * 3.5))
                    path.addLine(to: CGPoint(x: tip.x - unit.dx * 6 + unit.dy * 3.5, y: tip.y - unit.dy * 6 - unit.dx * 3.5))
                    path.closeSubpath()
                }
                .fill(Color.primary.opacity(0.7))
            }
            .opacity(opacity(of: child))
        }
    }

    @ViewBuilder
    private func circle(_ commit: CommitGraphDiagram.Commit, width: CGFloat) -> some View {
        let appeared = (state.commits[commit.id] ?? 0).part(0, 0.3)
        let mark = state.marks[commit.id]
        let isFaded = (state.faded[commit.id] ?? 0) > 0
        if appeared > 0 {
            Text(state.texts[commit.id] ?? commit.text)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(width: CommitGraphDiagram.radius * 2, height: CommitGraphDiagram.radius * 2)
                .background((mark?.tone.color ?? .clear).opacity(0.28 * (mark?.progress ?? 0)), in: .circle)
                .background(Color.primary.opacity(0.07), in: .circle)
                .overlay {
                    let style = StrokeStyle(lineWidth: 1.5, dash: isFaded ? [3, 2] : [])
                    Circle().strokeBorder(Color.primary.opacity(0.45 * (1 - (mark?.progress ?? 0))), style: style)
                    Circle().strokeBorder((mark?.tone.color ?? .clear).opacity(mark?.progress ?? 0), style: style)
                }
                .opacity(appeared * opacity(of: commit))
                .position(center(commit, width: width))
        }
    }

    @ViewBuilder
    private func refView(_ ref: CommitGraphDiagram.Ref, width: CGFloat) -> some View {
        if let pointer = state.pointers[ref.id], let position = position(of: ref, pointer: pointer, width: width) {
            let mark = state.marks[ref.id]
            Text(ref.text)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .fixedSize()
                .foregroundStyle(ref.isHead ? AnyShapeStyle(StageBackground()) : AnyShapeStyle(.primary))
                .frame(width: Self.width(of: ref.text), height: CommitGraphDiagram.refHeight - 3)
                .background((mark?.tone.color ?? .clear).opacity(0.28 * (mark?.progress ?? 0)), in: .rect(cornerRadius: 4))
                .background(ref.isHead ? AnyShapeStyle(Color.primary.opacity(0.75)) : AnyShapeStyle(StageBackground()), in: .rect(cornerRadius: 4))
                .overlay {
                    RoundedRectangle(cornerRadius: 4).strokeBorder(Color.primary.opacity(0.45 * (1 - (mark?.progress ?? 0))))
                    RoundedRectangle(cornerRadius: 4).strokeBorder((mark?.tone.color ?? .clear).opacity(mark?.progress ?? 0))
                }
                .opacity(pointer.from == nil ? pointer.progress : pointer.to == nil ? 1 - pointer.progress : 1)
                .position(position)
        }
    }

    /// 動いている間は、元のコミットと次のコミットの間に置く
    private func position(of ref: CommitGraphDiagram.Ref, pointer: CommitGraphDiagram.State.Pointer, width: CGFloat) -> CGPoint? {
        func slot(_ id: String) -> CGPoint {
            let center = center(commit(id), width: width), half = Self.width(of: ref.text) / 2
            let distance = CommitGraphDiagram.radius + 4 + CommitGraphDiagram.refHeight * (CGFloat(ref.row) + 0.5)
            return CGPoint(x: min(max(center.x, half), width - half), y: center.y + (ref.isAbove ? -distance : distance))
        }
        guard let end = (pointer.to ?? pointer.from).map(slot) else { return nil }
        guard let start = pointer.from.map(slot), pointer.to != nil else { return end }
        return CGPoint(
            x: start.x + (end.x - start.x) * pointer.progress,
            y: start.y + (end.y - start.y) * pointer.progress
        )
    }

    private static func width(of text: String) -> CGFloat { CGFloat(text.count) * 6.8 + 10 }

    @ViewBuilder
    private func labelView(_ label: CommitGraphDiagram.Label, width: CGFloat) -> some View {
        let text = state.texts[label.id] ?? label.text
        let mark = state.marks[label.id]
        if !text.isEmpty {
            Text(text)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(mark.map { AnyShapeStyle($0.tone.color) } ?? AnyShapeStyle(.secondary))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: width, height: 20, alignment: label.alignment)
                .offset(y: label.y)
        }
    }
}
