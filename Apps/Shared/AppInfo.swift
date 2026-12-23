import Foundation
import UIKit

/// 公開前に Config/Local.xcconfig で設定する運営者情報・広告 ID と、アプリの名前・バージョン
enum AppInfo {
    static var name: String { infoValue("CFBundleDisplayName") ?? "" }
    static var operatorName: String? { infoValue("AKOperatorName") }
    static var contactEmail: String? { infoValue("AKContactEmail") }
    /// AdMob のアプリ ID と、バナー・全画面広告の広告ユニット ID。Debug ビルドでは常に Google のテスト用の ID になる
    static var adMobAppID: String? { infoValue("GADApplicationIdentifier") }
    static var adMobBannerUnitID: String? { infoValue("AKAdMobBannerUnitID") }
    static var adMobInterstitialUnitID: String? { infoValue("AKAdMobInterstitialUnitID") }

    static var version: String {
        "\(infoValue("CFBundleShortVersionString") ?? "-")（\(infoValue("CFBundleVersion") ?? "-")）"
    }

    /// 問い合わせメールを作る。`guide` は書いてほしい内容の案内で、本文の先頭に入れる
    @MainActor
    static func contactMailURL(subject: String, guide: String? = nil) -> URL? {
        guard let contactEmail else { return nil }
        let footer = """
        ----
        アプリ: \(name) \(version)
        iOS: \(UIDevice.current.systemVersion)
        """
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = contactEmail
        components.queryItems = [
            URLQueryItem(name: "subject", value: "\(name)：\(subject)"),
            URLQueryItem(name: "body", value: (guide.map { "\($0)\n" } ?? "") + "\n\n" + footer),
        ]
        return components.url
    }

    private static func infoValue(_ key: String) -> String? {
        guard let value = Bundle.main.object(forInfoDictionaryKey: key) as? String,
              !value.trimmingCharacters(in: .whitespaces).isEmpty
        else { return nil }
        return value
    }
}
