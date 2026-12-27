import FirebaseAnalytics
import FirebaseCore
import FirebaseInstallations
import Foundation
import KnowledgeUI
import os
import UserMessagingPlatform

/// 利用状況の計測（Google Analytics for Firebase）。何を送るかは docs/analytics.md にまとめる
@MainActor
@Observable
final class AppAnalytics {
    static let shared = AppAnalytics()

    private static let choiceKey = "sendsAnalytics"

    /// 利用者が設定で選んだ値。選んでいないときは nil で、地域の決まりに従う
    private var choice = UserDefaults.standard.object(forKey: choiceKey) as? Bool
    /// 同意なしでも計測してよい地域だと UMP で確認できたか
    private var isConsentNotRequired = false
    @ObservationIgnored private var isConfigured = false

    var isEnabled: Bool { choice ?? isConsentNotRequired }

    /// 起動時に呼ぶ
    func start() {
        apply()
    }

    /// 同意の状態が変わったときに呼ぶ。確かめられないうちは送らない
    func consentUpdated() {
        isConsentNotRequired = ConsentInformation.shared.consentStatus == .notRequired
        apply()
    }

    func setEnabled(_ isEnabled: Bool) {
        choice = isEnabled
        UserDefaults.standard.set(isEnabled, forKey: Self.choiceKey)
        apply()
        // オフにしたときは、それまでの利用と結び付く端末ごとの番号（アプリインスタンス ID とインストール ID）も消す
        if !isEnabled, isConfigured {
            Analytics.resetAnalyticsData()
            Installations.installations().delete { _ in }
        }
    }

    func log(_ event: KnowledgeEvent) {
        for (name, parameters) in Self.messages(for: event) {
            #if DEBUG
            Logger(subsystem: "analytics", category: "event")
                .debug("\(self.isEnabled ? "送信対象" : "送らない", privacy: .public) \(name, privacy: .public) \(parameters.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " "), privacy: .public)")
            #endif
            if isConfigured, isEnabled { Analytics.logEvent(name, parameters: parameters) }
        }
    }

    private func apply() {
        // Firebase は、計測を止めていても、開始するとインストール ID を Google に送る。送ってよいと決まるまで開始しない
        if isEnabled, !isConfigured, Self.canSend, Self.hasConfiguration {
            FirebaseApp.configure()
            isConfigured = true
        }
        guard isConfigured else { return }
        Analytics.setAnalyticsCollectionEnabled(isEnabled)
    }

    /// GoogleService-Info.plist がないビルドでは、何も送らない
    private static var hasConfiguration: Bool {
        Bundle.main.url(forResource: "GoogleService-Info", withExtension: "plist") != nil
    }

    /// 開発中の操作を利用者の数字に混ぜないよう、Debug ビルドは Firebase のデバッグモードのときだけ送る
    private static var canSend: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-FIRDebugEnabled")
        #else
        true
        #endif
    }

    private static func messages(for event: KnowledgeEvent) -> [(String, [String: String])] {
        switch event {
        case .listShown:
            [(AnalyticsEventScreenView, [AnalyticsParameterScreenName: "list", AnalyticsParameterScreenClass: "list"])]
        case .topicShown(let topicID):
            [(AnalyticsEventScreenView, [
                AnalyticsParameterScreenName: "topic/\(topicID)", AnalyticsParameterScreenClass: "topic", "topic_id": topicID,
            ])]
        case .topicOpened(let topicID, let source):
            [("topic_open", ["topic_id": topicID, "open_source": source.rawValue])]
        case .sectionRead(let topicID, let number, let title):
            // 節の順に並ぶよう、番号を2桁で付ける
            [("section_read", ["topic_id": topicID, "section": String(format: "%02d %@", number, title)])]
        case .topicFinished(let topicID):
            [("topic_finish", ["topic_id": topicID])]
        case .sceneStarted(let topicID, let sceneID, let speed):
            [("scene_start", scene(sceneID, in: topicID, speed: speed))]
        case .sceneFinished(let topicID, let sceneID, let speed):
            [("scene_finish", scene(sceneID, in: topicID, speed: speed))]
        case .playbackSpeedChanged(let topicID, let sceneID, let speed):
            [("speed_change", scene(sceneID, in: topicID, speed: speed))]
        case .codeCopied(let topicID):
            [("code_copy", ["topic_id": topicID])]
        case .topicsReordered:
            [("topics_reorder", [:])]
        case .topicOrderReset:
            [("topics_order_reset", [:])]
        }
    }

    private static func scene(_ sceneID: String, in topicID: String, speed: Double) -> [String: String] {
        // 端末の言語によらず、0.75・1・1.25 の形にする
        ["topic_id": topicID, "scene_id": sceneID, "playback_speed": String(format: "%g", speed)]
    }
}
