import XCTest

class Base: XCTestCase {
    static let bundle = "com.shin4488.animatedknowledge.software"
    let app = XCUIApplication(bundleIdentifier: Base.bundle)
    var env: [String: String] { ProcessInfo.processInfo.environment }

    override func setUp() { continueAfterFailure = true; XCUIDevice.shared.orientation = .portrait }

    func launch(_ topic: String? = nil, section: String? = nil, ads: Bool = false, extra: [String] = []) {
        var a: [String] = ads ? [] : ["-HideAds"]
        a += ["-topicOpenCount", "0"]
        if let topic { a += ["-topicOrder", "(\"\(topic)\")"] }
        if let topic, let section { a += ["-readingPositions", "{\"\(topic)\"=\"\(section)\";}"] }
        app.launchArguments = a + extra
        app.launch()
    }
    func openFirst() { app.scrollViews.firstMatch.buttons.firstMatch.tap(); _ = app.buttons["目次"].waitForExistence(timeout: 5) }
    func shot(_ name: String) {
        let dir = env["OUT"] ?? "/tmp"
        try? XCUIScreen.main.screenshot().pngRepresentation.write(to: URL(fileURLWithPath: "\(dir)/\(name).png"))
    }
    func say(_ s: String) { print("QA| \(s)") }
    /// 見出し（節の名前）の画面上の位置
    func y(_ title: String) -> Int {
        let e = app.staticTexts.matching(NSPredicate(format: "label == %@", title)).firstMatch
        return e.exists ? Int(e.frame.minY) : -99999
    }
    func toc(_ title: String) {
        app.buttons["目次"].tap()
        let b = app.buttons[title].firstMatch
        _ = b.waitForExistence(timeout: 3)
        b.tap(); sleep(2)
    }
    var isPlaying: Bool { app.buttons.matching(identifier: "一時停止").count > 0 }
}
