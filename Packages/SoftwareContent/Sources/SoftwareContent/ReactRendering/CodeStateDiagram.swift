import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// コードを1行ずつ動かしながら、変数・予約した更新・画面などの中身がどう変わるかを、種類ごとの欄に並べて描く図
struct CodeStateDiagram {
    struct Lane {
        var name: String
        var tone: DiagramTone
    }

    struct Value: Equatable, ExpressibleByStringLiteral {
        var text: String
        /// 省くと、欄の色を使う
        var tone: DiagramTone?

        init(_ text: String, _ tone: DiagramTone) {
            self.text = text
            self.tone = tone
        }

        init(stringLiteral value: String) { text = value }
    }

    /// ある時点の状態
    struct Frame {
        /// 動いている行
        var line: Int?
        /// 欄ごとの中身。`lanes` と同じ順に並べる
        var values: [[Value]]
    }

    struct Step {
        var caption: String
        /// 指定すると、コードを入れ替え、欄を空にしてから始める
        var code: [String]?
        var frames: [Frame]
    }

    var lanes: [Lane]
    var steps: [Step]

    static let lineHeight: CGFloat = 19
    static let codePadding: CGFloat = 6
    static let laneHeight: CGFloat = 32
    static let spacing: CGFloat = 12
    static let secondsPerFrame = 1.1

    var codeHeight: CGFloat {
        CGFloat(steps.compactMap { $0.code?.count }.max() ?? 0) * Self.lineHeight + Self.codePadding * 2
    }

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: codeHeight + Self.spacing + CGFloat(lanes.count) * Self.laneHeight,
            steps: steps.map { SceneStep($0.caption, motion: Double($0.frames.count) * Self.secondsPerFrame) }
        ) { moment in
            CodeStateDiagramView(diagram: self, moment: moment)
        }
    }

    /// 直前の状態から現在の状態へ移る途中の様子
    struct Transition {
        var code: [String]
        var previous: Frame
        var current: Frame
        var progress: Double
    }

    func transition(at moment: SceneMoment) -> Transition {
        let firstStep = steps[...moment.step].lastIndex { $0.code != nil } ?? 0
        let frames = steps[moment.step].frames
        let position = moment.progress * Double(frames.count)
        let index = min(Int(position), frames.count - 1)
        let earlier = steps[firstStep ..< moment.step].flatMap(\.frames) + frames[..<index]
        return Transition(
            code: steps[firstStep].code ?? [],
            previous: earlier.last ?? Frame(values: lanes.map { _ in [] }),
            current: frames[index],
            progress: position - Double(index)
        )
    }
}

private struct CodeStateDiagramView: View {
    let diagram: CodeStateDiagram
    let moment: SceneMoment

    var body: some View {
        let state = diagram.transition(at: moment)
        let travel = state.progress.part(0, 0.5)
        VStack(alignment: .leading, spacing: CodeStateDiagram.spacing) {
            code(state, travel: travel)
            VStack(spacing: 0) {
                ForEach(diagram.lanes.indices, id: \.self) { index in
                    lane(
                        diagram.lanes[index], from: state.previous.values[index], to: state.current.values[index],
                        travel: travel
                    )
                }
            }
        }
    }

    private func code(_ state: CodeStateDiagram.Transition, travel: Double) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(state.code.indices, id: \.self) { index in
                let before = state.previous.line == index ? 1 - travel : 0
                let after = state.current.line == index ? travel : 0
                Text(state.code[index])
                    .font(.system(size: 11.5, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, minHeight: CodeStateDiagram.lineHeight, maxHeight: CodeStateDiagram.lineHeight, alignment: .leading)
                    .background(DiagramTone.request.color.opacity(0.28 * min(before + after, 1)))
            }
        }
        .padding(.vertical, CodeStateDiagram.codePadding)
        .frame(maxWidth: .infinity, minHeight: diagram.codeHeight, alignment: .topLeading)
        .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 8))
    }

    private func lane(
        _ lane: CodeStateDiagram.Lane, from previous: [CodeStateDiagram.Value], to current: [CodeStateDiagram.Value],
        travel: Double
    ) -> some View {
        // 前と同じ中身はそのまま残し、変わったところだけを、消してから出す
        let kept = zip(previous, current).prefix { $0 == $1 }.count
        let isChanging = travel < 0.4
        let values = isChanging ? previous : current
        let opacity = isChanging ? 1 - travel.part(0, 0.4) : travel.part(0.4, 1)
        return HStack(spacing: 6) {
            Text(lane.name)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: 92, alignment: .leading)
            HStack(spacing: 4) {
                ForEach(values.indices, id: \.self) { index in
                    let color = (values[index].tone ?? lane.tone).color
                    Text(values[index].text)
                        .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .padding(.horizontal, 7)
                        .frame(height: 22)
                        .background(color.opacity(0.25), in: .rect(cornerRadius: 5))
                        .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(color) }
                        .opacity(index < kept ? 1 : opacity)
                }
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
            .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 6))
        }
        .frame(height: CodeStateDiagram.laneHeight)
    }
}
