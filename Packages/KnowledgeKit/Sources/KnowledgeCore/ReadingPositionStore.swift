import Foundation
import Observation

/// テーマごとの、前回読んだ節
@MainActor
@Observable
public final class ReadingPositionStore {
    private static let key = "readingPositions"
    @ObservationIgnored private let defaults: UserDefaults
    private var positions: [String: String]

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        positions = defaults.dictionary(forKey: Self.key) as? [String: String] ?? [:]
    }

    /// 前回読んだ節。更新で見出しが変わり、記事にない節になっていれば nil を返す
    public func section(in article: Article) -> ArticleSection? {
        article.sections.first { $0.id == positions[article.id] }
    }

    public func save(sectionID: String, articleID: String) {
        guard positions[articleID] != sectionID else { return }
        positions[articleID] = sectionID
        defaults.set(positions, forKey: Self.key)
    }
}
