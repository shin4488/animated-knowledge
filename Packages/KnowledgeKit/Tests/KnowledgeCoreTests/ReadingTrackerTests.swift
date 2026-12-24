import Testing
@testable import KnowledgeCore

@MainActor
struct ReadingTrackerTests {
    private typealias BlockID = ReadingTracker.BlockID
    private let tracker = ReadingTracker()

    init() {
        for (section, top) in [(0, 300.0), (1, 1300.0)] {
            tracker.place(BlockID(section: section), top: top)
            tracker.place(BlockID(section: section, index: 1), top: top + 100)
        }
    }

    @Test func 先頭ではどの節にも着いていない() {
        #expect(tracker.scroll(to: 0, width: 400) == nil)
        #expect(tracker.section == nil && tracker.topBlock == nil)
    }

    @Test func 見出しが画面の上のほうに来るとその節を読んでいると見なす() {
        _ = tracker.scroll(to: 1000, width: 400)
        #expect(tracker.section == 0)
        _ = tracker.scroll(to: 1200, width: 400)
        #expect(tracker.section == 1)
        #expect(tracker.topBlock == BlockID(section: 0, index: 1))
        _ = tracker.scroll(to: 1300, width: 400)
        #expect(tracker.topBlock == BlockID(section: 1))
    }

    @Test func 幅が変わると上端にあった部品を返し戻し終えるまで場所を変えない() {
        _ = tracker.scroll(to: 500, width: 400)
        tracker.place(BlockID(section: 1), top: 450)
        #expect(tracker.scroll(to: 500, width: 800) == BlockID(section: 0, index: 1))
        #expect(tracker.scroll(to: 510, width: 800) == nil)
        #expect(tracker.section == 0)

        tracker.restored()
        _ = tracker.scroll(to: 510, width: 800)
        #expect(tracker.section == 1)
    }
}
