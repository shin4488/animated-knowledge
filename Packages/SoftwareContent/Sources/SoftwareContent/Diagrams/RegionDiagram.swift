import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// ホスト、コンテナ、サブネットなどの範囲を枠で囲み、その上に `BlockDiagram` の四角と矢印を描く図
struct RegionDiagram {
    struct Region {
        var title: String
        /// 左端の位置と幅。図の幅を 1 とする
        var x: Double
        var width: Double
        var y: CGFloat
        var height: CGFloat
        /// 表示する段階。省くと、最初から最後まで表示する
        var steps: ClosedRange<Int>?
        /// 枠に色を付ける段階
        var tones: [Int: DiagramTone] = [:]
        /// 名前を下端に置く。上端から出る矢印と重なるときに使う
        var isTitleAtBottom = false

        fileprivate func fill(at moment: SceneMoment) -> Color { (tones[moment.step]?.color ?? .primary).opacity(0.05) }

        /// 四角の入れ替わりとそろえるため、段階が変わると同時に現れ、消える
        fileprivate func isVisible(at step: Int) -> Bool { steps?.contains(step) ?? true }
    }

    /// 外側の範囲から順に並べる
    var regions: [Region]
    var blocks: BlockDiagram

    func scene(id: String) -> KnowledgeScene {
        let inner = blocks.scene(id: id) { step in
            regions.filter { $0.isVisible(at: step) && (step == 0 || !$0.isVisible(at: step - 1)) }.map(\.title)
        }
        return KnowledgeScene(
            id: id,
            height: max(inner.height, regions.map { $0.y + $0.height }.max() ?? 0),
            steps: inner.timeline.steps,
            captionPositions: blocks.captionPositions { step in
                regions.filter { $0.isVisible(at: step) }.map { $0.y ... $0.y + $0.height }
            }
        ) { moment in
            let regions = regions.filter { $0.isVisible(at: moment.step) }
            ZStack(alignment: .topLeading) {
                RegionsView(regions: regions, moment: moment)
                inner.stage(at: moment)
                    .environment(\.diagramBackdrops, regions.map {
                        DiagramBackdrop(x: $0.x, width: $0.width, y: $0.y, height: $0.height, color: $0.fill(at: moment))
                    })
            }
        }
    }
}

private struct RegionsView: View {
    let regions: [RegionDiagram.Region]
    let moment: SceneMoment

    var body: some View {
        GeometryReader { geometry in
            ForEach(regions.indices, id: \.self) { index in
                let region = regions[index]
                let color = region.tones[moment.step]?.color
                Text(region.title)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(color.map(AnyShapeStyle.init) ?? AnyShapeStyle(.secondary))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                    .padding(.horizontal, 8)
                    .frame(height: 22)
                    .frame(
                        width: region.width * geometry.size.width, height: region.height,
                        alignment: region.isTitleAtBottom ? .bottomLeading : .topLeading
                    )
                    .background(region.fill(at: moment), in: .rect(cornerRadius: 8))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8)
                            .strokeBorder(color ?? Color.primary.opacity(0.3), lineWidth: color == nil ? 1 : 1.5)
                    }
                    .offset(x: region.x * geometry.size.width, y: region.y)
            }
        }
    }
}
