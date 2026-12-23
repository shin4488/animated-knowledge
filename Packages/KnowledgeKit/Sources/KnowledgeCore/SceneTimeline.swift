import Foundation

/// アニメーションの1段階。`motion` の間に図が動き、その後は説明文を読み終えるまで止まる
public struct SceneStep: Sendable, Equatable {
    public let caption: String
    public let motion: TimeInterval

    public init(_ caption: String, motion: TimeInterval = 1.2) {
        self.caption = caption
        self.motion = motion
    }

    /// 説明文を読む時間（1秒に9文字）と、動き終わった図を見る時間を確保した長さ
    public var duration: TimeInterval {
        max(motion + 0.8, Double(caption.count) / 9)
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

    /// 表示中の段階の動きが終わった状態
    public var settled: SceneMoment { SceneMoment(step: step, progress: 1) }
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
}
