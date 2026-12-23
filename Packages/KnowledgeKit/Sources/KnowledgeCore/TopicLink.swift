import Foundation

/// 本文の用語から別のテーマのページへ移るリンク。記事には `[用語](topic:テーマのID)` と書く
public enum TopicLink {
    static let scheme = "topic"

    /// テーマへのリンクなら、そのテーマの ID を返す
    public static func topicID(in url: URL) -> String? {
        guard url.scheme == scheme else { return nil }
        return String(url.absoluteString.dropFirst(scheme.count + 1))
    }
}

extension Article {
    /// 本文からリンクしているテーマの ID
    public var linkedTopicIDs: Set<String> {
        var ids: Set<String> = []
        _ = mappingText { text in
            ids.formUnion(text.runs.compactMap { $0.link.flatMap(TopicLink.topicID) })
            return text
        }
        return ids
    }

    /// ページのないテーマへのリンクを、ふつうの文字に変える
    public func removingTopicLinks(except availableIDs: Set<String>) -> Article {
        mappingText { text in
            var result = text
            for run in text.runs {
                if let id = run.link.flatMap(TopicLink.topicID), !availableIDs.contains(id) {
                    result[run.range].link = nil
                }
            }
            return result
        }
    }

    private func mappingText(_ transform: (AttributedString) -> AttributedString) -> Article {
        Article(id: id, title: title, summary: summary, sections: sections.map { section in
            ArticleSection(title: section.title, blocks: section.blocks.map { $0.mappingText(transform) })
        })
    }
}

extension ArticleBlock {
    fileprivate func mappingText(_ transform: (AttributedString) -> AttributedString) -> ArticleBlock {
        switch self {
        case .paragraph(let text): .paragraph(transform(text))
        case .heading(let text): .heading(transform(text))
        case .list(let items, let isOrdered): .list(items: items.map(transform), isOrdered: isOrdered)
        case .table(let header, let rows): .table(header: header.map(transform), rows: rows.map { $0.map(transform) })
        case .practice(let blocks): .practice(blocks.map { $0.mappingText(transform) })
        case .cards(let cards):
            .cards(cards.map { card in
                PracticeCard(items: card.items.map { PracticeCard.Item(label: $0.label, text: transform($0.text)) })
            })
        case .code, .scene: self
        }
    }
}
