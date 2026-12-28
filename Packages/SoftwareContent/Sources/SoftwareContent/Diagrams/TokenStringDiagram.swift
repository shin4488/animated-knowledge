import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// JWT の文字列を部分ごとに色分けし、その下に、Base64url から戻した中身と意味を1行ずつ示す図
struct TokenStringDiagram {
    /// 「.」で分けた1つの部分
    struct Part {
        var text: String
        var color: Color
    }

    struct Line {
        var code: String
        var meaning: String
        /// この行と一緒に色を付ける部分
        var part: Int?
    }

    struct Step {
        var caption: String
        var title: String
        /// 中身を見る部分。省くと、行に合わせて、部分に1つずつ色を付ける
        var part: Int?
        var lines: [Line]
        /// 中身の下に書く、分かること
        var note = ""
        var tone = DiagramTone.note
        /// `part` の部分を書き換えた後の文字列。変わった文字と、合わなくなる最後の部分を赤くする
        var tampered: String?
    }

    var parts: [Part]
    var steps: [Step]

    static let charactersPerLine = 44
    static let lineHeight: CGFloat = 18
    static let titleHeight: CGFloat = 32
    static let noteHeight: CGFloat = 40

    private var decodedLineCount: Int { steps.map(\.lines.count).max() ?? 0 }
    var decodedHeight: CGFloat { CGFloat(decodedLineCount) * Self.lineHeight + 16 }

    /// 1行ごとの文字の並び。「.」の部分の番号は nil
    func rows(at step: Int) -> [[(character: Character, part: Int?, isChanged: Bool)]] {
        var characters: [(character: Character, part: Int?, isChanged: Bool)] = []
        for index in parts.indices {
            if index > 0 { characters.append((".", nil, false)) }
            let original = Array(parts[index].text)
            let current = steps[step].part == index ? steps[step].tampered.map(Array.init) ?? original : original
            characters += current.indices.map { (current[$0], index, current[$0] != original[$0]) }
        }
        return stride(from: 0, to: characters.count, by: Self.charactersPerLine).map {
            Array(characters[$0 ..< min($0 + Self.charactersPerLine, characters.count)])
        }
    }

    func scene(id: String) -> KnowledgeScene {
        let sceneSteps = steps.map(\.sceneStep)
        return KnowledgeScene(
            id: id,
            height: CGFloat(rows(at: 0).count) * Self.lineHeight + 16 + Self.titleHeight + decodedHeight + 8 + Self.noteHeight,
            steps: sceneSteps
        ) { moment in
            TokenStringDiagramView(diagram: self, moment: moment, beatRanges: sceneSteps[moment.step].beatRanges)
        }
    }
}

extension TokenStringDiagram.Step {
    /// 見出し、行、注記の順に、1つずつ現れる
    fileprivate var sceneStep: SceneStep {
        SceneStep(caption, beats: [SceneBeat(motion: 0.8, text: title)] + lines.map { line in
            // 値の文字列は、項目名と意味に比べて読み込まれないため、読む時間に数えない
            let name = line.code.split(separator: ":").first.map(String.init) ?? line.code
            return SceneBeat(motion: 0.8, text: name.filter { !" {\"".contains($0) } + line.meaning, spokenText: "\(line.code)、\(line.meaning)")
        } + (note.isEmpty ? [] : [SceneBeat(motion: 0.5, text: note)]))
    }
}

private struct TokenStringDiagramView: View {
    let diagram: TokenStringDiagram
    let moment: SceneMoment
    let beatRanges: [ClosedRange<Double>]

    private var step: TokenStringDiagram.Step { diagram.steps[moment.step] }

    /// 見出し、行、注記の順に数えた動きの進み具合
    private func progress(ofBeat index: Int) -> Double { moment.progress.part(beatRanges[index]) }

    private var noteProgress: Double { step.note.isEmpty ? 0 : progress(ofBeat: step.lines.count + 1) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            token
            Text(step.title)
                .font(.system(size: 12, weight: .semibold))
                .frame(height: TokenStringDiagram.titleHeight)
                .opacity(progress(ofBeat: 0).part(0, 0.4))
            decoded
            Text(step.note)
                .font(.system(size: 11, weight: .medium))
                .lineLimit(step.note.lineCount)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .frame(height: TokenStringDiagram.noteHeight)
                .noteBackground(step.tone.color)
                .padding(.top, 8)
                .opacity(noteProgress)
        }
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private var token: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(diagram.rows(at: moment.step).enumerated()), id: \.offset) { _, row in
                HStack(spacing: 0) {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, item in
                        Text(String(item.character))
                            .fontWeight(item.isChanged ? .heavy : nil)
                            .frame(height: TokenStringDiagram.lineHeight)
                            .background(item.isChanged ? DiagramTone.failure.color.opacity(0.7 * progress(ofBeat: 0)) : item.part.map(background) ?? .clear)
                    }
                }
            }
        }
        .font(.system(size: 11, design: .monospaced))
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 8))
    }

    private var decoded: some View {
        let color = step.part.map { diagram.parts[$0].color }
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(step.lines.enumerated()), id: \.offset) { index, line in
                HStack(spacing: 6) {
                    Text(line.code)
                        .font(.system(size: 11.5, design: .monospaced))
                        .padding(.horizontal, line.part == nil ? 0 : 5)
                        .background((line.part.map { diagram.parts[$0].color } ?? .clear).opacity(0.3), in: .rect(cornerRadius: 3))
                    Spacer(minLength: 0)
                    Text(line.meaning).font(.system(size: 11, weight: .semibold)).foregroundStyle(color.map(AnyShapeStyle.init) ?? AnyShapeStyle(.secondary))
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(height: TokenStringDiagram.lineHeight)
                .opacity(progress(ofBeat: index + 1).part(0, 0.6))
            }
        }
        .padding(8)
        .frame(maxWidth: .infinity, minHeight: diagram.decodedHeight, maxHeight: diagram.decodedHeight, alignment: .topLeading)
        .background((color ?? .primary).opacity(color == nil ? 0.05 : 0.12), in: .rect(cornerRadius: 8))
        .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(color ?? .clear) }
        .opacity(progress(ofBeat: 0).part(0, 0.4))
    }

    /// 部分に付ける色。中身を見ている部分を濃く、ほかを薄くする
    private func background(of part: Int) -> Color {
        let color = diagram.parts[part].color
        guard let current = step.part else {
            let line = step.lines.firstIndex { $0.part == part }
            return color.opacity(0.35 * (line.map { progress(ofBeat: $0 + 1) } ?? 1))
        }
        if step.tampered != nil, part == diagram.parts.count - 1 { return DiagramTone.failure.color.opacity(0.12 + 0.3 * noteProgress) }
        return color.opacity(part == current ? 0.42 : 0.1)
    }
}

extension TokenStringDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(parts: field("parts"), steps: field.list("steps"))
        try field.check("part", steps.flatMap { step in ([step.part] + step.lines.map(\.part)).compactMap(\.self) }, in: parts.indices)
    }
}

extension TokenStringDiagram.Part: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(text: field("text"), color: field("color", in: Color.diagramColors))
    }
}

extension TokenStringDiagram.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), title: field("title"), lines: field("lines"))
        try field.update(&part, "part")
        try field.update(&note, "note")
        try field.update(&tone, "tone")
        try field.update(&tampered, "tampered")
    }
}

extension TokenStringDiagram.Line: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(code: field("code"), meaning: field("meaning"))
        try field.update(&part, "part")
    }
}
