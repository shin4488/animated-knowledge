import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// テーブルの行、インデックスのノード、サーバーなどを四角で並べ、処理が進む順に色と矢印を付ける図
struct BlockDiagram {
    struct Block {
        /// `note` は、近くの四角や矢印の意味を書く吹き出し。`line` は、ほかの四角に重ねて左ぞろえで並べる、コードやデータの1行
        enum Style: String, SettingChoice { case box, label, note, line }
        var id: String
        /// 空のときは表示しない。後の段階で文字が入ると現れる。空白1つにすると、文字のない四角を表示する
        var text: String
        /// 左端の位置と幅。図の幅を 1 とする
        var x: Double
        var width: Double
        /// 上端の位置（ポイント）。重ならないように、`height` を足した位置より下に次の四角を置く
        var y: CGFloat
        var style = Style.box
        /// 表示する行の数。途中の段階で増えるときは、最も多い数にする
        var lines = 1
        /// 複数の行のそろえ方。字下げのあるコードは、左にそろえる
        var alignment = TextAlignment.center

        var height: CGFloat { style == .line ? 18 : 26 + 14 * CGFloat(lines - 1) }
        var maxY: CGFloat { y + height }

        /// すぐ上かすぐ下に置かれている。見出しと、それが指す四角の組を見分けるために使う
        func isAdjacent(to other: Block) -> Bool {
            y <= other.maxY + 6 && other.y <= maxY + 6 && x < other.x + other.width && other.x < x + width
        }
    }

    enum Event: Sendable {
        case mark([String], DiagramTone)
        /// `label` は矢印の中ほどに書く、運ぶものや意味。`isBlocked` は、途中で止まって届かないことを示す
        case link(from: String, to: String, DiagramTone, label: String? = nil, isBlocked: Bool = false)
        /// 今どれを指しているかを表す矢印。運ぶ動きではなく状態なので、段階が進んでも薄くしない。同じ四角からもう一度引くと、矢印の先が、前に指していた四角から移る
        case point(from: String, to: String, DiagramTone? = nil)
        /// 実行しているコードの行に色を付ける。次の行へ移ると、前の行の色は消える。`text` は行の文字で、読む時間を取るために使う
        case run(String, text: String)
        /// 文字を変える。`tone` を渡すと、同時に色も付ける。設定ファイルで `number` に数を書くと、端末の地域に合わせた桁区切りにして `text` の前に付ける
        case text(String, String, DiagramTone? = nil)
        /// 書き換える前の文字を読む間、四角を囲む。段階の最初の動きで書き換えるときに、図の部品が加える
        case outline([String], text: String)
        /// 同時に起きること。矢印を含むときは、色と文字の変化を、矢印が届いてから起こす
        case together([Event])

        fileprivate var parts: [Event] {
            switch self {
            case .together(let events): events.flatMap(\.parts)
            case .text(let id, let text, let tone?): [.text(id, text), .mark([id], tone)]
            default: [self]
            }
        }

        /// 動く四角と、矢印の両端の四角
        var blockIDs: [String] {
            switch self {
            case .mark(let ids, _): ids
            case .link(let from, let to, _, _, _), .point(let from, let to, _): [from, to]
            case .text(let id, _, _), .run(let id, _): [id]
            case .outline(let ids, _): ids
            case .together(let events): events.flatMap(\.blockIDs)
            }
        }

        fileprivate var isLink: Bool {
            switch self {
            case .link, .point: true
            default: false
            }
        }
        fileprivate var pointer: (from: String, to: String, tone: DiagramTone?)? {
            if case .point(let from, let to, let tone) = self { (from, to, tone) } else { nil }
        }
        fileprivate var hasLink: Bool { parts.contains(where: \.isLink) }

        /// 四角の文字 `old` を、一部でも消して書き換える
        fileprivate func replaces(_ old: String, in block: String) -> Bool {
            parts.contains { part in
                guard case .text(block, let new, _) = part else { return false }
                return old.components(separatedBy: "\n").contains { !$0.isBlank && !new.contains($0) }
            }
        }

