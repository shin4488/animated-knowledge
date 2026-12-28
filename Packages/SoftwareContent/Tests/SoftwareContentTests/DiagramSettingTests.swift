import Foundation
import KnowledgeCore
@testable import SoftwareContent
import Testing

/// 図の中で、ほかの部分を指す値の書き間違い。描いても気付きにくいため、読み込むときに失敗にする
struct DiagramSettingTests {
    private func read<Value: Decodable>(_ type: Value.Type, _ text: String) throws -> Value {
        let url = URL.temporaryDirectory.appending(path: "\(UUID()).json5")
        try text.write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }
        return try SettingFile.read(type, from: url)
    }

    /// `expected` が nil のときは、読み込めることを確かめる
    private func expectFailure<Value: Decodable>(_ expected: String?, reading type: Value.Type, _ text: String) {
        var failure: String?
        do { _ = try read(type, text) } catch { failure = "\(error)" }
        if let expected {
            #expect(failure?.contains(expected) == true, "\(failure ?? "失敗しなかった")")
        } else {
            #expect(failure == nil)
        }
    }

    @Test("四角の図は、置いていない四角を指せない", arguments: [
        ("{link: [\"a\", \"b\"], tone: \"request\"}", "[]", nil),
        ("{link: [\"a\", \"c\"], tone: \"request\"}", "[]", "指せない id があります：c"),
        ("{together: [{set: \"d\", text: \"\"}]}", "[]", "指せない id があります：d"),
        ("{run: \"a\"}", "[[\"a\", \"e\"]]", "指せない id があります：e"),
        ("{run: \"a\"}", "[[\"a\"]]", "2つ並べて書きます"),
    ])
    func blockReferences(event: String, lines: String, expected: String?) {
        expectFailure(expected, reading: BlockDiagram.self, """
        {
          blocks: [{id: "a", text: "", x: 0, width: 1, y: 0}, {id: "b", text: "", x: 0, width: 1, y: 40}],
          lines: \(lines), steps: [{caption: "", events: [\(event)]}],
        }
        """)
    }

    @Test func 四角の図は同じidを2つ置けない() {
        let block = "{id: \"a\", text: \"\", x: 0, width: 1, y: 0}"
        expectFailure("同じ id が2つあります：a", reading: BlockDiagram.self, "{blocks: [\(block), \(block)], steps: [{caption: \"\", events: [{run: \"a\"}]}]}")
    }

    @Test func 数は端末の地域に合わせた桁区切りで文字の前に付ける() throws {
        let diagram = try read(BlockDiagram.self, """
        {blocks: [{id: "count", text: "", x: 0, width: 1, y: 0}], steps: [{caption: "", events: [{set: "count", number: 52271, text: "件"}]}]}
        """)
        guard case .text("count", let text, nil) = diagram.steps[0].events[0] else { Issue.record("文字を変える動きではない"); return }
        #expect(text == "\(52271.formatted())件")
    }

    @Test func 実行する行の文字はそのとき四角に出ている文字になる() throws {
        let diagram = try read(BlockDiagram.self, """
        {blocks: [{id: "code", text: "  a = 1", x: 0, width: 1, y: 0, style: "line"}], steps: [
          {caption: "", events: [{run: "code"}, {set: "code", text: "  a = 2"}, {run: "code"}]},
          {caption: "", events: [{run: "code"}]},
          {caption: "", startsNewPage: true, events: [{run: "code"}]},
        ]}
        """)
        let lines = diagram.steps.map { step in step.events.compactMap { if case .run(_, let text) = $0 { text } else { nil } } }
        #expect(lines == [["a = 1", "a = 2"], ["a = 2"], ["a = 1"]])
    }

    @Test("枠の図は、ない段階を指せない", arguments: [
        ("steps: [0, 1], tones: {\"1\": \"request\"}", nil),
        ("steps: [1, 2]", "regions の steps と tones の 2 は使えません。使えるのは 0〜1"),
        ("tones: {\"3\": \"request\"}", "regions の steps と tones の 3 は使えません。使えるのは 0〜1"),
    ])
    func regionReferences(rest: String, expected: String?) {
        expectFailure(expected, reading: RegionDiagram.self, """
        {
          regions: [{title: "", x: 0, width: 1, y: 0, height: 40, \(rest)}],
          blocks: [{id: "a", text: "", x: 0, width: 1, y: 0}],
          steps: [{caption: "", events: [{run: "a"}]}, {caption: "", events: [{run: "a"}]}],
        }
        """)
    }

    @Test("やり取りの図は、いない参加者を指せない", arguments: [
        ("{message: [0, 1], text: \"\", tone: \"request\"}", nil),
        ("{message: [0, 2], text: \"\", tone: \"request\"}", "message の 2 は使えません。使えるのは 0〜1"),
        ("{note: 2, text: \"\"}", "note の 2 は使えません。使えるのは 0〜1"),
    ])
    func sequenceReferences(event: String, expected: String?) {
        expectFailure(expected, reading: SequenceDiagram.self, "{participants: [\"a\", \"b\"], steps: [{caption: \"\", events: [\(event)]}]}")
    }

    @Test("コミットの図は、種類の違うものを指せない", arguments: [
        ("{point: [\"main\"], to: \"b\"}", nil),
        ("{commit: \"main\"}", "指せない id があります：main"),
        ("{point: [\"main\"], to: \"main\"}", "指せない id があります：main"),
        ("{remove: \"a\"}", "指せない id があります：a"),
    ])
    func commitGraphReferences(event: String, expected: String?) {
        expectFailure(expected, reading: CommitGraphDiagram.self, """
        {
          commits: [{id: "a", text: "", x: 0, y: 0}, {id: "b", text: "", x: 0.5, y: 0, parents: ["a"]}],
          refs: [{id: "main", text: "main"}], height: 80, steps: [{caption: "", events: [\(event)]}],
        }
        """)
    }
}
