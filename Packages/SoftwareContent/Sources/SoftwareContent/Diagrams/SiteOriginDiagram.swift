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
        /// 基準のURLと違う部分の名前
        var difference = ""
    }

    struct Step {
        var caption: String
        /// この段階で現れる行。空なら、基準のURLの範囲を示す
        var rows: [Address]
    }

    var base: Address
    var steps: [Step]
    /// 最後の段階の終わりに、表の下に書く結論
    var conclusion: String

    static let baseHeight: CGFloat = 92
    static let headerHeight: CGFloat = 24
    static let rowHeight: CGFloat = 42
    static let conclusionHeight: CGFloat = 46

    func isSameSite(_ address: Address) -> Bool { address.scheme == base.scheme && address.domain == base.domain }

    func isSameOrigin(_ address: Address) -> Bool {
        isSameSite(address) && address.subdomain == base.subdomain && address.port == base.port
    }

    private var sceneSteps: [SceneStep] {
        steps.indices.map { step in
            let rows = steps[step].rows.map { row in
                let results = "オリジンは\(isSameOrigin(row) ? "同じ" : "別")、サイトは\(isSameSite(row) ? "同じ" : "別")"
                return SceneBeat(motion: 1.6, text: row.difference + results, spokenText: "\(row.difference)と、\(results)")
            }
            guard rows.isEmpty else {
                return SceneStep(steps[step].caption, beats: rows + (step == steps.count - 1 ? [SceneBeat(motion: 0.5, text: conclusion)] : []))
            }
            return SceneStep(steps[step].caption, opening: ["基準のURL", "\(base.scheme)://\(base.subdomain)\(base.domain)"], beats: [
                SceneBeat(motion: 1.2, text: "オリジン：スキームホストポート", spokenText: "オリジンは、スキーム、ホスト、ポートの組"),
                SceneBeat(motion: 1.2, text: "サイト：スキーム登録できるドメイン", spokenText: "サイトは、スキームと、登録できるドメインの組"),
            ])
        }
    }

    func scene(id: String) -> KnowledgeScene {
        let sceneSteps = sceneSteps
        let height = Self.baseHeight + Self.headerHeight + CGFloat(steps.flatMap(\.rows).count) * Self.rowHeight + Self.conclusionHeight
        return KnowledgeScene(
            id: id,
            height: height,
            steps: sceneSteps,
            captionPositions: steps.indices.map { step in
                let rows = steps[...step].flatMap(\.rows).count
                if step == steps.count - 1 { return height }
                return Self.baseHeight + (rows == 0 ? 0 : Self.headerHeight + CGFloat(rows) * Self.rowHeight)
            }
        ) { moment in
            SiteOriginDiagramView(diagram: self, ranges: sceneSteps.map(\.beatRanges), moment: moment)
        }
    }
}