        /// 進み具合を、含まれる動きごとに分ける
        fileprivate func timedParts(progress: Double) -> [(event: Event, progress: Double)] {
            let arrival = hasLink && !parts.allSatisfy(\.isLink) ? 0.8 : nil
            return parts.map { part in
                guard let arrival else { return (part, progress) }
                return (part, part.isLink ? progress.part(0, arrival) : progress.part(arrival, 1))
            }.filter { $0.progress > 0 }
        }

        fileprivate var beat: SceneBeat {
            // 囲む文字は、段階の始めに読み上げている
            if case .outline(_, let text) = self { return SceneBeat(motion: 0.5, text: text, spokenText: "") }
            let texts: [(shown: String, spoken: String)] = parts.compactMap { part in
                switch part {
                case .link(_, _, _, let label?, true): (label + "✕", label + "（届かない）")
                case .link(_, _, _, nil, true): ("✕", "届かない")
                case .link(_, _, _, let label?, false): (label, label)
                case .text(_, let text, _): text.isBlank ? nil : (text, text.joiningVerticalText)
                case .run(_, let text): (text, text)
                case .link, .point, .mark, .outline, .together: nil
                }
            }
            return SceneBeat(
                motion: !hasLink ? 0.5 : parts.count == 1 ? 1.1 : 1.3,
                text: texts.map(\.shown).joined(), spokenText: texts.map(\.spoken).joined(separator: "、")
            )
        }
    }

    struct Step {
        var caption: String
        var events: [Event]
        /// それまでの色・矢印・文字の変更を消してから始める。先頭に並べた、色を付けない文字の変更と `point` は、はじめから表示しておく
        var startsNewPage = false

        fileprivate var initialTexts: ArraySlice<Event> {
            guard startsNewPage else { return [] }
            return events.prefix {
                switch $0 {
                case .text(_, _, nil), .point(_, _, nil): true
                default: false
                }
            }
        }

        fileprivate var timedEvents: ArraySlice<Event> { events.dropFirst(initialTexts.count) }
    }

    var blocks: [Block]
    /// はじめから引いておく線。索引の親子関係など
    var lines: [(from: String, to: String)] = []
    var steps: [Step]

    var height: CGFloat { blocks.map(\.maxY).max() ?? 0 }

    /// 段階ごとの、説明文を差し込む位置。動く四角と矢印の下端とし、表示中の四角、見出しと四角の組、矢印、`frames` の途中に当たるときは、その下まで下げる
    func captionPositions(avoiding frames: (_ step: Int) -> [ClosedRange<CGFloat>] = { _ in [] }) -> [CGFloat] {
        let spans = Dictionary(uniqueKeysWithValues: blocks.map { ($0.id, $0.y ... $0.maxY) })
        func span(_ first: String, _ second: String) -> ClosedRange<CGFloat> {
            min(spans[first]!.lowerBound, spans[second]!.lowerBound) ... max(spans[first]!.upperBound, spans[second]!.upperBound)
        }
        // 縦にまっすぐな線は、途中に説明文が入っても、続いていることが分かる
        let centers = Dictionary(uniqueKeysWithValues: blocks.map { ($0.id, $0.x + $0.width / 2) })
        let slantedLines = lines.filter { abs(centers[$0.from]! - centers[$0.to]!) > 0.01 }.map { span($0.from, $0.to) }
        return steps.indices.map { step in
            let events = startedEvents(at: SceneMoment(step: step, progress: 1)).map(\.event)
            let shown = blocks.filter { !text(of: $0, after: events).isEmpty }
            let labeled = shown.filter { $0.style != .box }.flatMap { label in
                shown.filter { $0.style == .box && $0.isAdjacent(to: label) }.map { span(label.id, $0.id) }
            }
            let pointers = Dictionary(grouping: events.compactMap(\.pointer), by: \.from).compactMapValues(\.last)
            let links = events.compactMap { event in
                if case .link(let from, let to, _, _, _) = event { span(from, to) } else { nil }
            } + pointers.values.map { span($0.from, $0.to) }
            let avoided = shown.map { spans[$0.id]! } + labeled + slantedLines + links + frames(step)
            var position = steps[step].timedEvents.flatMap(\.blockIDs).map { spans[$0]!.upperBound }.max() ?? height
            while let span = avoided.first(where: { $0.lowerBound < position && position < $0.upperBound }) {
                position = span.upperBound
            }
            return position
        }
    }

