import Foundation
import KnowledgeCore
import KnowledgeUI

/// ソフトウェアエンジニア向けのアプリに載せるテーマ。上から順に一覧へ並ぶ
public enum SoftwareCatalog {
    /// 一覧を絞り込むタグ。書いた順に並ぶ
    private enum Tag: String, CaseIterable {
        case network = "ネットワーク"
        case browser = "ブラウザ"
        case authentication = "認証"
        case security = "セキュリティ"
        case cryptography = "暗号"
        case backend = "バックエンド"
        case data = "データ基盤"
        case programming = "プログラミングと設計"
        case tools = "開発ツール"
        case ai = "AI"
    }

    public static let tags = Tag.allCases.map(\.rawValue)

    public static func topics() throws -> [KnowledgeTopic] {
        [
            try topic("http", symbolName: "arrow.left.arrow.right", tags: [.network], scenes: HTTPScenes.all),
            try topic("dns", symbolName: "magnifyingglass", tags: [.network], scenes: DNSScenes.all),
            try topic("dns-poisoning", symbolName: "exclamationmark.magnifyingglass", tags: [.network, .security], scenes: DNSPoisoningScenes.all),
            try topic("tcp", symbolName: "point.3.connected.trianglepath.dotted", tags: [.network], scenes: TCPScenes.all),
            try topic("tls", symbolName: "lock", tags: [.network, .cryptography], scenes: TLSScenes.all),
            try topic("proxy", symbolName: "arrow.triangle.branch", tags: [.network], scenes: ProxyScenes.all),
            try topic("cdn", symbolName: "globe.asia.australia", tags: [.network], scenes: CDNScenes.all),
            try topic("vpc", symbolName: "network", tags: [.network], scenes: VPCScenes.all),
            try topic("symmetric-encryption", symbolName: "key", tags: [.cryptography], scenes: SymmetricEncryptionScenes.all),
            try topic("public-key", symbolName: "signature", tags: [.cryptography], scenes: PublicKeyScenes.all),
            try topic("cookie", symbolName: "tag", tags: [.browser, .authentication], scenes: CookieScenes.all),
            try topic("cors", symbolName: "macwindow.on.rectangle", tags: [.browser], scenes: CORSScenes.all),
            try topic("auth", symbolName: "person.badge.key", tags: [.authentication], scenes: AuthScenes.all),
            try topic("oauth", symbolName: "person.crop.circle.badge.checkmark", tags: [.authentication], scenes: OAuthScenes.all),
            try topic("jwt", symbolName: "text.badge.checkmark", tags: [.authentication, .cryptography], scenes: JWTScenes.all),
            try topic("passkey", symbolName: "key.horizontal", tags: [.authentication, .cryptography], scenes: PasskeyScenes.all),
            try topic("sql-injection", symbolName: "character.cursor.ibeam", tags: [.security, .backend], scenes: SQLInjectionScenes.all),
            try topic("xss", symbolName: "chevron.left.forwardslash.chevron.right", tags: [.security, .browser], scenes: XSSScenes.all),
            try topic("csrf", symbolName: "person.fill.questionmark", tags: [.security, .browser], scenes: CSRFScenes.all),
            try topic("ssrf", symbolName: "server.rack", tags: [.security, .backend], scenes: SSRFScenes.all),
            try topic("pass-by-value", symbolName: "doc.on.doc", tags: [.programming], scenes: PassByValueScenes.all),
            try topic("object-oriented", symbolName: "cube", tags: [.programming], scenes: ObjectOrientedScenes.all),
            try topic("design-patterns", symbolName: "square.grid.2x2", tags: [.programming], scenes: DesignPatternsScenes.all),
            try topic("async-js", symbolName: "timer", tags: [.browser, .programming], scenes: AsyncJSScenes.all),
            try topic("react-rendering", symbolName: "square.stack.3d.up", tags: [.browser], scenes: ReactRenderingScenes.all),
            try topic("database-index", symbolName: "list.number", tags: [.backend], scenes: DatabaseIndexScenes.all),
            try topic("transaction", symbolName: "cylinder.split.1x2", tags: [.backend], scenes: TransactionScenes.all),
            try topic("uuid", symbolName: "number", tags: [.backend], scenes: UUIDScenes.all),
            try topic("cache", symbolName: "memorychip", tags: [.backend], scenes: CacheScenes.all),
            try topic("message-queue", symbolName: "tray.full", tags: [.backend], scenes: MessageQueueScenes.all),
            try topic("oltp-olap", symbolName: "tablecells", tags: [.backend, .data], scenes: OLTPOLAPScenes.all),
            try topic("cdc", symbolName: "list.bullet.rectangle", tags: [.backend, .data], scenes: CDCScenes.all),
            try topic("dbt", symbolName: "flowchart", tags: [.data], scenes: DBTScenes.all),
            try topic("semantic-layer", symbolName: "ruler", tags: [.data, .ai], scenes: SemanticLayerScenes.all),
            try topic("git", symbolName: "arrow.triangle.merge", tags: [.tools], scenes: GitScenes.all),
            try topic("docker", symbolName: "shippingbox", tags: [.tools], scenes: DockerScenes.all),
            try topic("ai-agent", symbolName: "arrow.triangle.2.circlepath", tags: [.ai], scenes: AIAgentScenes.all),
            try topic("mcp", symbolName: "cable.connector", tags: [.ai], scenes: MCPScenes.all),
            try topic("rag", symbolName: "text.magnifyingglass", tags: [.ai], scenes: RAGScenes.all),
            try topic("formal-methods", symbolName: "checkmark.seal", tags: [.programming], scenes: FormalMethodsScenes.all),
        ]
    }

    private static func topic(_ id: String, symbolName: String, tags: [Tag], scenes: [KnowledgeScene]) throws -> KnowledgeTopic {
        guard let url = Bundle.module.url(forResource: id, withExtension: "md", subdirectory: "Articles") else {
            throw CocoaError(.fileNoSuchFile)
        }
        let article = try ArticleParser.parse(id: id, markdown: String(contentsOf: url, encoding: .utf8))
        return KnowledgeTopic(article: article, symbolName: symbolName, scenes: scenes, tags: tags.map(\.rawValue))
    }
}
