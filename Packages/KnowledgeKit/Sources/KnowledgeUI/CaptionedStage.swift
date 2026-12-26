import KnowledgeCore
import SwiftUI

/// 図を上下に分け、動いている部分のすぐ下に、表示中の段階の説明文を差し込む
struct CaptionedStage: View {
    let scene: KnowledgeScene
    let description: String
    let player: ScenePlayer
    /// 説明文の文字を選び始めたときに行うこと
    var onSelectCaption: () -> Void = {}
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// 説明文の文字を選び始めてから、段階が変わるまで true
    @State private var isCaptionSelected = false
    @State private var captionID = 0

    var body: some View {
        let moment = player.moment
        let position = position(at: moment)
        CaptionedStageLayout(height: scene.height, position: position, displayScale: displayScale) {
            StageSlice(scene: scene, moment: moment, range: 0 ... position)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(description)
                .accessibilityAddTraits(.isImage)
            StageSlice(scene: scene, moment: moment, range: position ... scene.height)
                .accessibilityHidden(true)
            CaptionView(text: caption(of: scene.timeline.steps[moment.step]), spokenText: scene.timeline.steps[moment.step].narration)
                .id(captionID)
                // 文字は、長押しとダブルタップのどちらでも選べる
                .simultaneousGesture(LongPressGesture().onEnded { _ in selectCaption() })
                .simultaneousGesture(TapGesture(count: 2).onEnded { selectCaption() })
                .onChange(of: moment.step) {
                    guard isCaptionSelected else { return }
                    // 選んだ範囲が、次の説明文に残らないようにする
                    captionID += 1
                    isCaptionSelected = false
                }
            LongestCaptionSpace(captions: scene.timeline.steps.map(caption))
        }
    }

    /// 図の中の文字は拡大しないため、文字を大きくしている利用者には、同じ内容を説明文に続けて表示する
    private func caption(of step: SceneStep) -> String {
        dynamicTypeSize.isAccessibilitySize ? step.narration : step.caption
    }

    private func selectCaption() {
        isCaptionSelected = true
        onSelectCaption()
    }

    /// 再生中に段階が変わったら、直前に表示していた段階の位置から動かす
    private func position(at moment: SceneMoment) -> CGFloat {
        player.isPlaying && !reduceMotion
            ? scene.timeline.position(at: player.time, from: player.previousStep, in: scene.captionPositions)
            : scene.captionPositions[moment.step]
    }
}

/// 読み上げる内容も引数で受け取る。外側で指定すると再生中に更新され続け、文字を選び始められない
private struct CaptionView: View {
    let text: String
    let spokenText: String
    private static let inset: CGFloat = 8

    var body: some View {
        Text(text)
            .accessibilityLabel(spokenText)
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
            ForEach(Array(captions.enumerated()), id: \.offset) { _, caption in CaptionView(text: caption, spokenText: caption) }
        }
        .hidden()
    }
}

/// 図のうち `range` の範囲だけを、上端をそろえて描く
private struct StageSlice: View {
    let scene: KnowledgeScene
    let moment: SceneMoment
    let range: ClosedRange<CGFloat>
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        GeometryReader { geometry in
            let scale = CaptionedStageLayout.scale(for: geometry.size.width)
            if range.lowerBound < range.upperBound {
                scene.stage(at: moment)
                    .frame(width: geometry.size.width / scale)
                    .scaleEffect(scale, anchor: .topLeading)
                    .offset(y: -CaptionedStageLayout.pixelAligned(range.lowerBound * scale, displayScale: displayScale))
            }
        }
        .clipShape(HorizontalOverflow())
        // 図の配置は文字の大きさに合わせて決めているため、図の中の文字は拡大しない
        .dynamicTypeSize(.large)
        // 再生に合わせて動く文字は選べない
        .textSelection(.disabled)
    }
}

/// 上下だけを切り取る。動きの途中で図の幅を少し超える部分は、図の左右の余白に描く
private struct HorizontalOverflow: Shape {
    func path(in rect: CGRect) -> Path { Path(rect.insetBy(dx: -4, dy: 0)) }
}

/// 上の図、下の図、表示中の説明文、高さを測るための説明文の順に受け取って並べる
private struct CaptionedStageLayout: Layout {
    let height: CGFloat
    let position: CGFloat
    let displayScale: CGFloat

    /// 図の文字が省略されない、いちばん狭い幅。これより狭い画面では、図の全体を縮小する
    private static let minimumWidth: CGFloat = 319

    static func scale(for width: CGFloat) -> CGFloat { min(max(width, 1) / minimumWidth, 1) }

    /// 画素の境界まで切り上げた長さ。画素の途中で図を上下に切ると、上の図の端の線が下の図にも残る
    static func pixelAligned(_ length: CGFloat, displayScale: CGFloat) -> CGFloat {
        (length * displayScale).rounded(.up) / displayScale
    }

    private func stageHeight(for width: CGFloat) -> CGFloat {
        Self.pixelAligned(height * Self.scale(for: width), displayScale: displayScale)
    }

    /// 段階が変わっても下の本文が動かないよう、いちばん長い説明文の高さを確保する
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? Self.minimumWidth
        let captionHeight = subviews[3].sizeThatFits(.init(width: width, height: nil)).height
        return CGSize(width: width, height: stageHeight(for: width) + captionHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let cut = Self.pixelAligned(position * Self.scale(for: bounds.width), displayScale: displayScale)
        let captionY = bounds.minY + cut
        let captionProposal = ProposedViewSize(width: bounds.width, height: nil)
        let captionHeight = subviews[2].sizeThatFits(captionProposal).height
        subviews[0].place(at: bounds.origin, proposal: .init(width: bounds.width, height: cut))
        subviews[1].place(
            at: CGPoint(x: bounds.minX, y: captionY + captionHeight),
            proposal: .init(width: bounds.width, height: stageHeight(for: bounds.width) - cut)
        )
        for subview in subviews.dropFirst(2) {
            subview.place(at: CGPoint(x: bounds.minX, y: captionY), proposal: captionProposal)
        }
    }
}