    func text(of block: Block, after events: [Event]) -> String {
        events.reduce(block.text) { current, event in
            if case .text(block.id, let text, _) = event { text } else { current }
        }
    }

    /// ページの始めに、まとめて現れる文字。前のページでも同じ四角にあった文字は除く
    private func openingTexts(of step: Int) -> [(id: String, text: String)] {
        guard step == 0 || steps[step].startsNewPage else { return [] }
        let previousPage = steps[..<step].lastIndex(where: \.startsNewPage) ?? 0
        let previous = step == 0 ? [] : steps[previousPage ..< step].flatMap(\.events).flatMap(\.parts)
        return blocks.compactMap { block in
            let text = text(of: block, after: Array(steps[step].initialTexts))
            return text.isBlank || (step > 0 && text == self.text(of: block, after: previous)) ? nil : (block.id, text)
        }
    }

    /// 段階の中で順に起こす動き。始めに現れた文字を最初の動きで書き換えるときは、読めるよう、その前に四角を囲む。書き足すだけなら、元の文字は読めるため囲まない
    private func timedEvents(of step: Int) -> [Event] {
        let events = Array(steps[step].timedEvents)
        guard let first = events.first else { return [] }
        let replaced = openingTexts(of: step).filter { first.replaces($0.text, in: $0.id) }
        return replaced.isEmpty ? events : [.outline(replaced.map { $0.id }, text: replaced.map { $0.text }.joined())] + events
    }

    private func sceneStep(_ step: Int, opening: [String] = []) -> SceneStep {
        let beats = timedEvents(of: step).map(\.beat)
        return SceneStep(steps[step].caption, opening: opening, beats: beats.isEmpty ? [SceneBeat(motion: 0.5, text: "")] : beats)
    }

    /// 段階の中で、`ids` の四角の文字が初めて変わる動きの進み具合。変わらない段階では 1
    func firstTextProgress(in ids: Set<String>, at moment: SceneMoment) -> Double {
        func changesText(_ event: Event) -> Bool { if case .text(let id, _, _) = event { ids.contains(id) } else { false } }
        guard let first = zip(timedEvents(of: moment.step), sceneStep(moment.step).beatRanges).first(where: { $0.0.parts.contains(where: changesText) }) else { return 1 }
        return first.0.timedParts(progress: moment.progress.part(first.1)).first { changesText($0.event) }?.progress ?? 0
    }

    /// `frameTitles` は、段階の始めに現れる、図の外側の文字
    func scene(id: String, frameTitles: (_ step: Int) -> [String]) -> KnowledgeScene {
        KnowledgeScene(
            id: id,
            height: height,
            steps: steps.indices.map { sceneStep($0, opening: frameTitles($0) + openingTexts(of: $0).map { $0.text }) },
            captionPositions: captionPositions()
        ) { moment in
            BlockDiagramView(diagram: self, moment: moment)
        }
    }

