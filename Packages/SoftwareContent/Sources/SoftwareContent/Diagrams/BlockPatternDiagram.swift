import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 暗号化する前と後のデータを、16バイト（1ブロック）を1マスとして濃淡で並べ、模様が残るかどうかを比べる図
struct BlockPatternDiagram {
    struct Picture {
        var title: String
        /// 1行ごとの、各ブロックの先頭のバイト（16進数）。値が大きいほど明るい
        var rows: [String]
        /// 絵の右に書く、マスの並びの意味
        var note: String
        /// その結果どうなるか
        var result: String
        var tone: DiagramTone
        var caption: String

        fileprivate var sceneStep: SceneStep {
            SceneStep(caption, beats: [
                SceneBeat(motion: 2, text: title), SceneBeat(motion: 0.8, text: note), SceneBeat(motion: 0.5, text: result),
            ])
        }
    }

    struct Cell {
        var row: Int
        var column: Int
    }

    /// 1つ目は元のデータ、2つ目からは違う方式で暗号化した結果。1つの段階で1つずつ描く
    var pictures: [Picture]
    /// 中身が同じマスの位置。絵の右に、暗号化した後の値を並べて見せる
    var samples: [[Cell]]

    static let titleHeight: CGFloat = 22
    static let cellSize: CGFloat = 6
    static let spacing: CGFloat = 14

    static func size(of picture: Picture) -> CGSize {
        CGSize(width: CGFloat((picture.rows.first?.count ?? 0) / 2) * cellSize, height: CGFloat(picture.rows.count) * cellSize)
    }

    /// マスの先頭のバイトを、0（黒）から1（白）までの明るさに直す
    static func brightness(of picture: Picture, row: Int, column: Int) -> Double {
        let digits = picture.rows[row].dropFirst(column * 2).prefix(2)
        return Double(Int(digits, radix: 16) ?? 0) / 255
    }

    func scene(id: String) -> KnowledgeScene {
        let bottoms = pictures.indices.map { index in
            pictures[...index].reduce(-Self.spacing) { $0 + Self.titleHeight + Self.size(of: $1).height + Self.spacing }
        }
        return KnowledgeScene(id: id, height: bottoms.last ?? 0, steps: pictures.map(\.sceneStep), captionPositions: bottoms) { moment in
            BlockPatternDiagramView(diagram: self, moment: moment)
        }
    }
}

private struct BlockPatternDiagramView: View {
    let diagram: BlockPatternDiagram
    let moment: SceneMoment

    var body: some View {
        VStack(alignment: .leading, spacing: BlockPatternDiagram.spacing) {
            ForEach(diagram.pictures.indices, id: \.self) { index in
                pictureView(index).opacity(index <= moment.step ? 1 : 0.3)
            }
        }
    }

    private func pictureView(_ index: Int) -> some View {
        let picture = diagram.pictures[index]
        let progress = moment.progress(of: index)
        let ranges = picture.sceneStep.beatRanges
        return VStack(alignment: .leading, spacing: 0) {
            Text(picture.title)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(height: BlockPatternDiagram.titleHeight)
            HStack(spacing: 12) {
                BlockPicture(picture: picture, progress: progress.part(ranges[0]))
                VStack(alignment: .leading, spacing: 5) {
                    Group {
                        if index > 0 { samplesView(picture) }
                        Text(picture.note).font(.system(size: 11, weight: .medium))
                    }
                    .opacity(progress.part(ranges[1]))
                    Text(picture.result)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(picture.tone.color)
                        .opacity(progress.part(ranges[2]))
                }
                .fixedSize()
            }
        }
    }

    /// 中身が同じマスが、暗号化の後にどうなったか
    private func samplesView(_ picture: BlockPatternDiagram.Picture) -> some View {
        HStack(spacing: 14) {
            ForEach(diagram.samples.indices, id: \.self) { index in
                let positions = diagram.samples[index]
                HStack(spacing: 3) {
                    cell(BlockPatternDiagram.brightness(of: diagram.pictures[0], row: positions[0].row, column: positions[0].column))
                    Image(systemName: "arrow.right").font(.system(size: 9, weight: .bold))
                    ForEach(positions.indices, id: \.self) {
                        cell(BlockPatternDiagram.brightness(of: picture, row: positions[$0].row, column: positions[$0].column))
                    }
                }
            }
        }
    }

    private func cell(_ brightness: Double) -> some View {
        Rectangle()
            .fill(Color(white: brightness))
            .frame(width: 13, height: 13)
            .overlay { Rectangle().strokeBorder(Color.primary.opacity(0.3), lineWidth: 1) }
    }
}

private struct BlockPicture: View {
    let picture: BlockPatternDiagram.Picture
    let progress: Double

    var body: some View {
        let size = BlockPatternDiagram.size(of: picture)
        let cell = BlockPatternDiagram.cellSize
        let columns = Int(size.width / cell), rows = picture.rows.count
        Canvas { context, _ in
            // 先頭のブロックから順に暗号化する
            for index in 0 ..< Int(Double(columns * rows) * progress) {
                let row = index / columns, column = index % columns
                context.fill(
                    Path(CGRect(x: CGFloat(column) * cell, y: CGFloat(row) * cell, width: cell - 0.5, height: cell - 0.5)),
                    with: .color(Color(white: BlockPatternDiagram.brightness(of: picture, row: row, column: column)))
                )
            }
        }
        .frame(width: size.width, height: size.height)
        .background(Color.primary.opacity(0.05))
        .overlay { Rectangle().strokeBorder(Color.primary.opacity(0.3), lineWidth: 1) }
    }
}

extension BlockPatternDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(pictures: field.list("pictures"), samples: field("samples"))
    }
}

extension BlockPatternDiagram.Picture: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(title: field("title"), rows: field("rows"), note: field("note"), result: field("result"), tone: field("tone"), caption: field("caption"))
    }
}

extension BlockPatternDiagram.Cell: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(row: field("row"), column: field("column"))
    }
}
