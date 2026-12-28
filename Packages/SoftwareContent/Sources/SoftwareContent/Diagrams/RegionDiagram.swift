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
        /// 表示する最初と最後の段階。段階は 0 から数える。省くと、最初から最後まで表示する
        var steps: ClosedRange<Int>?
        /// 枠に色を付ける段階（0 から数える）と、その色
        var tones: [Int: DiagramTone] = [:]
        /// 名前を下端に置く。上端から出る矢印と重なるときに使う
        var isTitleAtBottom = false

        fileprivate func fill(at moment: SceneMoment) -> Color { (tones[moment.step]?.color ?? .primary).opacity(0.05) }

        fileprivate func isVisible(at step: Int) -> Bool { steps?.contains(step) ?? true }

        fileprivate func contains(_ block: BlockDiagram.Block) -> Bool {
            x <= block.x && block.x + block.width <= x + width && y <= block.y && block.maxY <= y + height
        }
    }

    /// 外側の範囲から順に並べる
    var regions: [Region]
    var blocks: BlockDiagram

    /// 場面の始めに現れる枠は、四角の入れ替わりとそろえて、段階が変わると同時に出す。場面の途中で加わる枠は、中の四角に文字が入るのに合わせて出す
    private func opacity(of region: Region, at moment: SceneMoment) -> Double {
        let step = moment.step
        guard step > 0, !blocks.steps[step].startsNewPage, !region.isVisible(at: step - 1) else { return 1 }
        return blocks.firstTextProgress(in: Set(blocks.blocks.filter(region.contains).map(\.id)), at: moment)
    }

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
            let regions = regions.filter { $0.isVisible(at: moment.step) }.map { (region: $0, opacity: opacity(of: $0, at: moment)) }
            ZStack(alignment: .topLeading) {
                RegionsView(regions: regions, moment: moment)
                inner.stage(at: moment)
                    .environment(\.diagramBackdrops, regions.map { region, opacity in
                        DiagramBackdrop(
                            x: region.x, width: region.width, y: region.y, height: region.height, color: region.fill(at: moment).opacity(opacity)
                        )
                    })
            }
        }
    }
}

private struct RegionsView: View {
    let regions: [(region: RegionDiagram.Region, opacity: Double)]
    let moment: SceneMoment

    var body: some View {
        GeometryReader { geometry in
            ForEach(regions.indices, id: \.self) { index in
                let region = regions[index].region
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
                    .opacity(regions[index].opacity)
                    .offset(x: region.x * geometry.size.width, y: region.y)
            }
        }
    }
}

extension RegionDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(regions: field.list("regions"), blocks: BlockDiagram(field))
        try field.check("regions の steps と tones", regions.flatMap { [$0.steps?.lowerBound, $0.steps?.upperBound].compactMap(\.self) + $0.tones.keys }, in: blocks.steps.indices)
    }
}

extension RegionDiagram.Region: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(title: field("title"), x: field("x"), width: field("width"), y: field("y"), height: field("height"))
        try field.update(&steps, "steps")
        try field.update(&tones, "tones")
        try field.update(&isTitleAtBottom, "isTitleAtBottom")
    }
}
