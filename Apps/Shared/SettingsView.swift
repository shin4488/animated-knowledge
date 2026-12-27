import SwiftUI
import UIKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var showsMailUnavailable = false

    var body: some View {
        NavigationStack {
            List {
                Section("広告") {
                    // 同意が必要な地域で、UMP が設定変更の導線を求めているときだけ出す
                    if AppAds.shared.requiresPrivacyOptions {
                        Button(PolicyText.adConsentTitle) { AppAds.shared.presentPrivacyOptions() }
                    }
                    mailRow(
                        PolicyText.adReportTitle,
                        guide: "表示された広告の内容（広告主・商品など）と、表示された日時を書いてください。広告の画面のスクリーンショットがあれば添付してください。"
                    )
                }
                Section {
                    Toggle(PolicyText.analyticsTitle, isOn: Binding(
                        get: { AppAnalytics.shared.isEnabled },
                        set: { AppAnalytics.shared.setEnabled($0) }
                    ))
                } footer: {
                    Text("開いたテーマ、読んだ節、再生したアニメーションとその速さを、個人を特定しない形で Google Analytics に送り、解説の改善に使います。")
                }
                Section("このアプリについて") {
                    NavigationLink(PolicyText.privacyTitle) {
                        PolicyView(title: PolicyText.privacyTitle, sections: PolicyText.privacy)
                    }
                    NavigationLink(PolicyText.termsTitle) {
                        PolicyView(title: PolicyText.termsTitle, sections: PolicyText.terms)
                    }
                    mailRow("問い合わせ")
                    NavigationLink("ライセンス") { LicensesView() }
                    LabeledContent("バージョン", value: AppInfo.version)
                }
            }
            .navigationTitle(PolicyText.settingsTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
            .alert("メールを作成できませんでした", isPresented: $showsMailUnavailable) {
                if let email = AppInfo.contactEmail {
                    Button("アドレスをコピー") { UIPasteboard.general.string = email }
                }
                Button("閉じる", role: .cancel) {}
            } message: {
                Text("メールアプリを設定するか、次のアドレスへ送ってください。\n\(AppInfo.contactEmail ?? "")")
            }
        }
    }

    /// 問い合わせ先へのメールを作る行。問い合わせ先を入れていないビルドでは「未設定」と表示する
    @ViewBuilder
    private func mailRow(_ title: String, guide: String? = nil) -> some View {
        if let url = AppInfo.contactMailURL(subject: title, guide: guide) {
            Button("\(title)（メール）") {
                openURL(url) { accepted in
                    if !accepted { showsMailUnavailable = true }
                }
            }
        } else {
            LabeledContent(title, value: "未設定")
        }
    }
}

private struct PolicyView: View {
    let title: String
    let sections: [PolicyText.Section]

    var body: some View {
        List {
            ForEach(sections) { section in
                Section(section.title) {
                    ForEach(section.paragraphs, id: \.self) { Text($0) }
                    ForEach(section.links) { Link($0.title, destination: $0.url) }
                }
            }
            Section("運営者") {
                LabeledContent("運営者", value: AppInfo.operatorName ?? "未設定")
                LabeledContent("問い合わせ先", value: AppInfo.contactEmail ?? "未設定")
            }
        }
        .navigationTitle(title)
    }
}

/// 組み込んだソフトウェアのライセンス
private struct LicensesView: View {
    private let text: String = {
        guard let url = Bundle.main.url(forResource: "ThirdPartyLicenses", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8)
        else { return "" }
        return text
    }()

    var body: some View {
        ScrollView {
            Text(text)
                .font(.footnote.monospaced())
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
        }
        .navigationTitle("ライセンス")
    }
}
