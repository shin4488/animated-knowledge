import Foundation
import Observation

/// 利用者が並び替えた、一覧のテーマの順番。並び替えていないときは何も保存せず、アプリの標準の順番に従う
@MainActor
@Observable
public final class TopicOrderStore {
    private static let key = "topicOrder"
    @ObservationIgnored private let defaults: UserDefaults
    private var order: [String]

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        order = defaults.stringArray(forKey: Self.key) ?? []
    }

    public var isCustomized: Bool { !order.isEmpty }

    /// 標準の順番の ID を、保存した順番に並べる。並び替えた後のアプリの更新で増えたテーマは、最後に置く
    public func sorted(_ standardIDs: [String]) -> [String] {
        let known = order.filter(standardIDs.contains)
        return known + standardIDs.filter { !known.contains($0) }
    }

    /// 標準と同じ順番に戻ったときは、保存せずに標準に従う
    public func save(_ ids: [String], standardIDs: [String]) {
        set(ids == standardIDs ? [] : ids)
    }

    public func reset() { set([]) }

    private func set(_ ids: [String]) {
        order = ids
        if ids.isEmpty {
            defaults.removeObject(forKey: Self.key)
        } else {
            defaults.set(ids, forKey: Self.key)
        }
    }
}
