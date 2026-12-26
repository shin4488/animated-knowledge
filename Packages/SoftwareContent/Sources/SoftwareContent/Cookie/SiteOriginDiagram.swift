import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 基準のURLとほかのURLを並べ、オリジンとサイトがそれぞれ同じかどうかを示す図
struct SiteOriginDiagram {
    struct Address {
        var scheme = "https"
        /// 登録できるドメインより前の部分。末尾の . まで含める
        var subdomain: String
        var domain: String
        var port = ""
        var path = ""
    }

    struct Step {
        var caption: String
        /// この段階で現れる行。空なら、基準のURLの範囲を示す
        var rows: [Address]
    }

    var base: Address
    var steps: [Step]

    static let baseHeight: CGFloat = 78
    static let headerHeight: CGFloat = 26
    static let rowHeight: CGFloat = 32
    static let secondsPerRow = 1.0

    func scene(id: String) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: Self.baseHeight + Self.headerHeight + CGFloat(steps.flatMap(\.rows).count) * Self.rowHeight,
            steps: steps.map { SceneStep($0.caption, motion: max(Double($0.rows.count), 2) * Self.secondsPerRow) },
            captionPositions: steps.indices.map { step in
                let rows = steps[...step].flatMap(\.rows).count
                return Self.baseHeight + (rows == 0 ? 0 : Self.headerHeight + CGFloat(rows) * Self.rowHeight)
            }
        ) { moment in
            SiteOriginDiagramView(diagram: self, moment: moment)
        }
    }
}

private struct SiteOriginDiagramView: View {
    let diagram: SiteOriginDiagram
    let moment: SceneMoment
    private let cellWidth: CGFloat = 54

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            base(progress: moment.progress(of: 0)).frame(height: SiteOriginDiagram.baseHeight, alignment: .top)
            HStack(spacing: 6) {
                Text("比べるURL").frame(maxWidth: .infinity, alignment: .leading)
                Text("オリジン").frame(width: cellWidth)
                Text("サイト").frame(width: cellWidth)
            }
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(.secondary)
            .frame(height: SiteOriginDiagram.headerHeight)
            ForEach(diagram.steps.indices, id: \.self) { step in
                let rows = diagram.steps[step].rows
                ForEach(rows.indices, id: \.self) { index in
                    row(rows[index], progress: moment.progress(of: step)
                        .part(Double(index) / Double(rows.count), Double(index + 1) / Double(rows.count)))
                        .frame(height: SiteOriginDiagram.rowHeight)
                }
            }
        }
    }

    /// 基準のURLと、オリジン・サイトに含まれる部分の下線
    private func base(progress: Double) -> some View {
        let address = diagram.base
        let parts = [address.scheme, "://", address.subdomain, address.domain, address.port]
        return Grid(alignment: .leading, horizontalSpacing: 0, verticalSpacing: 6) {
            GridRow {
                ForEach(parts.indices, id: \.self) { Text(parts[$0]).font(.system(size: 14, weight: .medium, design: .monospaced)) }
            }
            .frame(height: 22)
            underline("オリジン", parts: [0, 2, 3, 4], tone: .request, progress: progress.part(0, 0.45))
            underline("サイト", parts: [0, 3], tone: .response, progress: progress.part(0.5, 0.95))
        }
        .fixedSize()
    }

    private func underline(_ name: String, parts: Set<Int>, tone: DiagramTone, progress: Double) -> some View {
        GridRow {
            ForEach(0 ..< 5, id: \.self) { part in
                Rectangle()
                    .fill(tone.color)
                    .frame(height: 3)
                    .frame(maxWidth: .infinity)
                    .opacity(parts.contains(part) ? progress : 0)
            }
            Text(name)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(tone.color)
                .padding(.leading, 8)
                .opacity(progress)
        }
        .frame(height: 16)
    }

    private func row(_ address: SiteOriginDiagram.Address, progress: Double) -> some View {
        let base = diagram.base
        let isSameSite = address.scheme == base.scheme && address.domain == base.domain
        let isSameOrigin = isSameSite && address.subdomain == base.subdomain && address.port == base.port
        return HStack(spacing: 6) {
            (part(address.scheme, isDifferent: address.scheme != base.scheme) + Text("://")
                + part(address.subdomain, isDifferent: address.subdomain != base.subdomain)
                + part(address.domain, isDifferent: address.domain != base.domain)
                + part(address.port, isDifferent: address.port != base.port) + Text(address.path))
                .font(.system(size: 11, design: .monospaced))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)
            cell(isSame: isSameOrigin, progress: progress.part(0.3, 0.6))
            cell(isSame: isSameSite, progress: progress.part(0.5, 0.8))
        }
        .opacity(progress.part(0, 0.3))
    }

    private func part(_ text: String, isDifferent: Bool) -> Text {
        isDifferent ? Text(text).bold().foregroundStyle(DiagramTone.note.color) : Text(text)
    }

    private func cell(isSame: Bool, progress: Double) -> some View {
        let color = (isSame ? DiagramTone.response : .note).color
        return Text(isSame ? "同じ" : "別")
            .font(.system(size: 11.5, weight: .medium))
            .frame(width: cellWidth, height: 24)
            .background(color.opacity(0.25), in: .rect(cornerRadius: 5))
            .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(color, lineWidth: 1.5) }
            .opacity(progress)
    }
}
