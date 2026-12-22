import Foundation

/// 1つのテーマの記事
public struct Article: Identifiable, Sendable, Equatable {
    public let id: String
    public let title: String
    public let summary: String
    public let sections: [ArticleSection]

    /// 記事に出てくるアニメーションの ID。上から順に並ぶ
    public var sceneIDs: [String] {
        sections.flatMap { $0.blocks.compactMap(\.sceneID) }
    }
}

public struct ArticleSection: Identifiable, Sendable, Equatable {
    public let title: String
    public let blocks: [ArticleBlock]

    /// 読んだ位置として端末に保存する。節を足したり並べ替えたりしても別の節を指さないよう、番号ではなく見出しを使う
    public var id: String { title }
}

public enum ArticleBlock: Sendable, Equatable {
    case paragraph(AttributedString)
    case heading(AttributedString)
    case list(items: [AttributedString], isOrdered: Bool)
    case code(String)
    case table(header: [AttributedString], rows: [[AttributedString]])
    case scene(id: String, description: String)
    case practice([ArticleBlock])

    var sceneID: String? {
        if case .scene(let id, _) = self { id } else { nil }
    }
}
