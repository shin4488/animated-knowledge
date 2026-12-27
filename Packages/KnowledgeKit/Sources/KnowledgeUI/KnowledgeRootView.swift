import KnowledgeCore
import SwiftUI

/// テーマの一覧から記事を開く、アプリの最初の画面。広告と設定はアプリごとに用意して渡す
public struct KnowledgeRootView<Banner: View, Settings: View>: View {
    private let title: String
    private let topics: [KnowledgeTopic]
    private let tags: [String]
    private let onEvent: @MainActor (KnowledgeEvent) -> Void
    private let beforeOpeningTopic: @MainActor () async -> Void
    private let banner: () -> Banner
    private let settings: () -> Settings
    @State private var path: [TopicRoute] = []
    @State private var positions = ReadingPositionStore()
    @State private var order = TopicOrderStore()
    @State private var showsSettings = false
    @State private var showsOrder = false
    @State private var selectedTag: String?
    @State private var listPosition = ScrollPosition(edge: .top)

    /// `tags` は、一覧の絞り込みに使うタグ。配列の順に、一覧の上に並べる。
    /// `onEvent` は、利用者の閲覧操作を受け取る処理。
    /// `beforeOpeningTopic` は、一覧からテーマを選んだ後、ページを開く前に実行して完了を待つ処理
    public init(
        title: String,
        topics: [KnowledgeTopic],
        tags: [String] = [],
        onEvent: @escaping @MainActor (KnowledgeEvent) -> Void = { _ in },
        beforeOpeningTopic: @escaping @MainActor () async -> Void = {},
        @ViewBuilder banner: @escaping () -> Banner,
        @ViewBuilder settings: @escaping () -> Settings
    ) {
        self.title = title
        self.tags = tags
        let ids = Set(topics.map(\.id))
        self.topics = topics.map { topic in
            KnowledgeTopic(
                article: topic.article.removingTopicLinks(except: ids.subtracting([topic.id])),
                symbolName: topic.symbolName, scenes: topic.scenes, tags: topic.tags
            )
        }
        self.onEvent = onEvent
        self.beforeOpeningTopic = beforeOpeningTopic
        self.banner = banner
        self.settings = settings
    }

    public var body: some View {
        VStack(spacing: 0) {
            pages
            // ページを移っても同じ広告を表示し続けるよう、ページの外に置く
            banner()
        }
        .sheet(isPresented: $showsSettings) { settings() }
        .sheet(isPresented: $showsOrder) { TopicOrderView(topics: topics, order: order, onEvent: onEvent) }
    }

    private var visibleTopics: [KnowledgeTopic] {
        let sorted = topics.sorted(by: order)
        guard let selectedTag else { return sorted }
        return sorted.filter { $0.tags.contains(selectedTag) }
    }

    private func open(_ topic: KnowledgeTopic) {
        Task {
            await beforeOpeningTopic()
            // 続けて押されても、ページを重ねて開かない
            guard path.isEmpty else { return }
            path = [TopicRoute(topicID: topic.id, resumes: true)]
            onEvent(.topicOpened(topicID: topic.id, source: .list))
        }
    }

    private var barTitle: some View {
        Text(title)
            .font(.headline)
            .fixedSize()
            .accessibilityAddTraits(.isHeader)
    }

    private var pages: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(spacing: 12) {
                    ForEach(visibleTopics) { topic in
                        Button {
                            open(topic)
                        } label: {
                            TopicRow(topic: topic, lastSection: positions.section(in: topic.article))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
                .frame(maxWidth: ReadingLayout.maxWidth)
                .frame(maxWidth: .infinity)
            }
            .scrollPosition($listPosition)
            // 選んだタグが変わったら、一覧の先頭までスクロールする
            .onChange(of: selectedTag) { listPosition.scrollTo(edge: .top) }
            .safeAreaInset(edge: .top, spacing: 0) {
                if !tags.isEmpty { TopicTagBar(tags: tags, selection: $selectedTag) }
            }
            .onAppear { onEvent(.listShown) }
            .navigationTitle(title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(removing: .title)
            #endif
            .navigationDestination(for: TopicRoute.self) { route in
                if let topic = topics.first(where: { $0.id == route.topicID }) {
                    ArticleView(topic: topic, positions: positions, resumes: route.resumes, onEvent: onEvent)
                        .environment(\.openURL, OpenURLAction { url in
                            guard let id = TopicLink.topicID(in: url) else { return .systemAction }
                            path.append(TopicRoute(topicID: id, resumes: false))
                            onEvent(.topicOpened(topicID: id, source: .link))
                            return .handled
                        })
                }
            }
            .toolbar {
                #if os(iOS)
                // 標準の見出しは、画面の幅によっては中央に表示されるため使わず、アプリ名をツールバーの左端に置く
                if #available(iOS 26, *) {
                    ToolbarItem(placement: .topBarLeading) { barTitle }.sharedBackgroundVisibility(.hidden)
                } else {
                    ToolbarItem(placement: .topBarLeading) { barTitle }
                }
                #endif
                ToolbarItemGroup(placement: .primaryAction) {
                    if topics.count > 1 {
                        Button("並び替え", systemImage: "arrow.up.arrow.down") { showsOrder = true }
                            // 並び替えの画面にはすべてのテーマが並び、絞り込んだ一覧と内容が合わない
                            .disabled(selectedTag != nil)
                    }
                    Button("設定", systemImage: "gearshape") { showsSettings = true }
                }
            }
        }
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
    static let sectionSpacing: CGFloat = 44
    static let blockSpacing: CGFloat = 18
    /// 記事の中での部品の位置を測る座標の名前
    static let contentSpace = "article"
}

private struct TopicRow: View {
    let topic: KnowledgeTopic
    let lastSection: ArticleSection?

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: topic.symbolName)
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(minWidth: 40)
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
