import Foundation
import Testing
import KnowledgeCore

struct TopicLinkTests {
    private func article(_ body: String) throws -> Article {
        try ArticleParser.parse(id: "http", markdown: "# 題名\n\n概要。\n\n## 節\n\n" + body)
    }

    @Test func ページのあるテーマへのリンクだけを残す() throws {
        let article = try article("[DNS](topic:dns)と[CDN](topic:cdn)と[RFC](https://example.com/rfc)")
            .removingTopicLinks(except: ["dns"])
        guard case .paragraph(let text) = article.sections[0].blocks[0] else {
            Issue.record("段落にならなかった")
            return
        }
        #expect(String(text.characters) == "DNSとCDNとRFC")
        #expect(text.runs.compactMap(\.link?.absoluteString) == ["topic:dns", "https://example.com/rfc"])
    }

    @Test func 段落以外の部品にあるリンクも扱う() throws {
        let article = try article("""
        ### [a](topic:a)

        - [b](topic:b)

        | [c](topic:c) |
        | --- |
        | [d](topic:d) |

        > [e](topic:e)
        >
        > - [f](topic:f)
        """)
        #expect(article.linkedTopicIDs == ["a", "b", "c", "d", "e", "f"])
        #expect(article.removingTopicLinks(except: ["d", "f"]).linkedTopicIDs == ["d", "f"])
    }

    @Test func テーマへのリンクだけからIDを取り出す() throws {
        #expect(TopicLink.topicID(in: try #require(URL(string: "topic:reverse-proxy"))) == "reverse-proxy")
        #expect(TopicLink.topicID(in: try #require(URL(string: "https://example.com/topic:dns"))) == nil)
    }
}
