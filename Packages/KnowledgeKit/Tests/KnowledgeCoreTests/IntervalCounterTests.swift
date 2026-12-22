import Foundation
import Testing
import KnowledgeCore

@MainActor
struct IntervalCounterTests {
    @Test func 決めた回数に達するまでを起動をまたいで数える() throws {
        let suite = "IntervalCounterTests"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        func counter() -> IntervalCounter { IntervalCounter(key: "count", interval: 3, defaults: defaults) }

        counter().increment()
        #expect(!counter().isNextDue)
        counter().increment()
        #expect(counter().isNextDue)
        #expect(!counter().isDue)
        counter().increment()
        #expect(counter().isDue)

        // 行えないまま数え続けても、達した状態のまま残る
        counter().increment()
        #expect(counter().isDue)

        counter().reset()
        #expect(!counter().isDue)
        #expect(!counter().isNextDue)
    }
}
