import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// コードやメッセージなどの文字列を部分ごとに並べ、説明している部分に色を付ける図
struct MessageDiagram {
    struct Part {
        var name: String
        var lines: [String]
        var color: Color
        /// 行の下に書く、この部分の意味
        var note: String?

        fileprivate var height: CGFloat { CGFloat(lines.count + (note == nil ? 0 : 1)) * MessageDiagram.lineHeight }
    }

    struct Message {
        var title: String
        var parts: [Part]
    }

    struct Step {
        var caption: String
        var message: Int
        /// この段階で説明する部分
        var parts: [Int]
    }

    var messages: [Message]
    var steps: [Step]

    static let titleHeight: CGFloat = 24
    static let lineHeight: CGFloat = 19
    static let messageSpacing: CGFloat = 14

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: CGFloat(messages.count) * (Self.titleHeight + 16) + messages.flatMap(\.parts).reduce(0) { $0 + $1.height }
                + CGFloat(messages.count - 1) * Self.messageSpacing,
            steps: steps.indices.map { index in
                let step = steps[index]
                let parts = step.parts.map { messages[step.message].parts[$0] }
                let isFirst = !steps[..<index].contains { $0.message == step.message }
                // 行は、左から順に、読める速さで現れる
                let length = parts.flatMap(\.lines).reduce(0) { $0 + $1.count }
                func joined(_ texts: [String]) -> String { texts.filter { !$0.isEmpty }.joined(separator: "、") }
                return SceneStep(
                    step.caption, opening: isFirst ? [messages[step.message].title] : [], motion: max(Double(length) / 14, 1.5),
                    text: joined(parts.map(\.name)), lastText: joined(parts.map { $0.note ?? "" }),
                    spokenText: joined(parts.flatMap { [$0.name] + $0.lines + [$0.note ?? ""] })
                )
            },
            captionPositions: steps.map(bottom)
        ) { moment in
            MessageDiagramView(diagram: self, moment: moment)
        }
    }

    /// 段階で説明する部分の下端
    private func bottom(of step: Step) -> CGFloat {
        let above = messages[..<step.message].reduce(0) { height, message in
            height + Self.titleHeight + 16 + message.parts.reduce(0) { $0 + $1.height } + Self.messageSpacing
        }
        let parts = messages[step.message].parts
        let last = step.parts.max() ?? parts.count - 1
        return above + Self.titleHeight + 8 + parts[...last].reduce(0) { $0 + $1.height } + (last == parts.count - 1 ? 8 : 0)
    }
}

private struct MessageDiagramView: View {
    let diagram: MessageDiagram
    let moment: SceneMoment

    var body: some View {
        VStack(alignment: .leading, spacing: MessageDiagram.messageSpacing) {
            ForEach(diagram.messages.indices, id: \.self) { index in
                messageView(index)
            }
        }
    }

    private func messageView(_ index: Int) -> some View {
        let message = diagram.messages[index]
        return VStack(alignment: .leading, spacing: 0) {
            Text(message.title)
                .font(.system(size: 13, weight: .semibold))
                .frame(height: MessageDiagram.titleHeight)
            VStack(alignment: .leading, spacing: 0) {
                ForEach(message.parts.indices, id: \.self) { partView(message.parts[$0], message: index, part: $0) }
            }
            .padding(.vertical, 8)
            .background(Color.primary.opacity(0.05))
            .clipShape(.rect(cornerRadius: 8))
        }
    }

    private func partView(_ part: MessageDiagram.Part, message: Int, part partIndex: Int) -> some View {
        let step = diagram.steps.firstIndex { $0.message == message && $0.parts.contains(partIndex) } ?? 0
        let progress = moment.progress(of: step)
        let isCurrent = moment.step == step
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 6) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(Array(part.lines.enumerated()), id: \.offset) { offset, line in
                        // 行ごとに、左から順に現れる
                        let shown = (progress * Double(part.lines.count)).part(Double(offset), Double(offset + 1))
                        Text(line.prefix(Int((Double(line.count) * shown).rounded(.up))))
                            .font(.system(size: 11.5, design: .monospaced))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(height: MessageDiagram.lineHeight)
                    }
                }
                Spacer(minLength: 0)
                Text(part.name)
                    .font(.system(size: 11, weight: .semibold))
                    .frame(height: MessageDiagram.lineHeight)
                    .opacity(progress.part(0, 0.3))
            }
            if let note = part.note {
                Text(note)
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .frame(height: MessageDiagram.lineHeight, alignment: .top)
                    .opacity(progress.part(0.9, 1))
            }
        }
        .padding(.horizontal, 8)
        .background { Rectangle().fill(part.color.opacity(isCurrent ? 0.28 * progress.part(0, 0.3) : progress * 0.1)) }
        .overlay(alignment: .leading) { part.color.frame(width: 3).opacity(progress.part(0, 0.3)) }
    }
}

extension MessageDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(messages: field.list("messages"), steps: field.list("steps"))
        try field.check("message", steps.map(\.message), in: messages.indices)
        for step in steps { try field.check("parts", step.parts, in: messages[step.message].parts.indices) }
    }
}

extension MessageDiagram.Message: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(title: field("title"), parts: field("parts"))
    }
}

extension MessageDiagram.Part: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(name: field("name"), lines: field("lines"), color: field("color", in: Color.diagramColors))
        try field.update(&note, "note")
    }
}

extension MessageDiagram.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), message: field("message"), parts: field("parts"))
    }
}
