import Foundation
import KnowledgeCore

/// アニメーションの図の種類。設定ファイルの `kind` で選ぶ
public protocol DiagramSetting: SettingValue {
    func scene(id: String) -> KnowledgeScene
}

/// 設定ファイルと記事から作る、テーマの一覧。テーマを足すときに Swift のコードを変えずに済むよう、テーマごとの内容はすべてファイルに置く
///
/// | ファイル | 内容 |
/// | --- | --- |
/// | `catalog.json5` | タグとテーマ。書いた順に並ぶ |
/// | `Articles/<テーマのID>.md` | 記事 |
/// | `Scenes/<テーマのID>.json5` | 記事に差し込むアニメーション |
public struct KnowledgeCatalog: Sendable {
    public let tags: [String]
    public let topics: [KnowledgeTopic]

    /// アニメーションは、起動を遅くしないよう、そのテーマを開くときに読む
    public init(directory: URL, diagrams: [String: any DiagramSetting.Type]) throws {
        let file = try SettingFile.read(File.self, from: directory.appending(path: "catalog.json5"))
        tags = file.tags
        topics = try file.topics.map { topic in
            KnowledgeTopic(article: try Self.article(id: topic.id, in: directory), symbolName: topic.symbol, tags: topic.tags) {
                try SettingFile.read([Scene].self, from: directory.appending(path: "Scenes/\(topic.id).json5"), context: [.diagrams: diagrams]).map(\.scene)
            }
        }
    }

    private static func article(id: String, in directory: URL) throws -> Article {
        let url = directory.appending(path: "Articles/\(id).md")
        let markdown = try String(contentsOf: url, encoding: .utf8)
        do {
            return try ArticleParser.parse(id: id, markdown: markdown)
        } catch {
            throw FileReadingError(url, reason: "\(error)")
        }
    }

    private struct File: SettingValue {
        let tags: [String]
        let topics: [Topic]

        init(_ field: SettingFields) throws {
            tags = try field("tags")
            topics = try field("topics")
        }
    }

    private struct Topic: SettingValue {
        let id: String
        /// SF Symbols の名前
        let symbol: String
        let tags: [String]

        init(_ field: SettingFields) throws {
            id = try field("id")
            symbol = try field("symbol")
            tags = try field("tags")
        }
    }

    private struct Scene: SettingValue {
        let scene: KnowledgeScene

        init(_ field: SettingFields) throws {
            scene = try field.diagram().scene(id: field("id"))
        }
    }
}

extension CodingUserInfoKey {
    fileprivate static let diagrams = CodingUserInfoKey(rawValue: "diagrams")!
}

extension SettingFields {
    /// `kind` に書いた種類の図。図の中に別の図を含めるときにも使う
    public func diagram() throws -> any DiagramSetting {
        let kinds: [String: any DiagramSetting.Type] = context(.diagrams) ?? [:]
        return try self("kind", in: kinds).init(self)
    }
}
