import KnowledgeCore
import SwiftUI

/// テーマの一覧から記事を開く、アプリの最初の画面。広告と設定はアプリごとに用意して渡す
public struct KnowledgeRootView<Banner: View, Settings: View>: View {
    private let title: String
    private let topics: [KnowledgeTopic]
    private let banner: () -> Banner
    private let settings: () -> Settings
    @State private var positions = ReadingPositionStore()
    @State private var showsSettings = false

    public init(
        title: String,
        topics: [KnowledgeTopic],
        @ViewBuilder banner: @escaping () -> Banner,
        @ViewBuilder settings: @escaping () -> Settings
    ) {
        self.title = title
        self.topics = topics
        self.banner = banner
        self.settings = settings
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(topics) { topic in
                        NavigationLink(value: topic.id) {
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
            .navigationDestination(for: String.self) { id in
                if let topic = topics.first(where: { $0.id == id }) {
                    ArticleView(topic: topic, positions: positions, footer: banner)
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
                    Label("前回：\(lastSection.title)", systemImage: "bookmark")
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
