import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 暗号化する前と後のデータを、16バイト（1ブロック）を1マスとして濃淡で並べ、模様が残るかどうかを比べる図
struct BlockPatternDiagram {
    struct Picture {
        var title: String
        /// 1行ごとの、各ブロックの先頭のバイト（16進数）。値が大きいほど明るい
        var rows: [String]
        var result: String
        var tone: DiagramTone
    }

    var original: Picture
    /// 元のデータを、違う方式で暗号化した結果。左から並べる
    var encrypted: [Picture]
    /// 最初の段階で元のデータを、その後の段階で暗号化した結果を1つずつ描く
    var captions: [String]

    static let titleHeight: CGFloat = 22
    static let cellSize: CGFloat = 6
    static let spacing: CGFloat = 12

    static func size(of picture: Picture) -> CGSize {
        CGSize(width: CGFloat((picture.rows.first?.count ?? 0) / 2) * cellSize, height: CGFloat(picture.rows.count) * cellSize)
    }

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: (Self.titleHeight + Self.size(of: original).height) * 2 + Self.spacing + Self.titleHeight,
            steps: captions.map { SceneStep($0, motion: 2) },
            captionPositions: captions.indices.map { $0 == 0 ? Self.titleHeight + Self.size(of: original).height : .infinity }
        ) { moment in
            BlockPatternDiagramView(diagram: self, moment: moment)
        }
    }
}

private struct BlockPatternDiagramView: View {
    let diagram: BlockPatternDiagram
    let moment: SceneMoment

    var body: some View {
        VStack(alignment: .leading, spacing: BlockPatternDiagram.spacing) {
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    title(diagram.original.title)
                    BlockPicture(rows: diagram.original.rows, progress: moment.progress(of: 0))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("1マス = 16バイト")
                    Text(diagram.original.result)
                }
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(.secondary)
                .opacity(moment.progress(of: 0).part(0.6, 0.8))
            }
            HStack(alignment: .top, spacing: 0) {
                ForEach(diagram.encrypted.indices, id: \.self) { index in
                    if index > 0 { Spacer(minLength: 0) }
                    encryptedView(diagram.encrypted[index], progress: moment.progress(of: index + 1))
                        .opacity(moment.step > index ? 1 : 0.35)
                }
            }
        }
    }

    private func encryptedView(_ picture: BlockPatternDiagram.Picture, progress: Double) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            title(picture.title)
            BlockPicture(rows: picture.rows, progress: progress.part(0, 0.8))
            Text(picture.result)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(picture.tone.color)
                .frame(height: BlockPatternDiagram.titleHeight)
                .opacity(progress.part(0.8, 1))
        }
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(.secondary)
            .frame(height: BlockPatternDiagram.titleHeight)
    }
}

private struct BlockPicture: View {
    let rows: [String]
    let progress: Double

    var body: some View {
        let size = CGSize(width: CGFloat((rows.first?.count ?? 0) / 2), height: CGFloat(rows.count))
        let cell = BlockPatternDiagram.cellSize
        Canvas { context, _ in
            // 先頭のブロックから順に暗号化する
            let shown = Int(Double(size.width * size.height) * progress)
            for (y, row) in rows.enumerated() {
                let digits = Array(row)
                for x in 0 ..< digits.count / 2 where y * digits.count / 2 + x < shown {
                    let value = Double(Int(String(digits[x * 2 ... x * 2 + 1]), radix: 16) ?? 0) / 255
                    context.fill(
                        Path(CGRect(x: CGFloat(x) * cell, y: CGFloat(y) * cell, width: cell - 0.5, height: cell - 0.5)),
                        with: .color(Color(white: value))
                    )
                }
            }
        }
        .frame(width: size.width * cell, height: size.height * cell)
        .background(Color.primary.opacity(0.05))
        .overlay { Rectangle().strokeBorder(Color.primary.opacity(0.3), lineWidth: 1) }
    }
}
