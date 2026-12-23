import CoreGraphics
import KnowledgeCore
import Testing

struct SceneVisibilityTests {
    @Test("画面に収まるアニメーションは、見えている高さの割合で決まる", arguments: [
        (-100.0, SceneVisibility.shown),
        (80, .shown),
        (120, .partial),
        (240, .partial),
        (260, .hidden),
        (500, .hidden),
        (-480, .shown),
        (-520, .partial),
        (-1000, .hidden),
    ])
    func fitsInViewport(top: Double, expected: SceneVisibility) {
        #expect(SceneVisibility(sceneHeight: 400, viewport: top...(top + 800)) == expected)
    }

    @Test("画面より高いアニメーションは、画面を占める割合で決まる", arguments: [
        (-700.0, SceneVisibility.hidden),
        (-300, .partial),
        (-100, .shown),
        (600, .shown),
        (1500, .partial),
        (1700, .hidden),
    ])
    func tallerThanViewport(top: Double, expected: SceneVisibility) {
        #expect(SceneVisibility(sceneHeight: 2000, viewport: top...(top + 800)) == expected)
    }

    @Test("高さがないときは見えていないとみなす")
    func empty() {
        #expect(SceneVisibility(sceneHeight: 0, viewport: 0...800) == .hidden)
        #expect(SceneVisibility(sceneHeight: 400, viewport: 0...0) == .hidden)
    }
}
