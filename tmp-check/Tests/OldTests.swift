import XCTest

final class OldTests: Base {
    static let topics = "ai-agent async-js auth cache cdn cookie cors csrf database-index dns-poisoning dns docker formal-methods git http jwt message-queue oauth passkey proxy public-key rag react-rendering sql-injection ssrf symmetric-encryption tcp tls transaction vpc xss".split(separator: " ").map(String.init)

    func open(_ part: Int) {
        for (index, topic) in Self.topics.enumerated() where index % 2 == part {
            launch(topic, extra: ["-playbackSpeed", "1"])
            let card = app.scrollViews.firstMatch.buttons.firstMatch
            XCTAssertTrue(card.waitForExistence(timeout: 30), "\(topic)の一覧が出ない")
            card.tap()
            XCTAssertTrue(app.buttons["目次"].waitForExistence(timeout: 15), "\(topic)が開かない")
            usleep(1_500_000); shot("topic-\(topic)")
            XCTAssertEqual(app.state, .runningForeground, topic)
        }
    }
    func testTopicsA() { open(0) }
    func testTopicsB() { open(1) }

    /// 一覧、並び替え、設定、プライバシーの画面
    func testScreens() {
        launch(); sleep(3); shot("list")
        app.buttons["並び替え"].tap(); sleep(2); shot("order"); app.swipeDown(velocity: .fast); sleep(2)
        if !app.buttons["設定"].isHittable { launch(); sleep(2) }
        app.buttons["設定"].tap(); sleep(2); shot("settings")
        let privacy = app.descendants(matching: .any).matching(NSPredicate(format: "label == 'プライバシーと外部送信'")).firstMatch
        if privacy.exists { privacy.tap(); sleep(2); shot("privacy") } else { say("プライバシーの項目がない") }
    }

    /// 最後まで再生した後に速さを変え、文字の大きさとダーク表示も確かめる
    func testPlayback() {
        launch("docker", section: "急に落ちる原因", extra: ["-playbackSpeed", "2"]); app.scrollViews.firstMatch.buttons.firstMatch.tap()
        let begin = Date()
        for i in 0..<8 { sleep(2); shot("play-\(i)") }
        let speed = app.buttons.matching(NSPredicate(format: "label == '再生速度'")).firstMatch
        say("速さのメニュー exists=\(speed.exists) \(Int(Date().timeIntervalSince(begin)))秒")
        if speed.exists { speed.tap(); sleep(1); shot("speed-menu"); let b = app.buttons["1.5倍"].firstMatch; if b.waitForExistence(timeout: 5) { b.tap(); sleep(1); shot("speed-after"); say("値 \(speed.value ?? "なし")") } }
        launch("tcp", section: "届いた順に並べ直す", extra: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL", "-AppleInterfaceStyle", "Dark"])
        app.scrollViews.firstMatch.buttons.firstMatch.tap(); sleep(3); shot("large")
    }
}
