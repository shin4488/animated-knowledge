import Foundation

/// 一定の回数ごとに1回だけ行う処理の間隔を数える。アプリを終了しても続きから数える
@MainActor
public final class IntervalCounter {
    private let key: String
    private let interval: Int
    private let defaults: UserDefaults
    private var count: Int

    public init(key: String, interval: Int, defaults: UserDefaults = .standard) {
        self.key = key
        self.interval = interval
        self.defaults = defaults
        count = defaults.integer(forKey: key)
    }

    /// 決めた回数に達した。`reset` を呼ぶまで続くため、すぐに行えなければ次の機会に回せる
    public var isDue: Bool { count >= interval }

    /// 次に数えると、決めた回数に達する。準備を始める目安に使う
    public var isNextDue: Bool { count + 1 >= interval }

    public func increment() { set(count + 1) }

    public func reset() { set(0) }

    private func set(_ value: Int) {
        count = value
        defaults.set(value, forKey: key)
    }
}
