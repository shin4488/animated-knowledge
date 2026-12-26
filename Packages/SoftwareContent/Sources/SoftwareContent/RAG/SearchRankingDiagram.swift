import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 検索の結果を、順位と点数の棒で比べる図
struct SearchRankingDiagram {
    struct Row {
        var name: String
        var score: Double
        var tone: DiagramTone
    }

    struct Group {
        /// 前のグループと同じ質問なら省く
        var question: String?
        var method: String
        /// 点数の高い順に並べる
        var rows: [Row]
        /// 結果がないときに出す文字
        var emptyText = ""

        var height: CGFloat {
            (question == nil ? 0 : questionHeight) + methodHeight + CGFloat(max(rows.count, 1)) * rowHeight
        }
    }

    /// 1段階に1つずつ描く
    var groups: [Group]
    var captions: [String]

    static let questionHeight: CGFloat = 32
    static let methodHeight: CGFloat = 22
    static let rowHeight: CGFloat = 22
    static let spacing: CGFloat = 12

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: bottom(ofGroup: groups.count - 1),
            steps: captions.map { SceneStep($0, motion: 2) },
            captionPositions: captions.indices.map(bottom)
        ) { moment in
            SearchRankingView(diagram: self, moment: moment)
        }
    }

    private func bottom(ofGroup index: Int) -> CGFloat {
        groups[...index].reduce(0) { $0 + $1.height } + CGFloat(index) * Self.spacing
    }
}

private struct SearchRankingView: View {
    let diagram: SearchRankingDiagram
    let moment: SceneMoment

    var body: some View {
        VStack(alignment: .leading, spacing: SearchRankingDiagram.spacing) {
            ForEach(diagram.groups.indices, id: \.self) { index in
                groupView(diagram.groups[index], progress: moment.progress(of: index))
                    .opacity(moment.step >= index ? 1 : 0.35)
            }
        }
    }

    private func groupView(_ group: SearchRankingDiagram.Group, progress: Double) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            if let question = group.question {
                Text(question)
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: SearchRankingDiagram.questionHeight - 6)
                    .background(DiagramTone.request.color.opacity(0.28), in: .rect(cornerRadius: 5))
                    .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(DiagramTone.request.color, lineWidth: 1.5) }
                    .frame(height: SearchRankingDiagram.questionHeight, alignment: .top)
            }
            Text(group.method)
                .font(.system(size: 12, weight: .semibold))
                .frame(height: SearchRankingDiagram.methodHeight)
            if group.rows.isEmpty {
                Text(group.emptyText)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(DiagramTone.failure.color)
                    .frame(height: SearchRankingDiagram.rowHeight)
                    .opacity(progress.part(0.4, 0.7))
            }
            ForEach(group.rows.indices, id: \.self) { index in
                let start = Double(index) / Double(group.rows.count + 1)
                rowView(
                    group.rows[index], rank: index + 1, top: group.rows[0].score,
                    progress: progress.part(start, start + 2 / Double(group.rows.count + 1))
                )
            }
        }
    }

    private func rowView(_ row: SearchRankingDiagram.Row, rank: Int, top: Double, progress: Double) -> some View {
        HStack(spacing: 6) {
            Text("\(rank)位")
                .foregroundStyle(.secondary)
                .frame(width: 26, alignment: .leading)
            Text(row.name)
                .frame(width: 58, alignment: .leading)
            GeometryReader { geometry in
                RoundedRectangle(cornerRadius: 3)
                    .fill(row.tone.color.opacity(0.45))
                    .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(row.tone.color) }
                    .frame(width: max(geometry.size.width * row.score / top * progress, 1))
            }
            .frame(height: 14)
            Text(row.score.formatted(.number.precision(.fractionLength(2))))
                .frame(width: 34, alignment: .trailing)
        }
        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
        .frame(height: SearchRankingDiagram.rowHeight)
        .opacity(progress > 0 ? 1 : 0)
    }
}
