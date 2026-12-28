import KnowledgeCore
import SwiftUI
import Synchronization

/// 記事に差し込むアニメーション。`content` は、渡された時点の図を返す
public struct KnowledgeScene: Identifiable, Sendable {
    public let id: String
    public let timeline: SceneTimeline
    public let height: CGFloat
    /// 段階ごとの、図の上端から説明文を差し込む位置まで。動いている部分のすぐ下にする
    public let captionPositions: [CGFloat]
    let content: @MainActor (SceneMoment) -> AnyView

    /// `captionPositions` を省いたときと、図の高さを超える値のときは、説明文を図の下に置く
    public init(
        id: String,
        height: CGFloat,
        steps: [SceneStep],
        captionPositions: [CGFloat]? = nil,
        @ViewBuilder content: @escaping @MainActor (SceneMoment) -> some View
    ) {
        self.id = id
        self.height = height
        timeline = SceneTimeline(steps: steps)
        precondition(captionPositions == nil || captionPositions?.count == steps.count, "説明文の位置は、段階と同じ数だけ必要")
        self.captionPositions = (captionPositions ?? steps.map { _ in height }).map { min($0, height) }
        self.content = { AnyView(content($0)) }
    }

    @MainActor
    public func stage(at moment: SceneMoment) -> some View {
        content(moment)
            .frame(height: height)
            .frame(maxWidth: .infinity)
    }
}

/// アニメーションの背景。図の中で、下の線を隠すためにも使う
public struct StageBackground: ShapeStyle {
    public init() {}

    public func resolve(in environment: EnvironmentValues) -> Color {
        environment.colorScheme == .dark ? Color(white: 0.11) : .white
    }
}

/// 一覧に並べるテーマ
public struct KnowledgeTopic: Identifiable, Sendable {
    public internal(set) var article: Article
    public let symbolName: String
    /// このテーマに付けたタグ。一覧の絞り込みに使う
    public let tags: [String]
    private let sceneStore: SceneStore

    public var id: String { article.id }

    /// `loadScenes` は、記事に差し込むアニメーションを読む処理。初めて使うときに1度だけ実行する
    public init(article: Article, symbolName: String, tags: [String] = [], loadScenes: @escaping @Sendable () throws -> [KnowledgeScene]) {
        self.article = article
        self.symbolName = symbolName
        self.tags = tags
        sceneStore = SceneStore(load: loadScenes)
    }

    public func scenes() throws -> [KnowledgeScene] { try sceneStore.scenes() }

    func scene(id: String) -> KnowledgeScene? {
        do {
            return try scenes().first { $0.id == id }
        } catch {
            // アニメーションはアプリに同梱しているため、読めないのは設定ファイルの書き間違いのとき。分野ごとのパッケージのテストで検出する
            fatalError("アニメーションを読み込めませんでした: \(error)")
        }
    }
}

private final class SceneStore: Sendable {
    private let load: @Sendable () throws -> [KnowledgeScene]
    private let loaded = Mutex<[KnowledgeScene]?>(nil)

    init(load: @escaping @Sendable () throws -> [KnowledgeScene]) { self.load = load }

    func scenes() throws -> [KnowledgeScene] {
        try loaded.withLock { loaded in
            if let loaded { return loaded }
            let scenes = try load()
            loaded = scenes
            return scenes
        }
    }
}
