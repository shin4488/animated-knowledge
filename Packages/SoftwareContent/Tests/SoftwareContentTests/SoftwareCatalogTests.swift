import Foundation
import KnowledgeCore
import KnowledgeUI
import SwiftUI
import Testing
import SoftwareContent

@MainActor
struct SoftwareCatalogTests {
    /// 記事からリンクしているが、まだページのない用語。ページを追加したら、ここから消す
    private let plannedTopicIDs: Set = ["property-based-testing", "quic"]

    /// ID を書き間違えるとリンクにならないだけで画面では気付けないため、ここで検出する
    @Test func 用語のリンク先はページがあるか追加予定の用語である() throws {
        let topics = try SoftwareCatalog.topics()
        let missingIDs = topics.reduce(into: Set<String>()) { $0.formUnion($1.article.linkedTopicIDs) }.subtracting(topics.map(\.id))
        #expect(missingIDs == plannedTopicIDs)
    }

    @Test func すべての記事を読み込め記事のIDが重ならない() throws {
        let ids = try SoftwareCatalog.topics().map(\.id)
        #expect(!ids.isEmpty)
        #expect(Set(ids).count == ids.count)
    }

    @Test func 記事が使うアニメーションと用意したアニメーションが一致する() throws {
        for topic in try SoftwareCatalog.topics() {
            #expect(topic.article.sceneIDs == topic.scenes.map(\.id), "\(topic.id)")
        }
    }

    @Test func すべてのアニメーションを最初から最後まで描画できる() throws {
        for scene in try SoftwareCatalog.topics().flatMap(\.scenes) {
            for time in Array(stride(from: 0, to: scene.timeline.duration, by: 1)) + [scene.timeline.duration] {
                let renderer = ImageRenderer(content: scene.stage(at: scene.timeline.moment(at: time)).frame(width: 319))
                #expect(renderer.cgImage != nil, "\(scene.id): \(time)秒")
            }
        }
    }

    @Test func アニメーションの長さが仕様の範囲に収まる() throws {
        for topic in try SoftwareCatalog.topics() {
            for scene in topic.scenes {
                #expect((15 ... 110).contains(scene.timeline.duration), "\(topic.id)/\(scene.id): \(scene.timeline.duration)秒")
            }
        }
    }

    @Test func 説明文を図の中か下に置く() throws {
        for scene in try SoftwareCatalog.topics().flatMap(\.scenes) {
            #expect(scene.captionPositions.allSatisfy { 0 < $0 && $0 <= scene.height }, "\(scene.id): \(scene.captionPositions)")
        }
    }
}
