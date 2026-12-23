import Foundation
import GoogleMobileAds
import KnowledgeCore

/// 一覧からテーマを開く10回に1回、ページを開く前に出す全画面広告。
/// 読み込みが間に合わないときは待たせず、次にテーマを開くときに回す
@MainActor
final class InterstitialAds: NSObject, FullScreenContentDelegate {
    static let shared = InterstitialAds()

    private struct LoadedAd {
        var ad: InterstitialAd
        var loadedAt: Date
        /// 読み込んでから1時間たった広告は、表示しても無効になる
        var isExpired: Bool { Date.now.timeIntervalSince(loadedAt) > 55 * 60 }
    }

    private let counter = IntervalCounter(key: "topicOpenCount", interval: 10)
    private var loadedAd: LoadedAd?
    private var isLoading = false
    private var dismissal: CheckedContinuation<Void, Never>?

    /// 次にテーマを開くときが10回目なら、先に読み込む
    func prepareIfNeeded() {
        guard AppAds.shared.canLoadAds, let unitID = AppInfo.adMobInterstitialUnitID else {
            // 同意の設定変更で広告をリクエストできなくなったときは、読み込んだ広告も破棄する
            loadedAd = nil
            return
        }
        guard counter.isNextDue, !isLoading, loadedAd?.isExpired ?? true else { return }
        loadedAd = nil
        isLoading = true
        Task {
            // 開くテーマは、keywords・contentURL などとして渡さない
            if let ad = try? await InterstitialAd.load(with: unitID, request: Request()) {
                loadedAd = LoadedAd(ad: ad, loadedAt: .now)
            }
            isLoading = false
        }
    }

    /// テーマを開いた回数を数え、10回目なら広告を出して閉じるまで待つ
    func presentIfDue() async {
        counter.increment()
        if counter.isDue, AppAds.shared.canLoadAds, let loadedAd, !loadedAd.isExpired, dismissal == nil,
           (try? loadedAd.ad.canPresent(from: nil)) != nil {
            self.loadedAd = nil
            loadedAd.ad.fullScreenContentDelegate = self
            await withCheckedContinuation { continuation in
                dismissal = continuation
                loadedAd.ad.present(from: nil)
            }
        }
        prepareIfNeeded()
    }

    func adWillPresentFullScreenContent(_ ad: FullScreenPresentingAd) {
        counter.reset()
    }

    func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        finish()
    }

    func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: any Error) {
        finish()
    }

    private func finish() {
        dismissal?.resume()
        dismissal = nil
    }
}
