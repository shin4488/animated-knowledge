import Foundation
import KnowledgeCore
import KnowledgeUI
import SwiftUI
import Testing

struct KnowledgeCatalogTests {
    private struct Dots: DiagramSetting {
        let count: Int

        init(_ field: SettingFields) throws { count = try field("count") }

        func scene(id: String) -> KnowledgeScene {
            KnowledgeScene(id: id, height: 10, steps: (0..<count).map { SceneStep("\($0)", motion: 1) }) { _ in EmptyView() }
        }
    }

    private func catalog(scenes: String = "[]", summary: String = "概要。") throws -> KnowledgeCatalog {
        let directory = URL.temporaryDirectory.appending(path: "\(UUID())")
        for name in ["Articles", "Scenes"] {
            try FileManager.default.createDirectory(at: directory.appending(path: name), withIntermediateDirectories: true)
        }
        try """
        {tags: ["甲", "乙"], topics: [{id: "b", symbol: "circle", tags: ["乙"]}, {id: "a", symbol: "square", tags: ["甲", "乙"]}]}
        """.write(to: directory.appending(path: "catalog.json5"), atomically: true, encoding: .utf8)
        for id in ["a", "b"] {
            try "# \(id)\n\n\(summary)\n\n## 節\n\n![図](scene:dots)\n".write(to: directory.appending(path: "Articles/\(id).md"), atomically: true, encoding: .utf8)
        }
        try scenes.write(to: directory.appending(path: "Scenes/a.json5"), atomically: true, encoding: .utf8)
        return try KnowledgeCatalog(directory: directory, diagrams: ["dots": Dots.self])
    }

    @Test func 一覧は書いた順に並ぶ() throws {
        let catalog = try catalog()
        #expect(catalog.tags == ["甲", "乙"])
        #expect(catalog.topics.map(\.id) == ["b", "a"])
        #expect(catalog.topics.map(\.symbolName) == ["circle", "square"])
        #expect(catalog.topics.map(\.tags) == [["乙"], ["甲", "乙"]])
    }

    @Test func アニメーションは使うときに読む() throws {
        // b の設定ファイルはないが、使うまでは失敗しない
        let topics = try catalog(scenes: "[{id: \"dots\", kind: \"dots\", count: 2}]").topics
        let scenes = try topics[1].scenes()
        #expect(scenes.map(\.id) == ["dots"])
        #expect(scenes.map(\.timeline.steps.count) == [2])
        #expect(throws: (any Error).self) { try topics[0].scenes() }
    }

    @Test("図の書き間違いは、ファイルと場所が分かる", arguments: [
        ("[{id: \"dots\", kind: \"dot\", count: 2}]", "a.json5 [dots].kind: 「dot」は使えません。使えるのは dots"),
        ("[{id: \"dots\", kind: \"dots\", count: 2, size: 1}]", "a.json5 [dots]: 知らない項目 size があります。使えるのは count、id、kind"),
    ])
    func reportsMistakes(scenes: String, expected: String) throws {
        let topic = try catalog(scenes: scenes).topics[1]
        #expect(performing: { try topic.scenes() }, throws: { "\($0)" == expected })
    }

    @Test func 記事の書き間違いはどの記事かが分かる() {
        #expect(performing: { try catalog(summary: "") }, throws: { "\($0)" == "b.md: missingSummary" })
    }
}
