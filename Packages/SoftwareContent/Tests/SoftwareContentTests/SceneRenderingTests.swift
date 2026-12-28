import KnowledgeCore
import KnowledgeUI
import SoftwareContent
import SwiftUI
import XCTest

/// すべてのアニメーションを、最初から最後まで1秒ごとに描画できるか確かめる。
/// 描画はプロセスごとに1つずつしか進まない。`swift test --parallel` が XCTest のテストを別々のプロセスで同時に動かすため、4つに分ける
@MainActor
final class SceneRenderingTests: XCTestCase {
    func test1() throws { try render(part: 0) }
    func test2() throws { try render(part: 1) }
    func test3() throws { try render(part: 2) }
    func test4() throws { try render(part: 3) }

    private func render(part: Int) throws {
        let scenes = try SoftwareCatalog.load().topics.flatMap { try $0.scenes() }
        for scene in stride(from: part, to: scenes.count, by: 4).map({ scenes[$0] }) {
            for time in Array(stride(from: 0, to: scene.timeline.duration, by: 1)) + [scene.timeline.duration] {
                let renderer = ImageRenderer(content: scene.stage(at: scene.timeline.moment(at: time)).frame(width: 319))
                XCTAssertNotNil(renderer.cgImage, "\(scene.id): \(time)秒")
            }
        }
    }
}
