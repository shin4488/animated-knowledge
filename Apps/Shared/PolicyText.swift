import Foundation

/// 利用条件とプライバシー説明の文面。どの分野のアプリでも同じ文面を使う
enum PolicyText {
    struct Section: Identifiable {
        var title: String
        var paragraphs: [String]
        var links: [Link] = []
        var id: String { title }
    }

    struct Link: Identifiable {
        var title: String
        var url: URL
        var id: URL { url }
    }

    static let termsTitle = "利用条件"
    static let privacyTitle = "プライバシーと外部送信"

    // 文面で案内する設定画面の項目名。画面の表示にも使い、文面と同じ表記にする
    static let settingsTitle = "設定"
    static let adConsentTitle = "広告の同意の設定"
    static let analyticsTitle = "利用状況を送る"
    private static let analyticsSectionTitle = "Google LLC（Google Analytics・Firebase）に送る情報"
    static let adReportTitle = "不適切な広告を報告"

    static let terms: [Section] = [
        Section(title: "このアプリについて", paragraphs: [
            "技術や学術の内容を、アニメーションと文章で解説するアプリです。会員登録は不要で、無料で利用できます。",
        ]),
        Section(title: "解説の内容", paragraphs: [
            "内容は公式の仕様や文書で確認していますが、正確さや最新であることを保証するものではありません。本番環境の設定や操作の前に、公式の文書で確認してください。",
            "図の所要時間などの数値は、説明のための例です。",
        ]),
        Section(title: "広告", paragraphs: [
            "Google の AdMob による広告を表示します。広告の内容と、広告から開いたサイトでの取引は、各広告主の条件に従ってください。不適切な広告は、「\(settingsTitle)」の「\(adReportTitle)」から運営者に知らせてください。",
        ]),
        Section(title: "禁止事項", paragraphs: [
            "法令や公序良俗に反する利用、他者の権利を侵害する利用、本アプリの運営を妨げる行為を禁止します。",
        ]),
        Section(title: "免責", paragraphs: [
            "本アプリは現状のまま提供します。本アプリの利用により生じた損害について、運営者に故意または重大な過失がある場合を除き、責任を負いません。",
        ]),
        Section(title: "利用条件の変更", paragraphs: [
            "運営者は、必要に応じてこの利用条件を変更することがあります。重要な変更は、アプリの更新時にお知らせします。",
        ]),
    ]

    static let privacy: [Section] = [
        Section(title: "端末に保存する情報", paragraphs: [
            "テーマごとに前回読んだ節、並び替えたテーマの順番、アニメーションの再生の速さ、テーマを開いた回数（全画面広告を出す間隔を数えるため）、利用状況を送るかどうかの選択を、端末の中に保存します。アプリを削除すると消えます。運営者のサーバーには送りません。読んだ節や再生の速さなど、「\(analyticsTitle)」がオンのときに送る情報は、下の「\(analyticsSectionTitle)」に書いています。",
        ]),
        Section(title: "Google LLC（AdMob・User Messaging Platform）に送る情報", paragraphs: [
            "送る情報：IPアドレスなどの通信に必要な情報、端末・OS・このアプリの情報、端末の識別子（アプリや開発者ごとの識別子）、表示・タップした広告、アプリの起動時間など性能や不具合に関する診断情報、広告に関する同意の状況など。IPアドレスからおおよその地域を推定します。",
            "目的：広告の配信と効果の測定、不正の防止、同意の管理のため。他社のアプリやサイトでの行動に基づく広告（パーソナライズ広告）はリクエストしません。同意が必要な地域では、同意の確認が済むまで広告をリクエストしません。",
        ], links: [
            Link(title: "Google によるデータの使用について", url: URL(string: "https://policies.google.com/technologies/partner-sites?hl=ja")!),
            Link(title: "AdMob の SDK が集める情報", url: URL(string: "https://developers.google.com/admob/ios/privacy/data-disclosure?hl=ja")!),
            Link(title: "Google によるデータの保持", url: URL(string: "https://policies.google.com/technologies/retention?hl=ja")!),
        ]),
        Section(title: analyticsSectionTitle, paragraphs: [
            "送る情報：開いたテーマ、読んだ節、再生したアニメーションとその速さ、コードのコピー、再生の速さの変更、並び替えの操作とその日時、アプリを使った時間、端末・OS・このアプリの情報、言語、アプリごとに作られる端末の番号、IPアドレスから推定するおおよその地域など。氏名やメールアドレスなど、個人を直接特定する情報は送りません。",
            "目的：どのテーマが読まれ、どこで読むのをやめるかを調べ、解説を改善するため。広告の配信には使いません。",
            "「\(settingsTitle)」の「\(analyticsTitle)」で、いつでも送るのをやめられます。やめると、端末の番号も消します。同意が必要な地域では、この設定を利用者がオンにするまで送りません。",
            "保存期間：操作の記録は2か月、端末の番号にひも付く情報は最後の利用から14か月で、Google Analytics から自動で消えます。個人や端末を区別しない集計の結果は残ります。送るのをやめると、送信済みの情報とこの端末を結び付ける番号がなくなります。",
        ], links: [
            Link(title: "Google Analytics によるデータの保護", url: URL(string: "https://support.google.com/analytics/answer/6004245?hl=ja")!),
            Link(title: "Firebase のプライバシーとセキュリティ", url: URL(string: "https://firebase.google.com/support/privacy?hl=ja")!),
        ]),
        Section(title: "送った情報の保護と削除", paragraphs: [
            "アプリが情報を送る相手は Google LLC だけです。Google は、受け取った情報を、Google のプライバシーポリシーとデータ保護の条件に従い、この説明と同じ水準で保護します。広告の表示に使う情報は、Google が、広告を表示するほかの事業者と共有することがあります。",
            "送信済みの情報の削除を求める場合や、扱いについて相談する場合は、問い合わせ先へ連絡してください。",
        ], links: [
            Link(title: "Google のプライバシーポリシー", url: URL(string: "https://policies.google.com/privacy?hl=ja")!),
        ]),
        Section(title: "問い合わせで受け取る情報", paragraphs: [
            "メールで送られた内容と、返信先のメールアドレスを、対応に必要な間だけ保管します。削除を求める場合は、問い合わせ先へ連絡してください。",
        ]),
        Section(title: "送らない情報", paragraphs: [
            "読んだテーマや節の情報は、広告のリクエストに含めません。広告識別子（IDFA）は使わず、他社のアプリやサイトをまたいだ追跡もしません。",
        ]),
        Section(title: "同意の変更", paragraphs: [
            "広告に関する同意が必要な地域では、「\(settingsTitle)」の「\(adConsentTitle)」から、同意をいつでも変更できます。",
        ]),
    ]
}
