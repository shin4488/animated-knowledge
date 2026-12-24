import Foundation
import Observation

/// テーマごとに前回読んだ節を保持する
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

    /// `onlyForward` なら、保存済みの節より前の節では上書きしない
    public func save(_ section: ArticleSection, in article: Article, onlyForward: Bool) {
        let ids = article.sections.map(\.id)
        let saved = ids.firstIndex { $0 == positions[article.id] }
        guard let index = ids.firstIndex(of: section.id), index != saved else { return }
        if onlyForward, let saved, index < saved { return }
        positions[article.id] = section.id
        defaults.set(positions, forKey: Self.key)
    }
}
