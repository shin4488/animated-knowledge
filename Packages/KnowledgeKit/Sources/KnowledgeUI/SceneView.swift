import KnowledgeCore
import SwiftUI

/// アニメーションの図、段階の説明文、再生の操作
struct SceneView: View {
    let scene: KnowledgeScene
    let description: String
    let player: ScenePlayer
    let playback: ArticlePlayback

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            stage
            caption
            controls
        }
        .padding(12)
        .background(StageBackground(), in: .rect(cornerRadius: 14))
        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Color.primary.opacity(0.15)) }
        .background { ticker }
        .onGeometryChange(for: SceneVisibility.self) { proxy in
            guard let viewport = proxy.bounds(of: .scrollView(axis: .vertical)) else { return .hidden }
            return SceneVisibility(sceneHeight: proxy.size.height, viewport: viewport.minY...viewport.maxY)
        } action: { visibility in
            switch visibility {
            case .shown: playback.setVisible(true, id: player.id)
            case .partial: break
            case .hidden: playback.setVisible(false, id: player.id)
            }
        }
    }

    /// 図の文字が省略されない、いちばん狭い幅。これより狭い画面では、図の全体を縮小する
    private static let minimumStageWidth: CGFloat = 319

    private var stage: some View {
        GeometryReader { geometry in
            let width = max(geometry.size.width, Self.minimumStageWidth)
            scene.stage(at: player.moment)
                .frame(width: width)
                .scaleEffect(max(geometry.size.width, 1) / width, anchor: .topLeading)
        }
        .frame(height: scene.height)
        // 図の配置は文字の大きさに合わせて決めているため、図の中の文字は拡大しない。同じ内容を説明文で読める
        .dynamicTypeSize(.large)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(description)
        .accessibilityAddTraits(.isImage)
    }

    /// 段階が変わっても下の本文が動かないよう、いちばん長い説明文の高さを確保する
    private var caption: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(player.timeline.steps.enumerated()), id: \.offset) { index, step in
                Text(step.caption)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                    .opacity(index == player.moment.step ? 1 : 0)
            }
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        // 段階が進んでも、VoiceOver で選んでいる要素が消えないよう、表示中の説明文を1つの要素として伝える
        .accessibilityRepresentation { Text(player.timeline.steps[player.moment.step].caption) }
    }

    private var controls: some View {
        HStack(spacing: 4) {
            controlButton("前の段階", systemImage: "backward.frame.fill", isEnabled: player.canStepBackward) {
                playback.stepBackward(player)
            }
            controlButton(playTitle, systemImage: playSymbol, isEnabled: true) {
                playback.togglePlay(player)
            }
            controlButton("次の段階", systemImage: "forward.frame.fill", isEnabled: player.canStepForward) {
                playback.stepForward(player)
            }
            StepScrubber(timeline: player.timeline, time: player.time) { playback.seek(player, to: $0) }
                .padding(.leading, 6)
            Text("\(player.moment.step + 1)/\(player.timeline.steps.count)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .accessibilityLabel("\(player.timeline.steps.count)段階のうち\(player.moment.step + 1)")
                .padding(.leading, 6)
        }
        // ボタンの幅を固定しているため、記号が隣と重ならない大きさまで拡大する
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private var playTitle: String {
        if player.isPlaying { "一時停止" } else if player.isFinished { "最初から再生" } else { "再生" }
    }

    private var playSymbol: String {
        if player.isPlaying { "pause.fill" } else if player.isFinished { "arrow.counterclockwise" } else { "play.fill" }
    }

    private func controlButton(
        _ title: String, systemImage: String, isEnabled: Bool, action: @escaping () -> Void
    ) -> some View {
        Button(title, systemImage: systemImage, action: action)
            .labelStyle(.iconOnly)
            .frame(width: 40, height: 44)
            .contentShape(.rect)
            .disabled(!isEnabled)
    }

    /// 再生中だけ、画面の更新のたびに時刻を進める
    private var ticker: some View {
        TimelineView(.animation(paused: !player.isPlaying)) { context in
            Color.clear.onChange(of: context.date) { old, new in
                // 一時停止やアプリの切り替えの間に過ぎた時間は、再生に含めない
                playback.advance(player, by: min(new.timeIntervalSince(old), 0.1))
            }
        }
        .accessibilityHidden(true)
    }
}

/// 段階ごとに区切ったシークバー。タップやドラッグした位置へ移動する
private struct StepScrubber: View {
    let timeline: SceneTimeline
    let time: TimeInterval
    let onSeek: (TimeInterval) -> Void
    private let spacing: CGFloat = 3

    var body: some View {
        GeometryReader { geometry in
            HStack(spacing: spacing) {
                ForEach(Array(timeline.steps.enumerated()), id: \.offset) { index, step in
                    let width = max(0, geometry.size.width - spacing * CGFloat(timeline.steps.count - 1))
                        * step.duration / timeline.duration
                    let progress = min(max((time - timeline.start(of: index)) / step.duration, 0), 1)
                    Capsule()
                        .fill(Color.primary.opacity(0.15))
                        .overlay(alignment: .leading) {
                            Rectangle().fill(.tint).frame(width: width * progress)
                        }
                        .clipShape(.capsule)
                        .frame(width: width, height: 5)
                }
            }
            .frame(maxHeight: .infinity)
            .contentShape(.rect)
            #if canImport(UIKit)
            .gesture(HorizontalPanGesture { seek(x: $0.x, width: geometry.size.width) })
            #endif
            .simultaneousGesture(
                SpatialTapGesture().onEnded { seek(x: $0.location.x, width: geometry.size.width) }
            )
        }
        .frame(height: 44)
        .accessibilityHidden(true)
    }

    private func seek(x: CGFloat, width: CGFloat) {
        guard width > 0 else { return }
        onSeek(timeline.duration * min(max(x / width, 0), 1))
    }
}

#if canImport(UIKit)
/// 横に動かし始めたときだけ反応するドラッグ。SwiftUI の DragGesture は縦の動きにも反応し、ページのスクロールを止めてしまう
private struct HorizontalPanGesture: UIGestureRecognizerRepresentable {
    let onChange: (CGPoint) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let recognizer = UIPanGestureRecognizer()
        recognizer.delegate = context.coordinator
        return recognizer
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        if recognizer.state == .began || recognizer.state == .changed { onChange(context.converter.localLocation) }
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
            guard let pan = gestureRecognizer as? UIPanGestureRecognizer else { return true }
            let velocity = pan.velocity(in: pan.view)
            return abs(velocity.x) > abs(velocity.y)
        }
    }
}
#endif
