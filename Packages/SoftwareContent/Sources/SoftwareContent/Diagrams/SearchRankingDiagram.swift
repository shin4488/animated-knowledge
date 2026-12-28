import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 1つの質問を2つの方法で検索した結果を、順位と点数の棒で比べる図。質問ごとに画面を分ける
struct SearchRankingDiagram {
    struct Row {
        var name: String
        /// 棒の中に書く、この文書の意味
        var meaning: String
        var score: Double
        var tone: DiagramTone

        var scoreText: String { score.formatted(.number.precision(.fractionLength(2))) }
    }

    struct Group {
        var method: String
        /// 点数の意味
        var scoreMeaning: String
        /// 点数の高い順に並べる
        var rows: [Row]
        /// 結果の下に書く、分かること
        var note: String
        var tone: DiagramTone
        var caption: String

        var height: CGFloat { methodHeight + CGFloat(max(rows.count, 1)) * rowHeight + noteHeight }
    }

    struct Page {
        var question: String
        var translation: String
        /// 1段階に1つずつ描く
        var groups: [Group]
    }

    var pages: [Page]

    static let questionHeight: CGFloat = 48
    static let methodHeight: CGFloat = 24
    static let rowHeight: CGFloat = 23
    static let noteHeight: CGFloat = 32
    static let spacing: CGFloat = 12

    /// 段階ごとの、画面とグループの番号
    fileprivate var places: [(page: Int, group: Int)] {
        pages.indices.flatMap { page in pages[page].groups.indices.map { (page, $0) } }
    }

    func scene(id: String) -> KnowledgeScene {
        let steps = places.map { place in
            let page = pages[place.page], group = page.groups[place.group]
            return SceneStep(group.caption, beats: [
                SceneBeat(
                    motion: 0.5, text: place.group == 0 ? page.translation : group.method,
                    spokenText: place.group == 0 ? "質問：\(page.translation)、\(group.method)" : group.method
                ),
                SceneBeat(
                    motion: 1.5, text: group.rows.map { $0.name + $0.meaning }.joined(),
                    spokenText: group.rows.isEmpty ? "0件" : zip(1..., group.rows).map { "\($0)位 \($1.name)（\($1.meaning)）\($1.scoreText)" }.joined(separator: "、")
                ),
                SceneBeat(motion: 0.5, text: group.note),
            ])
        }
        return KnowledgeScene(
            id: id,
            height: pages.map { bottom(of: $0, group: $0.groups.count - 1) }.max() ?? 0,
            steps: steps,
            captionPositions: places.map { bottom(of: pages[$0.page], group: $0.group) }
        ) { moment in
            SearchRankingView(diagram: self, steps: steps, moment: moment)
        }
    }

    private func bottom(of page: Page, group: Int) -> CGFloat {
        page.groups[...group].reduce(Self.questionHeight) { $0 + $1.height } + CGFloat(group) * Self.spacing
    }
}

private struct SearchRankingView: View {
    let diagram: SearchRankingDiagram
    let steps: [SceneStep]
    let moment: SceneMoment

    var body: some View {
        let current = diagram.places[moment.step], page = diagram.pages[current.page]
        VStack(alignment: .leading, spacing: 0) {
            questionView(page)
                .opacity(current.group == 0 ? moment.progress.part(steps[moment.step].beatRanges[0]) : 1)
            VStack(alignment: .leading, spacing: SearchRankingDiagram.spacing) {
                ForEach(0 ... current.group, id: \.self) { index in
                    let step = moment.step - current.group + index
                    groupView(page.groups[index], ranges: steps[step].beatRanges, progress: moment.progress(of: step))
                }
            }
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private func questionView(_ page: SearchRankingDiagram.Page) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("質問：\(page.translation)").font(.system(size: 12, weight: .semibold))
            Text(page.question).font(.system(size: 11, design: .monospaced))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.8)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: SearchRankingDiagram.questionHeight - 8)
        .background(DiagramTone.request.color.opacity(0.28), in: .rect(cornerRadius: 5))
        .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(DiagramTone.request.color, lineWidth: 1.5) }
        .frame(height: SearchRankingDiagram.questionHeight, alignment: .top)
    }

    private func groupView(_ group: SearchRankingDiagram.Group, ranges: [ClosedRange<Double>], progress: Double) -> some View {
        let drawing = progress.part(ranges[1])
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(group.method).font(.system(size: 12, weight: .semibold))
                Spacer()
                Text(group.scoreMeaning).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            .frame(height: SearchRankingDiagram.methodHeight)
            .opacity(progress.part(ranges[0]))
            if group.rows.isEmpty {
                RoundedRectangle(cornerRadius: 3)
                    .strokeBorder(DiagramTone.failure.color, style: StrokeStyle(lineWidth: 1, dash: [3, 2]))
                    .overlay { Text("0件").font(.system(size: 11.5, weight: .semibold)).foregroundStyle(DiagramTone.failure.color) }
                    .frame(height: SearchRankingDiagram.rowHeight - 4)
                    .frame(height: SearchRankingDiagram.rowHeight)
                    .opacity(drawing)
            }
            ForEach(group.rows.indices, id: \.self) { index in
                let start = Double(index) / Double(group.rows.count + 1)
                rowView(
                    group.rows[index], rank: index + 1, top: group.rows[0].score,
                    progress: drawing.part(start, start + 2 / Double(group.rows.count + 1))
                )
            }
            Text(group.note)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(group.tone.color)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .frame(height: SearchRankingDiagram.noteHeight - 6)
                .noteBackground(group.tone.color)
                .frame(height: SearchRankingDiagram.noteHeight, alignment: .bottom)
                .opacity(progress.part(ranges[2]))
        }
    }

    private func rowView(_ row: SearchRankingDiagram.Row, rank: Int, top: Double, progress: Double) -> some View {
        HStack(spacing: 6) {
            Text("\(rank)位")
                .foregroundStyle(.secondary)
                .frame(width: 26, alignment: .leading)
            Text(row.name)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(width: 62, alignment: .leading)
            GeometryReader { geometry in
                RoundedRectangle(cornerRadius: 3)
                    .fill(row.tone.color.opacity(0.35))
                    .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(row.tone.color) }
                    .overlay(alignment: .leading) {
                        Text(row.meaning).font(.system(size: 10.5, weight: .medium)).fixedSize().padding(.leading, 5).opacity(progress.part(0.8, 1))
                    }
                    .frame(width: max(geometry.size.width * row.score / top * progress, 1))
            }
            .frame(height: 17)
            Text(row.scoreText)
                .frame(width: 34, alignment: .trailing)
        }
        .font(.system(size: 11.5, weight: .medium).monospacedDigit())
        .frame(height: SearchRankingDiagram.rowHeight)
        .opacity(progress > 0 ? 1 : 0)
    }
}

extension SearchRankingDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(pages: field.list("pages"))
    }
}

extension SearchRankingDiagram.Page: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(question: field("question"), translation: field("translation"), groups: field("groups"))
    }
}

extension SearchRankingDiagram.Group: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(method: field("method"), scoreMeaning: field("scoreMeaning"), rows: field("rows"), note: field("note"), tone: field("tone"), caption: field("caption"))
    }
}

extension SearchRankingDiagram.Row: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(name: field("name"), meaning: field("meaning"), score: field("score"), tone: field("tone"))
    }
}
