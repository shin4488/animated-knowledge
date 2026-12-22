import KnowledgeCore
import SwiftUI

/// 記事に差し込むアニメーション。`content` は、渡された時点の図を返す
public struct KnowledgeScene: Identifiable, Sendable {
    public let id: String
    public let timeline: SceneTimeline
    public let height: CGFloat
    let content: @MainActor (SceneMoment) -> AnyView

    public init(
        id: String,
        height: CGFloat,
        steps: [SceneStep],
        @ViewBuilder content: @escaping @MainActor (SceneMoment) -> some View
    ) {
        self.id = id
        self.height = height
        timeline = SceneTimeline(steps: steps)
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
    public let article: Article
    public let symbolName: String
    public let scenes: [KnowledgeScene]

    public var id: String { article.id }

    public init(article: Article, symbolName: String, scenes: [KnowledgeScene]) {
        self.article = article
        self.symbolName = symbolName
        self.scenes = scenes
    }

    func scene(id: String) -> KnowledgeScene? { scenes.first { $0.id == id } }
}
