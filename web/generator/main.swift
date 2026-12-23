import Foundation

// アプリと同じ文面（PolicyText）から、公開する Web ページと app-ads.txt を作る。
// 運営者名・問い合わせ先・AdMob の ID は git で管理しない Config/Local.xcconfig から読み、出力先も git で管理しない

let siteName = "動くソフトウェア図解"
let summary = "ソフトウェアの仕組みを、短いアニメーションと文章で学べる iPhone アプリです。"

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("error: \(message)\n".utf8))
    exit(1)
}

let arguments = CommandLine.arguments
guard arguments.count == 3 else { fail("使い方: generate <Config/Local.xcconfig> <出力先>") }
let configPath = arguments[1]
let outputURL = URL(fileURLWithPath: arguments[2], isDirectory: true)

/// xcconfig の `KEY = value` を読む。`//` 以降はコメントとして扱う
func readConfig(_ path: String) -> [String: String] {
    guard let text = try? String(contentsOfFile: path, encoding: .utf8) else {
        fail("\(path) がありません。Config/Local.example.xcconfig をコピーして作ってください")
    }
    var values: [String: String] = [:]
    for line in text.split(whereSeparator: \.isNewline) {
        let pair = line.components(separatedBy: "//")[0].split(separator: "=", maxSplits: 1)
        guard pair.count == 2 else { continue }
        values[pair[0].trimmingCharacters(in: .whitespaces)] = pair[1].trimmingCharacters(in: .whitespaces)
    }
    return values
}

let config = readConfig(configPath)
func required(_ key: String) -> String {
    guard let value = config[key], !value.isEmpty else { fail("\(configPath) に \(key) がありません") }
    return value
}

let operatorName = required("OPERATOR_NAME")
let contactEmail = required("CONTACT_EMAIL")
// アプリ ID は ca-app-pub-<発行者の番号>~<アプリの番号> の形。app-ads.txt には pub-<発行者の番号> を書く
let adMobAppID = required("SOFTWARE_ADMOB_APP_ID")
guard let match = adMobAppID.wholeMatch(of: #/ca-app-(pub-[0-9]+)~[0-9]+/#) else {
    fail("SOFTWARE_ADMOB_APP_ID は ca-app-pub-…~… の形で入れてください")
}
/// AdMob がアプリの販売者を確かめる1行。形式は https://developers.google.com/admob/ios/app-ads に合わせる
let appAds = "google.com, \(match.output.1), DIRECT, f08c47fec0942fa0\n"

func escape(_ text: String) -> String {
    text.replacingOccurrences(of: "&", with: "&amp;")
        .replacingOccurrences(of: "<", with: "&lt;")
        .replacingOccurrences(of: ">", with: "&gt;")
        .replacingOccurrences(of: "\"", with: "&quot;")
}

func render(_ section: PolicyText.Section) -> String {
    var html = "<section>\n<h2>\(escape(section.title))</h2>\n"
    html += section.paragraphs.map { "<p>\(escape($0))</p>\n" }.joined()
    if !section.links.isEmpty {
        let items = section.links.map { "<li><a href=\"\(escape($0.url.absoluteString))\">\(escape($0.title))</a></li>\n" }
        html += "<ul>\n\(items.joined())</ul>\n"
    }
    return html + "</section>\n"
}

/// 公開するページ。`name` に .html を付けたファイルに書き出し、Firebase Hosting は拡張子なしの /name で公開する
struct Page {
    let name: String
    let title: String
    let body: String
}

let mailLink = "<a href=\"mailto:\(escape(contactEmail))\">\(escape(contactEmail))</a>"
let operatorSection = """
<section>
<h2>運営者</h2>
<p>運営者：\(escape(operatorName))</p>
<p>問い合わせ先：\(mailLink)</p>
</section>

"""
let pages = [
    Page(name: "index", title: siteName, body: "<p>\(escape(summary))</p>\n"),
    Page(name: "terms", title: PolicyText.termsTitle, body: PolicyText.terms.map(render).joined() + operatorSection),
    Page(name: "privacy", title: PolicyText.privacyTitle, body: PolicyText.privacy.map(render).joined() + operatorSection),
    Page(name: "support", title: "問い合わせ", body: """
    <p>\(escape(siteName))についての質問や不具合の連絡、解説の誤りの指摘、不適切な広告の報告は、次のアドレスへメールでお送りください。アプリの「\(escape(PolicyText.settingsTitle))」からも送れます。</p>
    <p>\(mailLink)</p>
    <p>問い合わせで受け取った情報の扱いは、<a href="/privacy">\(escape(PolicyText.privacyTitle))</a>に記載しています。</p>

    """),
]
/// トップ以外のページをこの順に並べる
let navigation = pages.dropFirst().map { "<a href=\"/\($0.name)\">\(escape($0.title))</a>" }.joined()

func html(for page: Page) -> String {
    """
    <!doctype html>
    <html lang="ja">
    <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>\(escape(page.title == siteName ? siteName : "\(page.title)｜\(siteName)"))</title>
    <style>
    :root { color-scheme: light dark; --accent: #1f5fbf; --text: #1d1d1f; --sub: #6e6e73; --bg: #ffffff; }
    @media (prefers-color-scheme: dark) { :root { --accent: #7fb0ff; --text: #f5f5f7; --sub: #a1a1a6; --bg: #000000; } }
    body { margin: 0; background: var(--bg); color: var(--text); font-family: -apple-system, "Hiragino Sans", sans-serif; line-height: 1.7; overflow-wrap: anywhere; }
    header, main { max-width: 720px; margin: 0 auto; padding: 24px 16px 0; }
    main { padding-bottom: 40px; }
    header a.home { color: var(--text); font-weight: bold; text-decoration: none; }
    nav { display: flex; flex-wrap: wrap; gap: 4px 16px; margin-top: 8px; font-size: 0.9em; }
    a { color: var(--accent); }
    h1 { font-size: 1.5em; margin: 0 0 8px; }
    h2 { font-size: 1.15em; margin: 28px 0 4px; }
    p { margin: 6px 0; }
    </style>
    </head>
    <body>
    <header>
    <a class="home" href="/">\(escape(siteName))</a>
    <nav>\(navigation)</nav>
    </header>
    <main>
    <h1>\(escape(page.title))</h1>
    \(page.body)</main>
    </body>
    </html>

    """
}

do {
    try FileManager.default.createDirectory(at: outputURL, withIntermediateDirectories: true)
    for page in pages {
        try Data(html(for: page).utf8).write(to: outputURL.appending(path: "\(page.name).html"))
    }
    try Data(appAds.utf8).write(to: outputURL.appending(path: "app-ads.txt"))
} catch {
    fail("Web ページを書き出せませんでした: \(error.localizedDescription)")
}
print("\(outputURL.path(percentEncoded: false)) に \(pages.count) ページと app-ads.txt を作りました")
