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
    case cards([PracticeCard])

    var sceneID: String? {
        if case .scene(let id, _) = self { id } else { nil }
    }
}

/// 「実務で使う」のカード。1枚に、1つの問題とその防ぎ方などをまとめる
public struct PracticeCard: Sendable, Equatable {
    public struct Item: Sendable, Equatable {
        public let label: String
        public let text: AttributedString
        public var role: Role { Role(label: label) }

        public init(label: String, text: AttributedString) {
            self.label = label
            self.text = text
        }
    }

    /// 項目の役割。見出しの言葉で決まり、印と色を付けて見分けやすくする
    public enum Role: Sendable {
        case problem, avoid, solution, other

        init(label: String) {
            self = switch label {
            case "起きること": .problem
            case "避ける": .avoid
            case "防ぎ方", "直し方", "すること": .solution
            default: .other
            }
        }
    }

    /// 最初の項目を、カードの題名として表示する
    public let items: [Item]
}
