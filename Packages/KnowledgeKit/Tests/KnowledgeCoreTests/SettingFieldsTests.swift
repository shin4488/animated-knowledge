import Foundation
import KnowledgeCore
import Testing

struct SettingFieldsTests {
    private struct Shape: SettingValue, Equatable {
        enum Style: String, Decodable { case box, note }
        var name: String
        var side = 1
        var style = Style.box
        var weight = 0.5

        init(name: String, side: Int = 1, style: Style = .box, weight: Double = 0.5) {
            (self.name, self.side, self.style, self.weight) = (name, side, style, weight)
        }

        init(_ field: SettingFields) throws {
            try self.init(name: field("name"))
            try field.update(&side, "side")
            try field.update(&style, "style")
            try field.update(&weight, "weight", in: ["light": 0.1, "heavy": 0.9])
        }
    }

    private func read(_ text: String) throws -> [Shape] {
        let url = URL.temporaryDirectory.appending(path: "\(UUID()).json5")
        try text.write(to: url, atomically: true, encoding: .utf8)
        defer { try? FileManager.default.removeItem(at: url) }
        return try SettingFile.read([Shape].self, from: url)
    }

    /// 失敗の説明から、毎回変わるファイル名を除いたもの
    private func failure(_ text: String) -> String? {
        do {
            _ = try read(text)
            return nil
        } catch {
            return String("\(error)".drop { $0 != " " }.dropFirst())
        }
    }

    @Test func コメントを書け省いた項目は初期値になる() throws {
        let shapes = try read("""
        [
          // 根拠や理由を書く
          {name: "a"},
          {name: "b", side: 3, style: "note", weight: "heavy"},
        ]
        """)
        #expect(shapes == [Shape(name: "a"), Shape(name: "b", side: 3, style: .note, weight: 0.9)])
    }

    @Test("書き間違いは、場所と直し方が分かる", arguments: [
        ("[{name: \"a\"}, {side: 1}]", "[1]: 項目 name が必要です"),
        ("[{name: \"a\", sise: 1}]", "[0]: 知らない項目 sise があります。使えるのは name、side、style、weight"),
        ("[{name: \"a\", weight: \"thin\"}]", "[0].weight: 「thin」は使えません。使えるのは heavy、light"),
    ])
    func reportsMistakes(text: String, expected: String) {
        #expect(failure(text) == expected)
    }

    @Test func 種類の違う値と書式の誤りも場所が分かる() throws {
        #expect(try #require(failure("[{name: \"a\", side: \"x\"}]")).hasPrefix("[0].side: "))
        #expect(try #require(failure("[{name: \"a\", style: \"round\"}]")).hasPrefix("[0].style: "))
        #expect(try #require(failure("[\n  {name: \"a\"}\n  {name: \"b\"}\n]")).contains("line 3"))
    }
}