    /// 表示中のページで始まった動きと、それぞれの進み具合。`emphasis` は、次の段階へ進むと下がる
    func startedEvents(at moment: SceneMoment) -> [(event: Event, progress: Double, emphasis: Double)] {
        let firstStep = steps[...moment.step].lastIndex(where: \.startsNewPage) ?? 0
        return (firstStep ... moment.step).flatMap { index in
            let timed = zip(timedEvents(of: index), sceneStep(index).beatRanges).map { ($0, moment.progress(of: index).part($1)) }
            let emphasis = moment.emphasis(of: index)
            return (steps[index].initialTexts.map { ($0, 1) } + timed.filter { $0.1 > 0 }).flatMap { event, progress in
                event.timedParts(progress: progress).map { ($0.event, $0.progress, emphasis) }
            }
        }
    }
}

private struct BlockDiagramView: View {
    let diagram: BlockDiagram
    let moment: SceneMoment
    @Environment(\.diagramBackdrops) private var backdrops

    var body: some View {
        let events = diagram.startedEvents(at: moment)
        GeometryReader { geometry in
            let frames = Dictionary(uniqueKeysWithValues: diagram.blocks.map { ($0.id, frame(of: $0, width: geometry.size.width)) })
            ZStack(alignment: .topLeading) {
                ForEach(diagram.lines.indices, id: \.self) { index in
                    let ends = Self.ends(from: frames[diagram.lines[index].from]!, to: frames[diagram.lines[index].to]!)
                    Path { path in
                        path.move(to: ends.start)
                        path.addLine(to: ends.end)
                    }
                    .stroke(Color.primary.opacity(0.25), lineWidth: 1)
                }
                ForEach(diagram.blocks, id: \.id) { block in
                    blockView(block, events: events)
                        .multilineTextAlignment(block.alignment)
                        .frame(width: frames[block.id]!.width, height: frames[block.id]!.height)
                        .scaleEffect(Self.scale(of: block, width: frames[block.id]!.width, events: events))
                        .offset(x: frames[block.id]!.minX, y: frames[block.id]!.minY)
                }
                ForEach(diagram.blocks, id: \.id) { block in
                    pointer(from: block.id, frames: frames, events: events)
                }
                ForEach(events.indices, id: \.self) { index in
                    if case .link(let from, let to, let tone, let label, let isBlocked) = events[index].event {
                        let ends = Self.ends(from: frames[from]!, to: frames[to]!)
                        BlockArrow(
                            start: ends.start, end: ends.end, color: tone.color,
                            label: label, isBlocked: isBlocked, progress: events[index].progress,
                            emphasis: events[index].emphasis,
                            backdrops: { point in
                                backdrops.filter {
                                    ($0.x * geometry.size.width ... ($0.x + $0.width) * geometry.size.width).contains(point.x)
                                        && ($0.y ... $0.y + $0.height).contains(point.y)
                                }.map(\.color)
                            }
                        )
                        .opacity(1 - Self.replacement(of: events[index].event, in: events[(index + 1)...]))
                    }
                }
            }
        }
    }

    /// 今どれを指しているかを表す矢印。出発する四角の中の値だと分かるよう、根元に丸を付ける
    @ViewBuilder
    private func pointer(from id: String, frames: [String: CGRect], events: [(event: BlockDiagram.Event, progress: Double, emphasis: Double)]) -> some View {
        let moves = events.compactMap { item in item.event.pointer.map { (pointer: $0, progress: item.progress) } }.filter { $0.pointer.from == id }
        if let last = moves.last {
            let ends = Self.ends(from: frames[id]!, to: frames[last.pointer.to]!)
            let color = Self.pointerColor(last.pointer.tone)
            if let previous = moves.dropLast().last {
                let previousEnds = Self.ends(from: frames[id]!, to: frames[previous.pointer.to]!)
                PointerArrow(
                    start: Self.point(from: previousEnds.start, to: ends.start, at: last.progress),
                    tip: Self.point(from: previousEnds.end, to: ends.end, at: last.progress),
                    color: Self.pointerColor(previous.pointer.tone).mix(with: color, by: last.progress)
                )
            } else {
                PointerArrow(start: ends.start, tip: Self.point(from: ends.start, to: ends.end, at: last.progress), color: color)
            }
        }
    }

