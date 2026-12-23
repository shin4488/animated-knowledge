import KnowledgeCore
import SwiftUI

struct ArticleView: View {
    private let topic: KnowledgeTopic
    private let positions: ReadingPositionStore
    private let onEvent: @MainActor (KnowledgeEvent) -> Void
    /// 開いたときにスクロールする先の節。開いた後のスクロールで変わらないよう、最初の値を保持する
    @State private var initialSection: ArticleSection?
    @State private var playback: ArticlePlayback
    @State private var reachedSectionIDs: Set<String> = []
    @State private var currentSectionID: String?
    @State private var readSectionIDs: Set<String> = []
    @State private var isFinished = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 設定アプリの「アニメーション画像自動再生」
    @Environment(\.accessibilityPlayAnimatedImages) private var playsAnimatedImages

    init(
        topic: KnowledgeTopic, positions: ReadingPositionStore, resumes: Bool,
        onEvent: @escaping @MainActor (KnowledgeEvent) -> Void
    ) {
        self.topic = topic
        self.positions = positions
        self.onEvent = onEvent
        _initialSection = State(initialValue: resumes ? positions.section(in: topic.article) : nil)
        _playback = State(initialValue: ArticlePlayback(
            players: topic.article.sceneIDs.compactMap { id in
                topic.scene(id: id).map { ScenePlayer(id: id, timeline: $0.timeline) }
            },
            allowsAutoplay: false
        ))
    }

    var body: some View {
        ScrollViewReader { scroll in
            ScrollView {
                VStack(alignment: .leading, spacing: 44) {
                    header
                    ForEach(topic.article.sections) { section in
                        SectionView(section: section, topic: topic, playback: playback)
                            .id(section.id)
                            .onGeometryChange(for: Bool.self) { proxy in
                                proxy.frame(in: .scrollView(axis: .vertical)).minY < 200
                            } action: { isReached in
                                updateReached(section, isReached: isReached)
                            }
                    }
                    Color.clear
                        .frame(height: 1)
                        .accessibilityHidden(true)
                        .onScrollVisibilityChange { isVisible in
                            guard isVisible, !isFinished else { return }
                            isFinished = true
                            onEvent(.topicFinished(topicID: topic.id))
                        }
                }
                .environment(\.codeCopyAction, CodeCopyAction(topicID: topic.id) {
                    onEvent(.codeCopied(topicID: topic.id))
                })
                .padding(.horizontal, 16)
                .padding(.vertical, 20)
                .frame(maxWidth: ReadingLayout.maxWidth)
                .frame(maxWidth: .infinity)
            }
            .task {
                if let initialSection {
                    scroll.scrollTo(initialSection.id, anchor: .top)
                    // スクロール後の表示位置に基づいて、再生するアニメーションを決める
                    try? await Task.sleep(for: .milliseconds(200))
                }
                playback.allowsAutoplay = playsAnimatedImages
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu("目次", systemImage: "list.bullet") {
                        ForEach(topic.article.sections) { section in
                            Button(section.title) {
                                withAnimation(reduceMotion ? nil : .default) { scroll.scrollTo(section.id, anchor: .top) }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle(topic.article.title)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onAppear {
            onEvent(.topicShown(topicID: topic.id))
            playback.onEvent = { event in
                switch event {
                case .started(let id): onEvent(.sceneStarted(topicID: topic.id, sceneID: id))
                case .finished(let id): onEvent(.sceneFinished(topicID: topic.id, sceneID: id))
                }
            }
        }
        .task(id: currentSectionID) { await reportReading() }
        .onChange(of: playsAnimatedImages) { _, playsAnimatedImages in playback.allowsAutoplay = playsAnimatedImages }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(topic.article.title)
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text(topic.article.summary)
                .foregroundStyle(.secondary)
                .lineSpacing(5)
        }
    }

    private func updateReached(_ section: ArticleSection, isReached: Bool) {
        if isReached { reachedSectionIDs.insert(section.id) } else { reachedSectionIDs.remove(section.id) }
        if let current = topic.article.sections.last(where: { reachedSectionIDs.contains($0.id) }) {
            positions.save(sectionID: current.id, articleID: topic.id)
            currentSectionID = current.id
        }
    }

    /// 目次やスクロールで通り過ぎた節を含めないよう、同じ節にとどまったときだけ知らせる
    private func reportReading() async {
        guard let id = currentSectionID, !readSectionIDs.contains(id),
              let index = topic.article.sections.firstIndex(where: { $0.id == id }),
              (try? await Task.sleep(for: .seconds(3))) != nil
        else { return }
        readSectionIDs.insert(id)
        onEvent(.sectionRead(topicID: topic.id, number: index + 1, title: topic.article.sections[index].title))
    }
}

private struct SectionView: View {
    let section: ArticleSection
    let topic: KnowledgeTopic
    let playback: ArticlePlayback

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text(section.title)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(section.blocks.enumerated()), id: \.offset) { _, block in
                if case .scene(let id, let description) = block {
                    if let scene = topic.scene(id: id), let player = playback.player(id: id) {
                        SceneView(scene: scene, description: description, player: player, playback: playback)
                    }
                } else {
                    BlockView(block: block)
                }
            }
        }
    }
}
