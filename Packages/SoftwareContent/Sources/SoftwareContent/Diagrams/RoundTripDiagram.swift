import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 利用者とサーバーの間の往復と、かかった時間の帯を上下に並べ、距離による違いを比べる図
struct RoundTripDiagram {
    /// 1回の往復。`name` は矢印の上に書く、往復の目的
    struct Trip {
        var name = ""
        var color: Color
    }

    /// 続けて動かす往復と、その間に伸びる帯
    struct Period {
        var milliseconds: Double
        var label = ""
        var color: Color
        var trips: [Trip]
        var motion: TimeInterval
    }

    /// 1つの段階で描く、利用者とサーバーの組
    struct Route {
        var caption: String
        var title: String
        /// 1行目が名前、2行目が場所
        var server: String
        /// 利用者とサーバーの間の長さ。図の幅を 1 とする
        var distance: Double
        var periods: [Period]
        /// サーバーの右に書く説明
        var note = ""
        var result: String

        var trips: [Trip] { periods.flatMap(\.trips) }
    }

    /// 1行目が名前、2行目が場所
    var user: String
    var routes: [Route]
    /// 帯の右端の時刻
    var end: Double
    var axisLabel: String

    static let titleHeight: CGFloat = 24
    static let tripHeight: CGFloat = 27
    static let barHeight: CGFloat = 24
    static let barSpacing: CGFloat = 8
    static let routeSpacing: CGFloat = 16
    static let axisHeight: CGFloat = 22

    func scene(id: String) -> KnowledgeScene {
        let steps = routes.map { route in
            SceneStep(route.caption, opening: [route.title, route.server], beats: route.periods.map { period in
                SceneBeat(motion: period.motion, text: (period.trips.map(\.name) + [period.label]).filter { !$0.isEmpty }.joined(separator: "、"))
            } + [SceneBeat(motion: 0.5, text: [route.note, route.result].filter { !$0.isEmpty }.joined(separator: "、"))])
        }
        let bottoms = routes.indices.map { index in
            routes[...index].reduce(-Self.routeSpacing) { $0 + height(of: $1) + Self.routeSpacing }
        }
        return KnowledgeScene(
            id: id,
            height: (bottoms.last ?? 0) + Self.axisHeight,
            steps: steps,
            captionPositions: bottoms.dropLast() + [.infinity]
        ) { moment in
            RoundTripDiagramView(diagram: self, steps: steps, moment: moment)
        }
    }

    private func height(of route: Route) -> CGFloat {
        Self.titleHeight + CGFloat(route.trips.count) * Self.tripHeight + Self.barSpacing + Self.barHeight
    }
}

