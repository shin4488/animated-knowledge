import Foundation
import Testing
import KnowledgeCore

@MainActor
struct TopicOrderStoreTests {
    private let standard = ["a", "b", "c"]

    @Test func 並び替えた順番を起動をまたいで保ち標準に戻せる() throws {
        try withDefaults { defaults in
            #expect(TopicOrderStore(defaults: defaults).sorted(standard) == standard)

            TopicOrderStore(defaults: defaults).save(["c", "a", "b"], standardIDs: standard)
            #expect(TopicOrderStore(defaults: defaults).isCustomized)
            #expect(TopicOrderStore(defaults: defaults).sorted(standard) == ["c", "a", "b"])

            TopicOrderStore(defaults: defaults).reset()
            #expect(!TopicOrderStore(defaults: defaults).isCustomized)
            #expect(TopicOrderStore(defaults: defaults).sorted(standard) == standard)
        }
    }

    @Test func 更新で増えたテーマは最後に置きなくなったテーマは除く() throws {
        try withDefaults { defaults in
            let store = TopicOrderStore(defaults: defaults)
            store.save(["c", "a", "b"], standardIDs: standard)
            #expect(store.sorted(["new", "a", "c"]) == ["c", "a", "new"])
        }
    }

    @Test func 手で標準の順番に戻すと以後の標準の変更に従う() throws {
        try withDefaults { defaults in
            let store = TopicOrderStore(defaults: defaults)
            store.save(["b", "a", "c"], standardIDs: standard)
            store.save(standard, standardIDs: standard)
            #expect(!store.isCustomized)
            #expect(store.sorted(["new", "a", "b", "c"]) == ["new", "a", "b", "c"])
        }
    }

    private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let suite = "TopicOrderStoreTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(defaults)
    }
}
