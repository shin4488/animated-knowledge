import Foundation

/// 段階の中で順に起きる動き。1つずつ動かし、現れた文字を読む時間を取ってから次へ進む
public struct SceneBeat: Sendable, Equatable {
    /// 図が動く時間
    let motion: TimeInterval
    /// 動きと一緒に現れる文字
    let text: String
    /// VoiceOver での読み上げと、文字を大きくしている利用者への表示に使う内容
    let spokenText: String

    public init(motion: TimeInterval, text: String, spokenText: String? = nil) {
        self.motion = motion
        self.text = text
        self.spokenText = spokenText ?? text
    }

    /// 図の中の文字は、動きと見比べながら読むため、1秒に4文字とする
    var readingTime: TimeInterval { text.isEmpty ? 0.6 : max(Double(text.count) / 4, 1.2) }
}

/// アニメーションの1段階。始まるとすぐに図が動き、最後に現れた文字を読む時間を取ってから次の段階へ進む
public struct SceneStep: Sendable, Equatable {
    public let caption: String
    /// 図が動き始めてから、最後の動きが終わるまでの時間。途中で文字を読む時間を含む
    public let motion: TimeInterval
    /// 動き終わった図を見せておく時間。最後に現れた文字を読む時間とし、説明文が動きの間に読み終わらない長さなら、残りを読む時間まで延ばす
    let rest: TimeInterval
    /// `motion` を 1 としたとき、それぞれの動きが始まる位置と終わる位置
    public let beatRanges: [ClosedRange<Double>]
    /// 説明文と、段階の中で現れる文字。1つの動きを1行にする
    public let narration: String

    /// `opening` は、段階の始めにまとめて現れる文字
    public init(_ caption: String, opening: [String] = [], beats: [SceneBeat]) {
        self.init(caption, opening: opening, beats: beats, lastReadingTime: beats.last?.readingTime ?? 0)
    }

    private init(_ caption: String, opening: [String], beats: [SceneBeat], lastReadingTime: TimeInterval) {
        precondition(!beats.isEmpty, "段階には1つ以上の動きが必要")
        var start: TimeInterval = 0
        let spans = beats.map { beat in
            defer { start += beat.motion + beat.readingTime }
            return start ... start + beat.motion
        }
        // 別に足し合わせると、計算の誤差で最後の動きが終わりきらないことがある
        let motion = spans.last!.upperBound
        beatRanges = spans.map { $0.lowerBound / motion ... $0.upperBound / motion }
        self.caption = caption
        self.motion = motion
        rest = max(lastReadingTime, Double(caption.count) / 5 - motion)
        narration = ([caption, opening.filter { !$0.isEmpty }.joined(separator: "、")] + beats.map(\.spokenText)).filter { !$0.isEmpty }
            .map { $0.replacing("\n", with: " ") }.joined(separator: "\n")
    }

    /// 図の全体が、続けて動く段階。`text` は動きの途中で現れる文字で、読む時間が `motion` より長いときは、その分ゆっくり動かす。`lastText` は、動きの終わりに現れる文字
    public init(
        _ caption: String, opening: [String] = [], motion: TimeInterval, text: String = "", lastText: String = "", spokenText: String? = nil
    ) {
        let spokenText = spokenText ?? [text, lastText].filter { !$0.isEmpty }.joined(separator: "、")
        self.init(
            caption, opening: opening, beats: [SceneBeat(motion: max(motion, Double(text.count) / 4), text: "", spokenText: spokenText)],
            // 途中で現れる文字にも、終わり際に現れるものがある
            lastReadingTime: max(Double(lastText.count) / 4, 2)
        )
    }
}

/// ある時点での進み具合
public struct SceneMoment: Sendable, Equatable {
    public let step: Int
    /// 表示中の段階における動きの進み具合。0 で動き始め、1 で動き終わり
    public let progress: Double

    public init(step: Int, progress: Double) {
        self.step = step
        self.progress = progress
    }

    /// 指定した段階の進み具合。過ぎた段階は 1、まだ始まっていない段階は 0
    public func progress(of step: Int) -> Double {
        if step < self.step { 1 } else if step > self.step { 0 } else { progress }
    }
}

/// 図の時間の割り振り。秒で表し、実際に進む速さは再生するときに決める
public struct SceneTimeline: Sendable, Equatable {
    /// 段階が変わってから図が動き始めるまでの時間。この間に、説明文が次の位置へ移る
    private static let lead: TimeInterval = 0.35
    public let steps: [SceneStep]
    public let duration: TimeInterval
    private let starts: [TimeInterval]

    public init(steps: [SceneStep]) {
        precondition(!steps.isEmpty, "アニメーションには1つ以上の段階が必要")
        self.steps = steps
        var starts: [TimeInterval] = []
        var elapsed: TimeInterval = 0
        for step in steps {
            starts.append(elapsed)
            elapsed += Self.lead + step.motion + step.rest
        }
        self.starts = starts
        // 終わった後も図は表示し続けるため、最後の動きが終わったら待たずに終える
        duration = starts.last! + Self.lead + steps.last!.motion
    }

    public func start(of step: Int) -> TimeInterval { starts[step] }

    public func duration(of step: Int) -> TimeInterval { (step + 1 < starts.count ? starts[step + 1] : duration) - starts[step] }

    /// 段階の動きが終わる時刻
    public func settledTime(of step: Int) -> TimeInterval { starts[step] + Self.lead + steps[step].motion }

    public func moment(at time: TimeInterval) -> SceneMoment {
        let step = starts.lastIndex { $0 <= time } ?? 0
        let progress = (time - starts[step] - Self.lead) / steps[step].motion
        // 動きが終わる時刻でも、計算の誤差で 1 にわずかに届かないことがある
        return SceneMoment(step: step, progress: progress > 0.9999 ? 1 : max(progress, 0))
    }

    /// 段階ごとの位置 `positions` を、段階が変わった直後だけ、直前に表示していた段階の位置から滑らかに動かした値
    public func position(at time: TimeInterval, from previousStep: Int, in positions: [CGFloat]) -> CGFloat {
        let step = moment(at: time).step
        let travel = min((time - starts[step]) / Self.lead, 1)
        let start = positions[previousStep], end = positions[step]
        let position = start + (end - start) * travel * travel * (3 - 2 * travel)
        // 計算の誤差で、わずかに行き過ぎることがある
        return min(max(position, min(start, end)), max(start, end))
    }
}