    private static func pointerColor(_ tone: DiagramTone?) -> Color { tone?.color ?? .primary.opacity(0.6) }

    private static func point(from start: CGPoint, to end: CGPoint, at progress: Double) -> CGPoint {
        CGPoint(x: start.x + (end.x - start.x) * progress, y: start.y + (end.y - start.y) * progress)
    }

    /// 同じ四角の間に、後から引かれた矢印の進み具合。前の矢印と文字が重ならないよう、入れ替える
    private static func replacement(
        of event: BlockDiagram.Event, in later: ArraySlice<(event: BlockDiagram.Event, progress: Double, emphasis: Double)>
    ) -> Double {
        guard case .link(let from, let to, _, _, _) = event else { return 0 }
        let link = later.first { if case .link(from, to, _, _, _) = $0.event { true } else { false } }
        return (link?.progress ?? 0).part(0, 0.3)
    }

    /// 色や文字が変わる間だけ少し小さくし、どこが変わったかに気付けるようにする。大きくすると、図の端で切れたり、説明文を挟んだ下側にはみ出したりする
    private static func scale(of block: BlockDiagram.Block, width: CGFloat, events: [(event: BlockDiagram.Event, progress: Double, emphasis: Double)]) -> CGFloat {
        let progress = events.last { item in
            switch item.event {
            case .mark(let ids, _), .outline(let ids, _): ids.contains(block.id)
            case .text(let id, _, _): id == block.id
            case .link, .point, .run, .together: false
            }
        }?.progress ?? 1
        // 幅の広い四角は、割合のままだと大きく縮むため、縮む幅を抑える
        return 1 - min(0.08, 4 / width) * sin(.pi * progress)
    }

    private func frame(of block: BlockDiagram.Block, width: CGFloat) -> CGRect {
        CGRect(x: block.x * width, y: block.y, width: block.width * width, height: block.height)
    }

    @ViewBuilder
    private func blockView(_ block: BlockDiagram.Block, events: [(event: BlockDiagram.Event, progress: Double, emphasis: Double)]) -> some View {
        let text = diagram.text(of: block, after: events.map(\.event))
        let marks = events.compactMap { item in
            if case .mark(let ids, let tone) = item.event, ids.contains(block.id) { (tone: tone, progress: item.progress) } else { nil }
        }
        let outline = events.last { $0.event.blockIDs.contains(block.id) }.flatMap { if case .outline = $0.event { $0.progress } else { nil } } ?? 0
        if !text.isEmpty {
            blockLabel(block, text: text, marks: marks, running: Self.running(block.id, events: events))
                .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(Color.primary.opacity(0.6 * outline), lineWidth: 1.5) }
        }
    }

    /// 実行している行の色の濃さ
    private static func running(_ id: String, events: [(event: BlockDiagram.Event, progress: Double, emphasis: Double)]) -> Double {
        let runs = events.compactMap { item in
            if case .run(let line, _) = item.event { (line: line, progress: item.progress) } else { nil }
        }
        guard let last = runs.last else { return 0 }
        let previous = runs.dropLast().last?.line == id ? 1 - last.progress : 0
        return last.line == id ? max(last.progress, previous) : previous
    }

    @ViewBuilder
    private func blockLabel(_ block: BlockDiagram.Block, text: String, marks: [(tone: DiagramTone, progress: Double)], running: Double) -> some View {
        switch block.style {
        case .box:
            let color = MarkColor(marks).color
            label(text)
                .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                .background(color.opacity(0.28), in: .rect(cornerRadius: 5))
                .background(Color.primary.opacity(0.07), in: .rect(cornerRadius: 5))
                .overlay { RoundedRectangle(cornerRadius: 5).strokeBorder(color, lineWidth: 1.5) }
        case .label:
            label(text)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(marks.last.map { AnyShapeStyle($0.tone.color) } ?? AnyShapeStyle(.secondary))
        case .note:
            label(text)
                .font(.system(size: 11, weight: .medium))
                .noteBackground((marks.last?.tone ?? .note).color)
        case .line:
            label(text, alignment: .leading)
                .font(.system(size: 11.5, design: .monospaced))
                .background(MarkColor(marks).color.opacity(0.28), in: .rect(cornerRadius: 4))
                .background(DiagramTone.request.color.opacity(0.28 * running), in: .rect(cornerRadius: 4))
        }
    }

    private func label(_ text: String, alignment: Alignment = .center) -> some View {
        Text(text)
            .lineLimit(text.lineCount)
            .minimumScaleFactor(0.8)
            // 文字のない四角は、量を表す細い帯にも使う
            .padding(.horizontal, text.isBlank ? 0 : 4)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: alignment)
    }

    /// 横に離れていれば向かい合う辺の中央どうし、そうでなければ中心を結ぶ線のうち四角の外側にある部分の両端
    private static func ends(from: CGRect, to: CGRect) -> (start: CGPoint, end: CGPoint) {
        if to.minX > from.maxX {
            return (CGPoint(x: from.maxX + 1, y: from.midY), CGPoint(x: to.minX - 1, y: to.midY))
        }
        return (edge(of: from, toward: to), edge(of: to, toward: from))
    }

    private static func edge(of rect: CGRect, toward other: CGRect) -> CGPoint {
        let dx = other.midX - rect.midX, dy = other.midY - rect.midY
        let scale = min(
            dx == 0 ? .infinity : (rect.width / 2 + 1) / abs(dx),
            dy == 0 ? .infinity : (rect.height / 2 + 1) / abs(dy)
        )
        return CGPoint(x: rect.midX + dx * scale, y: rect.midY + dy * scale)
    }
}

