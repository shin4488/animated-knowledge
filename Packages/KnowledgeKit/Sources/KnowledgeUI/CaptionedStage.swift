import KnowledgeCore
import SwiftUI

/// 図を上下に分け、動いている部分のすぐ下に、表示中の段階の説明文を差し込む
struct CaptionedStage: View {
    let scene: KnowledgeScene
    let description: String
    let player: ScenePlayer
    /// 説明文を長押ししたときに行うこと
    var onHoldCaption: () -> Void = {}
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// 説明文を長押ししてから、段階が変わるまで true
    @State private var isCaptionHeld = false
    @State private var captionID = 0

    var body: some View {
        let moment = player.moment
        let position = position(at: moment)
        CaptionedStageLayout(height: scene.height, position: position) {
            StageSlice(scene: scene, moment: moment, range: 0 ... position)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(description)
                .accessibilityAddTraits(.isImage)
            StageSlice(scene: scene, moment: moment, range: position ... scene.height)
                .accessibilityHidden(true)
            CaptionView(text: scene.timeline.steps[moment.step].caption)
                .id(captionID)
                .simultaneousGesture(LongPressGesture().onEnded { _ in
                    isCaptionHeld = true
                    onHoldCaption()
                })
                .onChange(of: moment.step) {
                    guard isCaptionHeld else { return }
                    // 選んだ範囲が、次の説明文に残らないようにする
                    captionID += 1
                    isCaptionHeld = false
                }
            LongestCaptionSpace(captions: scene.timeline.steps.map(\.caption))
        }
    }

    /// 再生中に段階が変わったら、前の段階の位置から動かす
    private func position(at moment: SceneMoment) -> CGFloat {
        player.isPlaying && !reduceMotion
            ? scene.timeline.position(at: player.time, in: scene.captionPositions) : scene.captionPositions[moment.step]
    }
}

private struct CaptionView: View {
    let text: String
    private static let inset: CGFloat = 8

    var body: some View {
        Text(text)
            .font(.subheadline)
            .lineSpacing(4)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Self.inset)
            .padding(.vertical, 6)
            .background(.tint.opacity(0.1), in: .rect(cornerRadius: 8))
            .padding(.vertical, 4)
            // 文字の幅を狭めて行を増やさないよう、枠を図の外の余白まで広げる
            .padding(.horizontal, -Self.inset)
    }
}

/// いちばん長い説明文の高さを測るために、すべての段階の説明文を見えない状態で重ねる
private struct LongestCaptionSpace: View {
    let captions: [String]

    var body: some View {
        ZStack {
            ForEach(Array(captions.enumerated()), id: \.offset) { _, caption in CaptionView(text: caption) }
        }
        .hidden()
    }
}

/// 図のうち `range` の範囲だけを、上端をそろえて描く
private struct StageSlice: View {
    let scene: KnowledgeScene
    let moment: SceneMoment
    let range: ClosedRange<CGFloat>

    var body: some View {
        GeometryReader { geometry in
            let scale = CaptionedStageLayout.scale(for: geometry.size.width)
            if range.lowerBound < range.upperBound {
                scene.stage(at: moment)
                    .frame(width: geometry.size.width / scale)
                    .scaleEffect(scale, anchor: .topLeading)
                    .offset(y: -range.lowerBound * scale)
            }
        }
        .clipped()
        // 図の配置は文字の大きさに合わせて決めているため、図の中の文字は拡大しない。同じ内容を説明文で読める
        .dynamicTypeSize(.large)
        // 再生に合わせて動く文字は選べない
        .textSelection(.disabled)
    }
}

/// 上の図、下の図、表示中の説明文、高さを測るための説明文の順に受け取って並べる
private struct CaptionedStageLayout: Layout {
    let height: CGFloat
    let position: CGFloat

    /// 図の文字が省略されない、いちばん狭い幅。これより狭い画面では、図の全体を縮小する
    private static let minimumWidth: CGFloat = 319

    static func scale(for width: CGFloat) -> CGFloat { min(max(width, 1) / minimumWidth, 1) }

    /// 段階が変わっても下の本文が動かないよう、いちばん長い説明文の高さを確保する
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? Self.minimumWidth
        let captionHeight = subviews[3].sizeThatFits(.init(width: width, height: nil)).height
        return CGSize(width: width, height: height * Self.scale(for: width) + captionHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let scale = Self.scale(for: bounds.width)
        let captionY = bounds.minY + position * scale
        let captionProposal = ProposedViewSize(width: bounds.width, height: nil)
        let captionHeight = subviews[2].sizeThatFits(captionProposal).height
        subviews[0].place(at: bounds.origin, proposal: .init(width: bounds.width, height: position * scale))
        subviews[1].place(
            at: CGPoint(x: bounds.minX, y: captionY + captionHeight),
            proposal: .init(width: bounds.width, height: (height - position) * scale)
        )
        for subview in subviews.dropFirst(2) {
            subview.place(at: CGPoint(x: bounds.minX, y: captionY), proposal: captionProposal)
        }
    }
}
