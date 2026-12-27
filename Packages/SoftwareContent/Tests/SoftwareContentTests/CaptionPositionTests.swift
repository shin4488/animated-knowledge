import CoreGraphics
import Testing
@testable import SoftwareContent

/// 四角の高さは 26
@MainActor
struct CaptionPositionTests {
    private let blocks: [BlockDiagram.Block] = [
        .init(id: "a", text: "A", x: 0, width: 0.3, y: 0),
        .init(id: "b", text: "B", x: 0.5, width: 0.3, y: 60),
        .init(id: "title", text: "見出し", x: 0, width: 0.3, y: 120, style: .label),
        .init(id: "c", text: "C", x: 0, width: 0.3, y: 148),
        .init(id: "note", text: "", x: 0.5, width: 0.3, y: 200, style: .label),
    ]

    private func positions(_ events: [[BlockDiagram.Event]], lines: [(from: String, to: String)] = []) -> [CGFloat] {
        BlockDiagram(blocks: blocks, lines: lines, steps: events.map { .init(caption: "", events: $0) }).captionPositions()
    }

    @Test func 動いている四角のうち最も下の四角の下に置く() {
        #expect(positions([[.mark(["a"], .request)], [.mark(["a", "b"], .request)]]) == [26, 86])
    }

    @Test func 見出しとその四角の間には置かない() {
        #expect(positions([[.text("title", "変わった見出し")]]) == [174])
    }

    @Test func 表示中の矢印の途中には置かない() {
        #expect(positions([[.link(from: "a", to: "b", .request)], [.mark(["a"], .response)]]) == [86, 86])
    }

    @Test func 指す矢印の途中には置かないが指す先が移った後は元の範囲に置ける() {
        #expect(positions([[.point(from: "a", to: "b")], [.mark(["a"], .response)]]) == [86, 86])
        #expect(positions([[.point(from: "b", to: "c")], [.point(from: "b", to: "a")], [.mark(["b"], .response)]]) == [174, 86, 86])
    }

    @Test func 斜めの線の途中には置かないがまっすぐな縦線は分ける() {
        #expect(positions([[.mark(["a"], .request)]], lines: [("a", "b")]) == [86])
        #expect(positions([[.mark(["a"], .request)]], lines: [("a", "c")]) == [26])
    }

    @Test func 表示中の枠の途中には置かない() {
        let diagram = RegionDiagram(
            regions: [.init(title: "枠", x: 0, width: 1, y: 0, height: 100, steps: 1 ... 1)],
            blocks: BlockDiagram(blocks: blocks, steps: [
                .init(caption: "", events: [.mark(["a"], .request)]),
                .init(caption: "", events: [.mark(["a"], .response)]),
            ])
        )
        #expect(diagram.scene(id: "").captionPositions == [26, 100])
    }
}
