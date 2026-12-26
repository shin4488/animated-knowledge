import Foundation

/// アニメーションの1段階。`motion` の間に図が動き、その後は少しだけ止まって次の段階へ進む
public struct SceneStep: Sendable, Equatable {
    public let caption: String
    /// 図が動く時間
    public let motion: TimeInterval
    /// 説明文を読む時間（1秒に8.5文字）と、動き終わった図を見る時間を確保した長さ
    public let duration: TimeInterval

    /// `motion` には、図の動きを目で追うのに必要な、最も短い時間を渡す。
    /// 説明文を読む時間のほうが長いときは、図が途中で止まって見えないよう、3.5倍までの範囲で動きをゆっくりにする
    public init(_ caption: String, motion: TimeInterval = 1.2) {
        let pause = 1.2
        let readingTime = Double(caption.count) / 8.5
        self.caption = caption
        duration = max(motion + pause, readingTime)
        self.motion = min(max(motion, readingTime - pause), motion * 3.5)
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

public struct SceneTimeline: Sendable, Equatable {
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
            elapsed += step.duration
        }
        self.starts = starts
        duration = elapsed
    }

    public func start(of step: Int) -> TimeInterval { starts[step] }

    /// 段階の動きが終わる時刻
    public func settledTime(of step: Int) -> TimeInterval { starts[step] + steps[step].motion }

    public func moment(at time: TimeInterval) -> SceneMoment {
        let step = starts.lastIndex { $0 <= time } ?? 0
        let progress = (time - starts[step]) / steps[step].motion
        // 動きが終わる時刻でも、計算の誤差で 1 にわずかに届かないことがある
        return SceneMoment(step: step, progress: progress > 0.9999 ? 1 : max(progress, 0))
    }

    /// 段階ごとの位置 `positions` を、段階が変わった直後だけ、直前に表示していた段階の位置から滑らかに動かした値
    public func position(at time: TimeInterval, from previousStep: Int, in positions: [CGFloat]) -> CGFloat {
        let step = moment(at: time).step
        let travel = min((time - starts[step]) / 0.35, 1)
        let start = positions[previousStep], end = positions[step]
        let position = start + (end - start) * travel * travel * (3 - 2 * travel)
        // 計算の誤差で、わずかに行き過ぎることがある
        return min(max(position, min(start, end)), max(start, end))
    }
}
