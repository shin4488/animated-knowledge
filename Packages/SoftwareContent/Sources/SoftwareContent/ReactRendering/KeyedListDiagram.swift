import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 一覧の行を、`key`・表示する名前・入力欄に分けて描き、並びを変えたときに何が動き、何が残るかを示す図。
/// 行は、React と同じように `key` で前の状態と対応させる
struct KeyedListDiagram {
    struct Row {
        var key: String
        var name: String
        var input = ""
        /// 入力欄の色。省くと、色を付けない
        var tone: DiagramTone?
    }

    struct Step {
        var caption: String
        var code: String
        var rows: [Row]
        /// 前の状態から動かさず、最初から描く
        var startsNewPage = false
    }

    var steps: [Step]

    static let codeHeight: CGFloat = 30
    static let headerHeight: CGFloat = 26
    static let rowHeight: CGFloat = 40

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: Self.codeHeight + Self.headerHeight + CGFloat(steps.map(\.rows.count).max() ?? 0) * Self.rowHeight,
            steps: steps.map { SceneStep($0.caption, motion: 2) }
        ) { moment in
            KeyedListDiagramView(diagram: self, moment: moment)
        }
    }
}

private struct KeyedListDiagramView: View {
    let diagram: KeyedListDiagram
    let moment: SceneMoment
    private let keyWidth: CGFloat = 52
    private let nameWidth: CGFloat = 92

    var body: some View {
        let step = diagram.steps[moment.step]
        let previous = moment.step > 0 && !step.startsNewPage ? diagram.steps[moment.step - 1].rows : nil
        VStack(alignment: .leading, spacing: 0) {
            Text(step.code)
                .font(.system(size: 11.5, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: KeyedListDiagram.codeHeight, alignment: .leading)
                .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 8))
            HStack(spacing: 8) {
                Text("key").frame(width: keyWidth)
                Text("名前").frame(width: nameWidth, alignment: .leading)
                Text("入力欄")
            }
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .frame(height: KeyedListDiagram.headerHeight)
            ZStack(alignment: .topLeading) {
                ForEach(step.rows.indices, id: \.self) { index in
                    let row = step.rows[index]
                    let start = previous?.firstIndex { $0.key == row.key }
                    let distance = index - (start ?? index)
                    // すべての行が同じ場所で重ならないよう、下へ動く行、上へ動く行の順に動かす
                    let travel = distance > 0 ? moment.progress.part(0.05, 0.4) : moment.progress.part(0.35, 0.7)
                    let position = Double(index) - Double(distance) * (1 - travel)
                    rowView(row, before: start.flatMap { previous?[$0] }, isMoving: distance != 0 && travel < 1)
                        .offset(y: position * KeyedListDiagram.rowHeight)
                        .zIndex(distance > 0 ? 2 : distance < 0 ? 1 : 0)
                }
            }
            .frame(height: CGFloat(step.rows.count) * KeyedListDiagram.rowHeight, alignment: .topLeading)
        }
    }

    private func rowView(_ row: KeyedListDiagram.Row, before: KeyedListDiagram.Row?, isMoving: Bool) -> some View {
        let progress = moment.progress
        let isRenamed = before.map { $0.name != row.name } ?? false
        // 文字は、行が動くのと同じ時間の中で入れ替える
        let name = isRenamed && progress < 0.4 ? before!.name : row.name
        let nameOpacity = isRenamed ? (progress < 0.4 ? 1 - progress.part(0.2, 0.4) : progress.part(0.4, 0.6)) : 1
        let inputOpacity = before == nil ? progress.part(0.3, 0.6) : 1
        let tint = row.tone?.color ?? .clear
        let tintOpacity = before?.tone == row.tone ? 1 : progress.part(0.7, 1)
        return HStack(spacing: 8) {
            Text(row.key)
                .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                .frame(width: keyWidth, height: 22)
                .background(DiagramTone.request.color.opacity(0.25), in: .rect(cornerRadius: 5))
                .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(DiagramTone.request.color) }
            Text(name)
                .font(.system(size: 13, weight: .medium))
                .opacity(nameOpacity)
                .frame(width: nameWidth, alignment: .leading)
            Text(row.input)
                .font(.system(size: 13))
                .opacity(inputOpacity)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 24, alignment: .leading)
                .background(tint.opacity(0.2 * tintOpacity), in: .rect(cornerRadius: 4))
                .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(Color.primary.opacity(0.35)) }
                .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(tint.opacity(tintOpacity), lineWidth: 1.5) }
        }
        .padding(.horizontal, 8)
        .frame(height: KeyedListDiagram.rowHeight - 6)
        .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 7))
        .background(StageBackground(), in: .rect(cornerRadius: 7))
        .overlay { RoundedRectangle(cornerRadius: 7).strokeBorder(Color.primary.opacity(isMoving ? 0.6 : 0.2)) }
    }
}
