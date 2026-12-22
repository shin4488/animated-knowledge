import KnowledgeCore
import SwiftUI

/// テーマの一覧から記事を開く、アプリの最初の画面。広告と設定はアプリごとに用意して渡す
public struct KnowledgeRootView<Banner: View, Settings: View>: View {
    private let title: String
    private let topics: [KnowledgeTopic]
    private let banner: () -> Banner
    private let settings: () -> Settings
    @State private var path: [TopicRoute] = []
    @State private var positions = ReadingPositionStore()
    @State private var showsSettings = false

    public init(
        title: String,
        topics: [KnowledgeTopic],
        @ViewBuilder banner: @escaping () -> Banner,
        @ViewBuilder settings: @escaping () -> Settings
    ) {
        self.title = title
        let ids = Set(topics.map(\.id))
        self.topics = topics.map { topic in
            KnowledgeTopic(
                article: topic.article.removingTopicLinks(except: ids.subtracting([topic.id])),
                symbolName: topic.symbolName, scenes: topic.scenes
            )
        }
        self.banner = banner
        self.settings = settings
    }

    public var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(topics) { topic in
                        NavigationLink(value: TopicRoute(topicID: topic.id, resumes: true)) {
                            TopicRow(topic: topic, lastSection: positions.section(in: topic.article))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
                .frame(maxWidth: ReadingLayout.maxWidth)
                .frame(maxWidth: .infinity)
            }
            .safeAreaInset(edge: .bottom, spacing: 0) { banner() }
            .navigationTitle(title)
            .navigationDestination(for: TopicRoute.self) { route in
                if let topic = topics.first(where: { $0.id == route.topicID }) {
                    ArticleView(topic: topic, positions: positions, resumes: route.resumes, footer: banner)
                        .environment(\.openURL, OpenURLAction { url in
                            guard let id = TopicLink.topicID(in: url) else { return .systemAction }
                            path.append(TopicRoute(topicID: id, resumes: false))
                            return .handled
                        })
                }
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("設定", systemImage: "gearshape") { showsSettings = true }
                }
            }
        }
        .sheet(isPresented: $showsSettings) { settings() }
    }
}

private struct TopicRoute: Hashable {
    let topicID: String
    /// 前回読んだ節から始める。用語のリンクから開いたときは、用語の説明がある先頭から始める
    let resumes: Bool
}

enum ReadingLayout {
    /// 横幅の広い画面でも、1行が長くなりすぎない幅にする
    static let maxWidth: CGFloat = 640
}

private struct TopicRow: View {
    let topic: KnowledgeTopic
    let lastSection: ArticleSection?

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: topic.symbolName)
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 36)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(topic.article.title)
                    .font(.headline)
                Text(topic.article.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                Text("\(topic.article.sections.count)節・アニメーション\(topic.scenes.count)本")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if let lastSection {
                    Label("続きから読む：\(lastSection.title)", systemImage: "bookmark")
                        .multilineTextAlignment(.leading)
                        .font(.caption)
                        .foregroundStyle(.tint)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .background(Color.primary.opacity(0.05), in: .rect(cornerRadius: 14))
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