private struct RoundTripDiagramView: View {
    let diagram: RoundTripDiagram
    let steps: [SceneStep]
    let moment: SceneMoment
    private let boxWidth: CGFloat = 66

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(diagram.routes.indices, id: \.self) { index in
                routeView(diagram.routes[index], ranges: steps[index].beatRanges, progress: moment.progress(of: index))
                    .opacity(moment.step >= index ? 1 : 0.3)
                    .padding(.bottom, index == diagram.routes.count - 1 ? 0 : RoundTripDiagram.routeSpacing)
            }
            HStack(spacing: 4) {
                Text(diagram.axisLabel)
                Image(systemName: "arrow.right")
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .frame(height: RoundTripDiagram.axisHeight)
        }
    }

    private func routeView(_ route: RoundTripDiagram.Route, ranges: [ClosedRange<Double>], progress: Double) -> some View {
        let periods = route.periods.indices.map { progress.part(ranges[$0]) }
        let conclusion = progress.part(ranges[ranges.count - 1])
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(route.title).font(.system(size: 13, weight: .semibold))
                Spacer()
                Text(route.result).font(.system(size: 12, weight: .semibold).monospacedDigit()).opacity(conclusion)
            }
            .frame(height: RoundTripDiagram.titleHeight, alignment: .top)
            GeometryReader { geometry in
                HStack(spacing: 0) {
                    place(diagram.user)
                    VStack(spacing: 0) {
                        ForEach(route.periods.indices, id: \.self) { index in
                            let trips = route.periods[index].trips
                            ForEach(trips.indices, id: \.self) { trip in
                                RoundTrip(
                                    trip: trips[trip],
                                    progress: periods[index].part(Double(trip) / Double(trips.count), Double(trip + 1) / Double(trips.count))
                                )
                            }
                        }
                    }
                    .frame(width: geometry.size.width * route.distance)
                    place(route.server)
                    Text(route.note)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(DiagramTone.response.color)
                        .multilineTextAlignment(.leading)
                        .padding(.leading, 10)
                        .fixedSize()
                        .opacity(conclusion)
                }
            }
            .frame(height: CGFloat(route.trips.count) * RoundTripDiagram.tripHeight)
            .padding(.bottom, RoundTripDiagram.barSpacing)
            GeometryReader { geometry in
                bars(route.periods, progress: periods, scale: geometry.size.width / diagram.end)
            }
            .frame(height: RoundTripDiagram.barHeight)
        }
    }

    private func place(_ text: String) -> some View {
        let lines = text.components(separatedBy: "\n")
        return VStack(spacing: 2) {
            Text(lines[0]).font(.system(size: 12, weight: .semibold))
            ForEach(lines.dropFirst(), id: \.self) { Text($0).font(.system(size: 10.5)).foregroundStyle(.secondary) }
        }
        .frame(width: boxWidth)
        .frame(maxHeight: .infinity)
        .background(Color.primary.opacity(0.09), in: .rect(cornerRadius: 7))
    }

    private func bars(_ periods: [RoundTripDiagram.Period], progress: [Double], scale: CGFloat) -> some View {
        ZStack(alignment: .leading) {
            Rectangle().fill(Color.primary.opacity(0.05))
            HStack(spacing: 0) {
                ForEach(periods.indices, id: \.self) { index in
                    if progress[index] > 0 {
                        RoundedRectangle(cornerRadius: 3).fill(periods[index].color.opacity(0.45))
                            .overlay { RoundedRectangle(cornerRadius: 3).strokeBorder(periods[index].color) }
                            .overlay {
                                Text(periods[index].label)
                                    .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                                    .fixedSize()
                                    .opacity(progress[index].part(0.95, 1))
                            }
                            .padding(.trailing, 1)
                            .frame(width: max(periods[index].milliseconds * scale * progress[index], 2))
                    }
                }
            }
        }
    }
}

/// 上の矢印でサーバーへ行き、下の矢印で利用者へ戻る
private struct RoundTrip: View {
    let trip: RoundTripDiagram.Trip
    let progress: Double

    var body: some View {
        GeometryReader { geometry in
            let start: CGFloat = 4, end = geometry.size.width - 4
            arrow(from: start, to: end, y: 17, progress: progress.part(0, 0.5))
            arrow(from: end, to: start, y: 23, progress: progress.part(0.5, 1))
            Text(trip.name)
                .font(.system(size: 11, weight: .medium))
                .fixedSize()
                .position(x: geometry.size.width / 2, y: 7)
                .opacity(progress.part(0, 0.15))
        }
        .frame(height: RoundTripDiagram.tripHeight)
    }

    @ViewBuilder
    private func arrow(from: CGFloat, to: CGFloat, y: CGFloat, progress: Double) -> some View {
        if progress > 0 {
            let tip = from + (to - from) * progress, direction: CGFloat = to > from ? 1 : -1
            Path { path in
                path.move(to: CGPoint(x: from, y: y))
                path.addLine(to: CGPoint(x: tip, y: y))
            }
            .stroke(trip.color, lineWidth: 1.5)
            Path.arrowHead(at: CGPoint(x: tip, y: y), direction: CGVector(dx: direction, dy: 0), length: 6, halfWidth: 3.5, travel: abs(tip - from))
                .fill(trip.color)
        }
    }
}

extension RoundTripDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        try self.init(user: field("user"), routes: field.list("routes"), end: field("end"), axisLabel: field("axisLabel"))
    }
}

extension RoundTripDiagram.Route: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), title: field("title"), server: field("server"), distance: field("distance"), periods: field("periods"), result: field("result"))
        try field.update(&note, "note")
    }
}

extension RoundTripDiagram.Period: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(milliseconds: field("milliseconds"), color: field("color", in: Color.diagramColors), trips: field("trips"), motion: field.motion())
        try field.update(&label, "label")
    }
}

extension RoundTripDiagram.Trip: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(color: field("color", in: Color.diagramColors))
        try field.update(&name, "name")
    }
}
