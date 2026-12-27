import Foundation
import KnowledgeCore
import KnowledgeUI

/// ソフトウェアエンジニア向けのアプリに載せるテーマ。上から順に一覧へ並ぶ
public enum SoftwareCatalog {
    public static func topics() throws -> [KnowledgeTopic] {
        [
            try topic("http", symbolName: "arrow.left.arrow.right", scenes: HTTPScenes.all),
            try topic("dns", symbolName: "magnifyingglass", scenes: DNSScenes.all),
            try topic("tcp", symbolName: "point.3.connected.trianglepath.dotted", scenes: TCPScenes.all),
            try topic("tls", symbolName: "lock", scenes: TLSScenes.all),
            try topic("proxy", symbolName: "arrow.triangle.branch", scenes: ProxyScenes.all),
            try topic("cdn", symbolName: "globe.asia.australia", scenes: CDNScenes.all),
            try topic("vpc", symbolName: "network", scenes: VPCScenes.all),
            try topic("symmetric-encryption", symbolName: "key", scenes: SymmetricEncryptionScenes.all),
            try topic("public-key", symbolName: "signature", scenes: PublicKeyScenes.all),
            try topic("cookie", symbolName: "tag", scenes: CookieScenes.all),
            try topic("cors", symbolName: "macwindow.on.rectangle", scenes: CORSScenes.all),
            try topic("auth", symbolName: "person.badge.key", scenes: AuthScenes.all),
            try topic("oauth", symbolName: "person.crop.circle.badge.checkmark", scenes: OAuthScenes.all),
            try topic("jwt", symbolName: "text.badge.checkmark", scenes: JWTScenes.all),
            try topic("passkey", symbolName: "key.horizontal", scenes: PasskeyScenes.all),
            try topic("sql-injection", symbolName: "character.cursor.ibeam", scenes: SQLInjectionScenes.all),
            try topic("xss", symbolName: "chevron.left.forwardslash.chevron.right", scenes: XSSScenes.all),
            try topic("csrf", symbolName: "person.fill.questionmark", scenes: CSRFScenes.all),
            try topic("ssrf", symbolName: "server.rack", scenes: SSRFScenes.all),
            try topic("dns-poisoning", symbolName: "exclamationmark.magnifyingglass", scenes: DNSPoisoningScenes.all),
            try topic("async-js", symbolName: "timer", scenes: AsyncJSScenes.all),
            try topic("react-rendering", symbolName: "square.stack.3d.up", scenes: ReactRenderingScenes.all),
            try topic("database-index", symbolName: "list.number", scenes: DatabaseIndexScenes.all),
            try topic("transaction", symbolName: "cylinder.split.1x2", scenes: TransactionScenes.all),
            try topic("uuid", symbolName: "number", scenes: UUIDScenes.all),
            try topic("cache", symbolName: "memorychip", scenes: CacheScenes.all),
            try topic("message-queue", symbolName: "tray.full", scenes: MessageQueueScenes.all),
            try topic("git", symbolName: "arrow.triangle.merge", scenes: GitScenes.all),
            try topic("docker", symbolName: "shippingbox", scenes: DockerScenes.all),
            try topic("ai-agent", symbolName: "arrow.triangle.2.circlepath", scenes: AIAgentScenes.all),
            try topic("rag", symbolName: "text.magnifyingglass", scenes: RAGScenes.all),
            try topic("formal-methods", symbolName: "checkmark.seal", scenes: FormalMethodsScenes.all),
        ]
    }

    private static func topic(_ id: String, symbolName: String, scenes: [KnowledgeScene]) throws -> KnowledgeTopic {
        guard let url = Bundle.module.url(forResource: id, withExtension: "md", subdirectory: "Articles") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let article = try ArticleParser.parse(id: id, markdown: String(contentsOf: url, encoding: .utf8))
        return KnowledgeTopic(article: article, symbolName: symbolName, scenes: scenes)
    }
}
