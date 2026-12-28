import Foundation
import KnowledgeCore
@testable import SoftwareContent
import Testing

/// 図の中で、ほかの部分を指す値の書き間違い。描いても気付きにくいため、読み込むときに失敗にする
struct DiagramSettingTests {
    private func failure<Value: Decodable>(_ type: Value.Type, _ text: String) throws -> String? {
        let url = URL.temporaryDirectory.appending(path: "\(UUID()).json5")
        try text.write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }
        do {
            _ = try SettingFile.read(type, from: url)
            return nil
        } catch {
            return "\(error)"
        }
    }

    @Test("四角の図は、置いていない四角を指せない", arguments: [
        ("[], steps: [{caption: \"\", events: [{link: [\"a\", \"b\"], tone: \"request\"}]}]", nil),
        ("[], steps: [{caption: \"\", events: [{link: [\"a\", \"c\"], tone: \"request\"}]}]", "図にない id を指しています：c"),
        ("[], steps: [{caption: \"\", events: [{together: [{set: \"d\", text: \"\"}]}]}]", "図にない id を指しています：d"),
        ("[[\"a\", \"e\"]], steps: []", "図にない id を指しています：e"),
        ("[[\"a\"]], steps: []", "2つ並べて書きます"),
    ])
    func blockReferences(rest: String, expected: String?) throws {
        let text = "{blocks: [{id: \"a\", text: \"\", x: 0, width: 1, y: 0}, {id: \"b\", text: \"\", x: 0, width: 1, y: 40}], lines: \(rest)}"
        try expect(failure(BlockDiagram.self, text), contains: expected)
    }

    @Test func 四角の図は同じidを2つ置けない() throws {
        let block = "{id: \"a\", text: \"\", x: 0, width: 1, y: 0}"
        try expect(failure(BlockDiagram.self, "{blocks: [\(block), \(block)], steps: []}"), contains: "同じ id が2つあります：a")
    }

    @Test("やり取りの図は、いない参加者を指せない", arguments: [
        ("{message: [0, 1], text: \"\", tone: \"request\"}", nil),
        ("{message: [0, 2], text: \"\", tone: \"request\"}", "参加者の番号が、0〜1の外にあります"),
        ("{note: 2, text: \"\"}", "参加者の番号が、0〜1の外にあります"),
    ])
    func sequenceReferences(event: String, expected: String?) throws {
        let text = "{participants: [\"a\", \"b\"], steps: [{caption: \"\", events: [\(event)]}]}"
        try expect(failure(SequenceDiagram.self, text), contains: expected)
    }

    private func expect(_ failure: String?, contains expected: String?) {
        guard let expected else { #expect(failure == nil); return }
        #expect(failure?.contains(expected) == true, "\(failure ?? "失敗しなかった")")
    }
}
