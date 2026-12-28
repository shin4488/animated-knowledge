import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 署名の方式ごとに、公開鍵と署名の大きさを棒の長さで比べ、強さを名前の下に書く図
struct KeySizeDiagram {
    struct Row {
        var name: String
        /// 破るのに必要な計算の量の目安（ビット）
        var strength: Int?
        var publicKeyBytes: Int
        var signatureBytes: Int

        fileprivate var strengthText: String? { strength.map { "強さ\($0)ビット" } }
    }

    /// 1つの段階で描く方式のまとまり
    struct Group {
        var title: String
        var rows: [Row]
        /// 棒の長さから分かること。棒が短ければ右の空きに、長ければ下に置く
        var note: String
        var tone: DiagramTone
        var isNoteBelow = false
        var caption: String

        var rowsHeight: CGFloat { CGFloat(rows.count) * KeySizeDiagram.rowHeight }
        var height: CGFloat {
            KeySizeDiagram.titleHeight + rowsHeight + (isNoteBelow ? KeySizeDiagram.noteHeight + 4 : 0)
        }

        fileprivate func sceneStep(opening: [String] = []) -> SceneStep {
            SceneStep(caption, opening: opening, beats: [
                SceneBeat(
                    motion: 1.8, text: title + rows.map { $0.name + ($0.strengthText ?? "") }.joined(),
                    spokenText: "\(title)：" + rows.map { "\($0.name)は、\($0.strengthText.map { "\($0)、" } ?? "")公開鍵\($0.publicKeyBytes)バイト、署名\($0.signatureBytes)バイト" }.joined(separator: "、")
                ),
                SceneBeat(motion: 0.5, text: note),
            ])
        }
    }

    var groups: [Group]

    static let strengthMeaning = "強さ：破るのに必要な計算の量。1ビット増えると2倍"
    static let legendHeight: CGFloat = 42
    static let titleHeight: CGFloat = 20
    static let rowHeight: CGFloat = 34
    static let noteHeight: CGFloat = 40
    static let spacing: CGFloat = 8

    func scene(id: String) -> KnowledgeScene {
        let bottoms = groups.indices.map { index in
            Self.legendHeight + groups[...index].reduce(-Self.spacing) { $0 + $1.height + Self.spacing }
        }
        let steps = groups.indices.map { groups[$0].sceneStep(opening: $0 == 0 ? [Self.strengthMeaning] : []) }
        return KnowledgeScene(id: id, height: bottoms.last ?? 0, steps: steps, captionPositions: bottoms) { moment in
            KeySizeDiagramView(groups: groups, moment: moment)
        }
    }
}

private struct KeySizeDiagramView: View {
    let groups: [KeySizeDiagram.Group]
    let moment: SceneMoment
    private let nameWidth: CGFloat = 78
    private let valueWidth: CGFloat = 44

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 14) {
                    legend("公開鍵", tone: .request)
                    legend("署名", tone: .response)
                    Spacer()
                    Text("単位：バイト").foregroundStyle(.secondary)
                }
                Text(KeySizeDiagram.strengthMeaning).foregroundStyle(.secondary)
            }
            .font(.system(size: 11.5, weight: .medium))
            .frame(height: KeySizeDiagram.legendHeight, alignment: .top)
            VStack(alignment: .leading, spacing: KeySizeDiagram.spacing) {
                ForEach(groups.indices, id: \.self) { index in
                    groupView(groups[index], progress: moment.progress(of: index))
                        .opacity(index <= moment.step ? 1 : 0.25)
                }
            }
        }
    }

    private func groupView(_ group: KeySizeDiagram.Group, progress: Double) -> some View {
        let ranges = group.sceneStep().beatRanges
        let bars = progress.part(ranges[0]), note = progress.part(ranges[1])
        return VStack(alignment: .leading, spacing: 0) {
            Text(group.title)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(height: KeySizeDiagram.titleHeight)
            VStack(spacing: 0) {
                ForEach(group.rows, id: \.name) { rowView($0, progress: bars) }
            }
            .overlay(alignment: .trailing) {
                if !group.isNoteBelow { noteView(group).frame(width: 168).opacity(note) }
            }
            if group.isNoteBelow { noteView(group).padding(.top, 4).opacity(note) }
        }
    }

    private func noteView(_ group: KeySizeDiagram.Group) -> some View {
        Text(group.note)
            .font(.system(size: 11, weight: .medium))
            .multilineTextAlignment(.center)
            .lineLimit(group.note.lineCount)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .frame(height: KeySizeDiagram.noteHeight)
            .noteBackground(group.tone.color)
    }

    private func rowView(_ row: KeySizeDiagram.Row, progress: Double) -> some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Text(row.name).font(.system(size: 12, weight: .semibold))
                if let strength = row.strengthText {
                    Text(strength).font(.system(size: 10.5)).foregroundStyle(.secondary)
                }
            }
            .frame(width: nameWidth, alignment: .leading)
            VStack(alignment: .leading, spacing: 2) {
                bar(row.publicKeyBytes, tone: .request, progress: progress)
                bar(row.signatureBytes, tone: .response, progress: progress)
            }
        }
        .frame(height: KeySizeDiagram.rowHeight)
    }

    private func legend(_ text: String, tone: DiagramTone) -> some View {
        HStack(spacing: 5) {
            RoundedRectangle(cornerRadius: 2).fill(tone.color.opacity(0.6)).frame(width: 12, height: 10)
            Text(text)
        }
    }

    private func bar(_ bytes: Int, tone: DiagramTone, progress: Double) -> some View {
        let largest = groups.flatMap(\.rows).map { max($0.publicKeyBytes, $0.signatureBytes) }.max() ?? 1
        return GeometryReader { geometry in
            let length = (geometry.size.width - valueWidth) * Double(bytes) / Double(largest) * progress.part(0, 0.8)
            HStack(spacing: 5) {
                RoundedRectangle(cornerRadius: 2)
                    .fill(tone.color.opacity(0.6))
                    .frame(width: max(length, 1), height: 11)
                Text(bytes, format: .number)
                    .font(.system(size: 11, weight: .medium).monospacedDigit())
                    .fixedSize()
                    .opacity(progress.part(0.7, 1))
            }
        }
        .frame(height: 13)
    }
}

extension KeySizeDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(groups: field.list("groups"))
    }
}

extension KeySizeDiagram.Group: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(title: field("title"), rows: field("rows"), note: field("note"), tone: field("tone"), caption: field("caption"))
        try field.update(&isNoteBelow, "isNoteBelow")
    }
}

extension KeySizeDiagram.Row: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(name: field("name"), publicKeyBytes: field("publicKeyBytes"), signatureBytes: field("signatureBytes"))
        try field.update(&strength, "strength")
    }
}