private struct PointerArrow: View {
    let start: CGPoint
    let tip: CGPoint
    let color: Color

    var body: some View {
        let length = hypot(tip.x - start.x, tip.y - start.y)
        let direction = CGVector(dx: (tip.x - start.x) / max(length, 1), dy: (tip.y - start.y) / max(length, 1))
        ZStack(alignment: .topLeading) {
            Path { path in
                path.move(to: start)
                path.addLine(to: tip)
            }
            .stroke(color, lineWidth: 1.5)
            Path(ellipseIn: CGRect(x: start.x - 3, y: start.y - 3, width: 6, height: 6)).fill(color)
            Path.arrowHead(at: tip, direction: direction, length: 7, halfWidth: 4, travel: length).fill(color)
        }
    }
}

private struct BlockArrow: View {
    let start: CGPoint
    let end: CGPoint
    let color: Color
    let label: String?
    let isBlocked: Bool
    let progress: Double
    let emphasis: Double
    /// その位置の後ろに敷いてある枠の色
    let backdrops: (CGPoint) -> [Color]

    var body: some View {
        let color = color.opacity(emphasis)
        let reach = isBlocked ? 0.55 : 1
        let travel = progress * reach
        let tip = CGPoint(x: start.x + (end.x - start.x) * travel, y: start.y + (end.y - start.y) * travel)
        let length = max(hypot(end.x - start.x, end.y - start.y), 1)
        let direction = CGVector(dx: (end.x - start.x) / length, dy: (end.y - start.y) / length)
        ZStack(alignment: .topLeading) {
            Path { path in
                path.move(to: start)
                path.addLine(to: tip)
            }
            .stroke(color, style: StrokeStyle(lineWidth: 2, dash: isBlocked ? [4, 3] : []))
            if isBlocked, progress >= 1 {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(DiagramTone.failure.color.opacity(emphasis))
                    .position(tip)
            } else {
                Path.arrowHead(at: tip, direction: direction, length: 7, halfWidth: 4, travel: length * travel).fill(color)
            }
            if let label {
                // 横向きの矢印では線の上に、縦や斜めの矢印では線に重ねて置く。伸びている間に四角と重ならないよう、伸び終わったときの中央に置く
                let isHorizontal = abs(end.x - start.x) > abs(end.y - start.y) * 2
                let middle = isHorizontal ? 0.5 : reach / 2
                let center = CGPoint(x: start.x + (end.x - start.x) * middle, y: start.y + (end.y - start.y) * middle)
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .multilineTextAlignment(.center)
                    // 背景は薄くせず、下の線が文字に透けないようにする
                    .foregroundStyle(.primary.opacity(emphasis))
                    .padding(.horizontal, 3)
                    .background {
                        if !isHorizontal {
                            Rectangle().fill(StageBackground())
                            ForEach(Array(backdrops(center).enumerated()), id: \.offset) { _, color in color }
                        }
                    }
                    .fixedSize()
                    .opacity(progress.part(0.2, 0.5))
                    .position(x: center.x, y: center.y - (isHorizontal ? (isBlocked ? 9 : 5) + 7 * CGFloat(label.lineCount) : 0))
            }
        }
    }
}

