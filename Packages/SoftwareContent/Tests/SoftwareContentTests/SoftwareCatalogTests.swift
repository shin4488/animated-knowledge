import AppKit
import KnowledgeCore
import KnowledgeUI
import Testing
import SoftwareContent

@MainActor
struct SoftwareCatalogTests {
    /// 記事からリンクしているが、まだページのない用語。ページを追加したら、ここから消す
    private let plannedTopicIDs: Set = ["property-based-testing", "quic"]

    /// ID を書き間違えるとリンクにならないだけで画面では気付けないため、ここで検出する
    @Test func 用語のリンク先はページがあるか追加予定の用語である() throws {
        let topics = try SoftwareCatalog.load().topics
        let missingIDs = topics.reduce(into: Set<String>()) { $0.formUnion($1.article.linkedTopicIDs) }.subtracting(topics.map(\.id))
        #expect(missingIDs == plannedTopicIDs)
    }

    @Test func すべての記事を読み込め記事のIDが重ならない() throws {
        let ids = try SoftwareCatalog.load().topics.map(\.id)
        #expect(!ids.isEmpty)
        #expect(Set(ids).count == ids.count)
    }

    /// 登録を忘れたテーマは一覧に出ないだけで、ほかのテストでは見つからない
    @Test(arguments: ["Articles", "Scenes"]) func ファイルを置いたテーマはすべて一覧に登録してある(folder: String) throws {
        let directory = URL(filePath: #filePath).appending(path: "../../../Sources/SoftwareContent/\(folder)").standardized
        let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil, options: .skipsHiddenFiles)
            .map { $0.deletingPathExtension().lastPathComponent }
        let unregistered = Set(files).subtracting(try SoftwareCatalog.load().topics.map(\.id))
        #expect(!files.isEmpty)
        #expect(unregistered == [])
    }

    /// 名前を間違えると、一覧のアイコンが出ない
    @Test func テーマのアイコンがSF_Symbolsにある() throws {
        let topics = try SoftwareCatalog.load().topics
        #expect(topics.filter { NSImage(systemSymbolName: $0.symbolName, accessibilityDescription: nil) == nil }.map(\.id) == [])
    }

    @Test func すべてのテーマにタグがありどのタグにもテーマがある() throws {
        let catalog = try SoftwareCatalog.load()
        #expect(catalog.topics.filter(\.tags.isEmpty).map(\.id) == [])
        #expect(Set(catalog.topics.flatMap(\.tags)) == Set(catalog.tags))
    }

    @Test func 記事が使うアニメーションと用意したアニメーションが一致する() throws {
        for topic in try SoftwareCatalog.load().topics {
            let sceneIDs = try topic.scenes().map(\.id)
            #expect(topic.article.sceneIDs == sceneIDs, "\(topic.id)")
        }
    }

    @Test func アニメーションの長さが仕様の範囲に収まる() throws {
        for topic in try SoftwareCatalog.load().topics {
            for scene in try topic.scenes() {
                // 標準の速さ（図の時間の1.1倍）では、約14〜100秒
                #expect((15 ... 110).contains(scene.timeline.duration), "\(topic.id)/\(scene.id): \(scene.timeline.duration)秒")
            }
        }
    }

    @Test func 説明文を図の中か下に置く() throws {
        for scene in try SoftwareCatalog.load().topics.flatMap({ try $0.scenes() }) {
            #expect(scene.captionPositions.allSatisfy { 0 < $0 && $0 <= scene.height }, "\(scene.id): \(scene.captionPositions)")
        }
    }
}
