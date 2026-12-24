import Testing
@testable import KnowledgeCore

@MainActor
struct ReadingTrackerTests {
    private typealias BlockID = ReadingTracker.BlockID
    private let tracker = ReadingTracker(sectionSpacing: 40, blockSpacing: 20)

    init() {
        for (section, top) in [(0, 300.0), (1, 1300.0)] {
            tracker.place(BlockID(section: section), top: top)
            tracker.place(BlockID(section: section, index: 1), top: top + 100)
        }
    }

    @Test func 先頭ではどの節にも着いていない() {
        #expect(tracker.scroll(to: 0, layout: 400) == nil)
        #expect(tracker.section == nil && tracker.topBlock == nil)
    }

    @Test func 見出しが画面の上のほうに来るとその節を読んでいると見なす() {
        _ = tracker.scroll(to: 1000, layout: 400)
        #expect(tracker.section == 0)
        _ = tracker.scroll(to: 1200, layout: 400)
        #expect(tracker.section == 1)
        #expect(tracker.topBlock == BlockID(section: 0, index: 1))
        _ = tracker.scroll(to: 1300, layout: 400)
        #expect(tracker.topBlock == BlockID(section: 1))
    }

    @Test func 一部でも見えている部品のうちいちばん上のものを選ぶ() {
        // 高さ20の部品を、20の間隔で続けて置く
        tracker.place(BlockID(section: 0, index: 2), top: 440)
        tracker.place(BlockID(section: 0, index: 3), top: 480)
        _ = tracker.scroll(to: 440, layout: 400)
        #expect(tracker.topBlock == BlockID(section: 0, index: 2))
        _ = tracker.scroll(to: 459, layout: 400)
        #expect(tracker.topBlock == BlockID(section: 0, index: 2))
        _ = tracker.scroll(to: 461, layout: 400)
        #expect(tracker.topBlock == BlockID(section: 0, index: 3))
    }

    @Test func 先頭を表示しているときは幅が変わっても動かさない() {
        _ = tracker.scroll(to: 0, layout: 400)
        #expect(tracker.scroll(to: 0, layout: 800) == nil)
    }

    @Test func 幅が変わると上端にあった部品を返し戻し終えるまで場所を変えない() {
        _ = tracker.scroll(to: 500, layout: 400)
        tracker.place(BlockID(section: 1), top: 450)
        #expect(tracker.scroll(to: 500, layout: 800) == BlockID(section: 0, index: 1))
        #expect(tracker.scroll(to: 510, layout: 800) == nil)
        #expect(tracker.section == 0)

        tracker.restored()
        _ = tracker.scroll(to: 510, layout: 800)
        #expect(tracker.section == 1)
    }
}