extension BlockDiagram: DiagramSetting {
    init(_ field: SettingFields) throws {
        var lines: [[String]] = []
        try field.update(&lines, "lines")
        try self.init(blocks: field.list("blocks"), lines: lines.map { try field.pair($0, at: "lines") }, steps: field.list("steps"))
        try field.checkUnique(blocks.map(\.id))
        try field.check(steps.flatMap(\.events).flatMap(\.blockIDs) + lines.joined(), in: blocks.map(\.id))
        readRunningLines()
    }

    /// 実行する行の文字を、そのとき四角に出ている文字にする
    private mutating func readRunningLines() {
        for step in steps.indices {
            let page = steps[...step].lastIndex(where: \.startsNewPage) ?? 0
            for (index, event) in steps[step].events.enumerated() {
                guard case .run(let id, _) = event, let block = blocks.first(where: { $0.id == id }) else { continue }
                let earlier = steps[page ..< step].flatMap(\.events) + steps[step].events[..<index]
                steps[step].events[index] = .run(id, text: text(of: block, after: earlier.flatMap(\.parts)).trimmingCharacters(in: .whitespaces))
            }
        }
    }

    func scene(id: String) -> KnowledgeScene { scene(id: id, frameTitles: { _ in [] }) }
}

extension BlockDiagram.Block: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(id: field("id"), text: field("text"), x: field("x"), width: field("width"), y: field("y"))
        try field.update(&style, "style")
        try field.update(&lines, "lines")
        try field.update(&alignment, "alignment", in: ["leading": .leading, "center": .center, "trailing": .trailing])
    }
}

extension BlockDiagram.Step: SettingValue {
    init(_ field: SettingFields) throws {
        try self.init(caption: field("caption"), events: field("events"))
        try field.update(&startsNewPage, "startsNewPage")
    }
}

extension BlockDiagram.Event: SettingValue {
    init(_ field: SettingFields) throws {
        var tone: DiagramTone?, label: String?, isBlocked = false
        switch try field.first(of: ["mark", "link", "point", "run", "set", "together"]) {
        case "mark":
            self = try .mark(field("mark"), field("tone"))
        case "link":
            let ends: (from: String, to: String) = try field.pair("link")
            try field.update(&label, "label")
            try field.update(&isBlocked, "isBlocked")
            self = try .link(from: ends.from, to: ends.to, field("tone"), label: label, isBlocked: isBlocked)
        case "point":
            let ends: (from: String, to: String) = try field.pair("point")
            try field.update(&tone, "tone")
            self = .point(from: ends.from, to: ends.to, tone)
        case "run":
            self = try .run(field("run"), text: "")
        case "set":
            var number: Int?
            try field.update(&number, "number")
            try field.update(&tone, "tone")
            self = try .text(field("set"), (number?.formatted() ?? "") + field("text"), tone)
        default:
            self = try .together(field.list("together"))
        }
    }
}