private struct SiteOriginDiagramView: View {
    let diagram: SiteOriginDiagram
    /// 段階ごとの、動きの始まりと終わり
    let ranges: [[ClosedRange<Double>]]
    let moment: SceneMoment
    private let cellWidth: CGFloat = 54
    private let nameWidth: CGFloat = 54

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            base.frame(height: SiteOriginDiagram.baseHeight, alignment: .top)
            HStack(spacing: 6) {
                Text("比べるURL").frame(maxWidth: .infinity, alignment: .leading)
                Text("オリジン").frame(width: cellWidth)
                Text("サイト").frame(width: cellWidth)
            }
            .font(.system(size: 11.5, weight: .semibold))
            .foregroundStyle(.secondary)
            .frame(height: SiteOriginDiagram.headerHeight)
            .opacity(moment.progress(of: 1).part(0, 0.05))
            ForEach(diagram.steps.indices, id: \.self) { step in
                let rows = diagram.steps[step].rows
                ForEach(rows.indices, id: \.self) { index in
                    row(rows[index], progress: progress(step: step, beat: index)).frame(height: SiteOriginDiagram.rowHeight)
                }
            }
            Text(diagram.conclusion)
                .font(.system(size: 11, weight: .medium))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .noteBackground(DiagramTone.note.color)
                .frame(height: SiteOriginDiagram.conclusionHeight, alignment: .bottom)
                .opacity(progress(step: ranges.count - 1, beat: ranges[ranges.count - 1].count - 1))
        }
    }

    private func progress(step: Int, beat: Int) -> Double { moment.progress(of: step).part(ranges[step][beat]) }

    /// 基準のURLと、オリジン・サイトが見る部分の名前
    private var base: some View {
        let address = diagram.base
        let origin = progress(step: 0, beat: 0), site = progress(step: 0, beat: 1)
        return Grid(alignment: .leading, horizontalSpacing: 0, verticalSpacing: 6) {
            GridRow {
                name("基準のURL", tone: nil, progress: 1)
                ForEach([address.scheme, "://", address.subdomain, address.domain], id: \.self) {
                    Text($0).font(.system(size: 14, weight: .medium, design: .monospaced))
                }
                // 省略されているが、オリジンが見る部分
                Text("(:443)").font(.system(size: 11, design: .monospaced)).foregroundStyle(.secondary).frame(width: 44)
            }
            .frame(height: 24)
            GridRow {
                name("オリジン", tone: .request, progress: origin)
                bar("スキーム", tone: .request, progress: origin.part(0, 0.3))
                Color.clear
                bar("ホスト", tone: .request, progress: origin.part(0.35, 0.65)).gridCellColumns(2)
                bar("ポート", tone: .request, progress: origin.part(0.7, 1))
            }
            .frame(height: 24)
            GridRow {
                name("サイト", tone: .response, progress: site)
                bar("スキーム", tone: .response, progress: site.part(0, 0.4))
                Color.clear
                Color.clear
                bar("登録できるドメイン", tone: .response, progress: site.part(0.5, 1))
                Color.clear
            }
            .frame(height: 24)
        }
        .fixedSize(horizontal: true, vertical: false)
    }

    private func name(_ text: String, tone: DiagramTone?, progress: Double) -> some View {
        Text(text)
            .font(.system(size: tone == nil ? 10 : 11.5, weight: .semibold))
            .foregroundStyle(tone.map { AnyShapeStyle($0.color) } ?? AnyShapeStyle(.secondary))
            .lineLimit(1)
            .frame(width: nameWidth, alignment: .leading)
            .opacity(progress.part(0, 0.3))
    }

    private func bar(_ text: String, tone: DiagramTone, progress: Double) -> some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(tone.color.opacity(0.25))
            .overlay { RoundedRectangle(cornerRadius: 4).strokeBorder(tone.color, lineWidth: 1.5) }
            // 文字の幅が列の幅に影響しないよう、重ねて表示する
            .overlay { Text(text).font(.system(size: 10, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8).padding(.horizontal, 1) }
            .padding(.horizontal, 1)
            .opacity(progress)
    }

    private func row(_ address: SiteOriginDiagram.Address, progress: Double) -> some View {
        let base = diagram.base
        return HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 2) {
                (part(address.scheme, isDifferent: address.scheme != base.scheme) + Text("://")
                    + part(address.subdomain, isDifferent: address.subdomain != base.subdomain)
                    + part(address.domain, isDifferent: address.domain != base.domain)
                    + part(address.port, isDifferent: address.port != base.port)
                    + part(address.path, isDifferent: address.path != base.path))
                    .font(.system(size: 11, design: .monospaced))
                    .minimumScaleFactor(0.8)
                Text(address.difference).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
            cell(isSame: diagram.isSameOrigin(address), progress: progress.part(0.4, 0.65))
            cell(isSame: diagram.isSameSite(address), progress: progress.part(0.7, 1))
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
            .frame(width: cellWidth, height: 26)
            .background(color.opacity(0.25), in: .rect(cornerRadius: 5))
            .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(color, lineWidth: 1.5) }
            .opacity(progress)
    }
}

extension SiteOriginDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(base: field("base"), steps: field.list("steps"), conclusion: field("conclusion"))
    }
}

extension SiteOriginDiagram.Address: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(subdomain: field("subdomain"), domain: field("domain"))
        try field.update(&scheme, "scheme")
        try field.update(&port, "port")
        try field.update(&path, "path")
        try field.update(&difference, "difference")
    }
}

extension SiteOriginDiagram.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), rows: field("rows"))
    }
}
