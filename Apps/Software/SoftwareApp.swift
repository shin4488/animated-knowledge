import KnowledgeUI
import SoftwareContent
import SwiftUI

@main
struct SoftwareApp: App {
    private let topics: [KnowledgeTopic]

    init() {
        do {
            topics = try SoftwareCatalog.topics()
        } catch {
            // 記事はアプリに同梱しているため、読めないのは記事の書き間違いのとき。SoftwareContent のテストで検出する
            fatalError("記事を読み込めませんでした: \(error)")
        }
        AppAnalytics.shared.start()
    }

    var body: some Scene {
        WindowGroup {
            KnowledgeRootView(title: AppInfo.name, topics: topics) { event in
                AppAnalytics.shared.log(event)
            } beforeOpeningTopic: {
                await InterstitialAds.shared.presentIfDue()
            } banner: {
                AdBannerView()
            } settings: {
                SettingsView()
            }
            // 同意の画面を出せるよう、画面ができてから広告の同意を確かめる
            .task { AppAds.shared.gatherConsent() }
        }
    }
}
