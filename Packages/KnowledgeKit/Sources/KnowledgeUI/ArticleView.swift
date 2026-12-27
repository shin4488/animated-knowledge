import KnowledgeCore
import SwiftUI

struct ArticleView: View {
    private let topic: KnowledgeTopic
    private let positions: ReadingPositionStore
    private let onEvent: @MainActor (KnowledgeEvent) -> Void
    /// 前回読んだ節から始める。用語のリンクから開いたときは先頭から始め、保存した節より先へ進んだときだけ保存し直す
    private let resumes: Bool
    /// 開いたときにスクロールする先の節。スクロールした後は nil にし、リンク先から戻ったときに動かさない
    @State private var initialSection: Int?
    @State private var playback: ArticlePlayback
    @State private var tracker = ReadingTracker(
        sectionSpacing: ReadingLayout.sectionSpacing, blockSpacing: ReadingLayout.blockSpacing
    )
    @State private var restoration: Task<Void, Never>?
    @State private var currentSection: Int?
    @State private var readSections: Set<Int> = []
    @State private var isFinished = false
    /// ほかのページに隠れていない。開いたときのスクロールが終わるまでは false
    @State private var isShown = false
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize
    /// 設定アプリの「アニメーション画像自動再生」
    @Environment(\.accessibilityPlayAnimatedImages) private var playsAnimatedImages

    init(
        topic: KnowledgeTopic, positions: ReadingPositionStore, resumes: Bool,
        onEvent: @escaping @MainActor (KnowledgeEvent) -> Void
    ) {
        self.topic = topic
        self.positions = positions
        self.resumes = resumes
        self.onEvent = onEvent
        let saved = resumes ? positions.section(in: topic.article) : nil
        _initialSection = State(initialValue: topic.article.sections.firstIndex { $0.id == saved?.id })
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
                VStack(alignment: .leading, spacing: ReadingLayout.sectionSpacing) {
                    header
                    ForEach(Array(topic.article.sections.enumerated()), id: \.offset) { index, section in
                        SectionView(index: index, section: section, topic: topic, playback: playback, tracker: tracker)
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
                .textSelection(.enabled)
                .environment(\.codeCopyAction, CodeCopyAction(topicID: topic.id) {
                    onEvent(.codeCopied(topicID: topic.id))
                })
                .padding(.horizontal, 16)
                .padding(.vertical, 20)
                .frame(maxWidth: ReadingLayout.maxWidth)
                .frame(maxWidth: .infinity)
                .coordinateSpace(.named(ReadingLayout.contentSpace))
            }
            .onScrollGeometryChange(for: ScrollState.self) { [textSize] geometry in
                ScrollState(
                    top: geometry.contentOffset.y + geometry.contentInsets.top,
                    layout: TextLayout(width: geometry.containerSize.width, textSize: textSize)
                )
            } action: { _, state in
                updateReading(state, scroll: scroll)
            }
            .task {
                if let initialSection {
                    self.initialSection = nil
                    scroll.scrollTo(ReadingTracker.BlockID(section: initialSection), anchor: .top)
                    // スクロール後の表示位置に基づいて、再生するアニメーションを決める
                    try? await Task.sleep(for: .milliseconds(200))
                }
                isShown = true
                playback.allowsAutoplay = playsAnimatedImages
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu("目次", systemImage: "list.bullet") {
                        ForEach(Array(topic.article.sections.enumerated()), id: \.offset) { index, section in
                            Button(section.title) {
                                withAnimation(reduceMotion ? nil : .default) {
                                    scroll.scrollTo(ReadingTracker.BlockID(section: index), anchor: .top)
                                }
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
            // 画面全体をつかむと playback と互いに参照し合い、ページを閉じても解放されないため、使う値だけを渡す
            playback.onEvent = { [onEvent, topicID = topic.id] event in
                let speed = PlaybackSpeed.current
                switch event {
                case .started(let id): onEvent(.sceneStarted(topicID: topicID, sceneID: id, speed: speed))
                case .finished(let id): onEvent(.sceneFinished(topicID: topicID, sceneID: id, speed: speed))
                case .speedChanged(let id): onEvent(.playbackSpeedChanged(topicID: topicID, sceneID: id, speed: speed))
                }
            }
        }
        .onDisappear {
            isShown = false
            playback.suspend()
        }
        .onChange(of: scenePhase) { _, phase in
            // ほかのアプリへ移っても、iOS がアプリを止めるまで時間がかかることがある。その間に再生が進まないようにする
            guard isShown else { return }
            switch phase {
            case .background: playback.suspend()
            case .active: playback.allowsAutoplay = playsAnimatedImages
            default: break
            }
        }
        .task(id: currentSection) { await reportReading() }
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

    private func updateReading(_ state: ScrollState, scroll: ScrollViewProxy) {
        if let block = tracker.scroll(to: state.top, layout: state.layout) {
            restoration?.cancel()
            restoration = Task {
                scroll.scrollTo(block, anchor: .top)
                // スクロールが表示に反映されてから、読んでいる場所の記録を再開する。その間に幅が続けて変わったら、最後の変化に任せる
                guard (try? await Task.sleep(for: .milliseconds(200))) != nil else { return }
                tracker.restored()
            }
        }
        guard let section = tracker.section, section != currentSection else { return }
        currentSection = section
        positions.save(topic.article.sections[section], in: topic.article, onlyForward: !resumes)
    }

    /// 目次やスクロールで通り過ぎた節を含めないよう、同じ節にとどまったときだけ知らせる
    private func reportReading() async {
        guard let section = currentSection, !readSections.contains(section),
              (try? await Task.sleep(for: .seconds(3))) != nil
        else { return }
        readSections.insert(section)
        onEvent(.sectionRead(topicID: topic.id, number: section + 1, title: topic.article.sections[section].title))
    }
}

private struct ScrollState: Equatable {
    /// 画面の上端に来た、記事の中の位置
    var top: CGFloat
    var layout: TextLayout
}

/// 記事の折り返しを決める条件
private struct TextLayout: Hashable {
    var width: CGFloat
    var textSize: DynamicTypeSize
}

private struct SectionView: View {
    let index: Int
    let section: ArticleSection
    let topic: KnowledgeTopic
    let playback: ArticlePlayback
    let tracker: ReadingTracker

    var body: some View {
        VStack(alignment: .leading, spacing: ReadingLayout.blockSpacing) {
            Text(section.title)
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
                .tracked(ReadingTracker.BlockID(section: index), by: tracker)
            ForEach(Array(section.blocks.enumerated()), id: \.offset) { offset, block in
                view(of: block)
                    .tracked(ReadingTracker.BlockID(section: index, index: offset + 1), by: tracker)
            }
        }
    }

    @ViewBuilder
    private func view(of block: ArticleBlock) -> some View {
        if case .scene(let id, let description) = block {
            if let scene = topic.scene(id: id), let player = playback.player(id: id) {
                SceneView(scene: scene, description: description, player: player, playback: playback)
            }
        } else {
            BlockView(block: block)
        }
    }
}

extension View {
    /// スクロールの移動先にし、記事の中での位置を伝える
    fileprivate func tracked(_ id: ReadingTracker.BlockID, by tracker: ReadingTracker) -> some View {
        self.id(id)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.frame(in: .named(ReadingLayout.contentSpace)).minY
            } action: { top in
                tracker.place(id, top: top)
            }
    }
}
