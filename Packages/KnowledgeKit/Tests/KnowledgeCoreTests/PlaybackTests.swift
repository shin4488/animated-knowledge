import Foundation
import Testing
@testable import KnowledgeCore

struct SceneTimelineTests {
    // 図が動き始めるまで0.35秒、動き終わった後は0.6秒
    private let timeline = SceneTimeline(steps: [
        SceneStep("一", beats: [SceneBeat(motion: 1, text: "")]), SceneStep("二", beats: [SceneBeat(motion: 1.4, text: "")]),
    ])

    @Test func 段階が変わるとすぐに図を動かし動き終わった図を見せてから次の段階へ進む() {
        #expect(timeline.moment(at: 0) == SceneMoment(step: 0, progress: 0))
        #expect(timeline.moment(at: 0.35) == SceneMoment(step: 0, progress: 0))
        #expect(timeline.moment(at: 0.85) == SceneMoment(step: 0, progress: 0.5))
        #expect(timeline.moment(at: 1.35) == SceneMoment(step: 0, progress: 1))
        #expect(timeline.moment(at: 1.94) == SceneMoment(step: 0, progress: 1))
        #expect(timeline.moment(at: 1.96) == SceneMoment(step: 1, progress: 0))
    }

    @Test func 最後の段階の動きが終わったら待たずに終わる() {
        #expect(timeline.duration == timeline.settledTime(of: 1))
        #expect(timeline.moment(at: timeline.duration) == SceneMoment(step: 1, progress: 1))
        #expect(abs(timeline.duration(of: 0) + timeline.duration(of: 1) - timeline.duration) < 1e-9)
    }

    @Test func 動きは1つずつ起こり現れた文字を読む時間を取ってから次へ進む() {
        let step = SceneStep("", beats: [SceneBeat(motion: 1, text: "12345678"), SceneBeat(motion: 1, text: "")])
        // 1つ目は動きに1秒、読む時間に2秒。2つ目は動きに1秒
        #expect(abs(step.motion - 4) < 1e-9)
        #expect(step.beatRanges[0].lowerBound == 0)
        #expect(abs(step.beatRanges[0].upperBound - 1 / 4.0) < 1e-9)
        #expect(abs(step.beatRanges[1].lowerBound - 3 / 4.0) < 1e-9)
        #expect(step.beatRanges[1].upperBound == 1)
    }

    @Test func 説明文や始めに現れる文字が長くても待たずに図を動かし始める() {
        let long = String(repeating: "あ", count: 60)
        let timeline = SceneTimeline(steps: [SceneStep(long, opening: [long, long], beats: [SceneBeat(motion: 1, text: "")])])
        #expect(abs(timeline.moment(at: 0.85).progress - 0.5) < 1e-9)
    }

    @Test func 次の段階へ進むのは最後に現れた文字と説明文を読み終えてからにする() {
        func pause(_ caption: String, _ text: String) -> TimeInterval {
            let timeline = SceneTimeline(steps: Array(repeating: SceneStep(caption, beats: [SceneBeat(motion: 1, text: text)]), count: 2))
            return timeline.start(of: 1) - timeline.settledTime(of: 0)
        }
        #expect(abs(pause("一", "12345678") - 2) < 1e-9)
        // 60文字の説明文を読むのに12秒。図が動いている1秒の間も読める
        #expect(abs(pause(String(repeating: "あ", count: 60), "12345678") - 11) < 1e-9)
    }

    @Test func 続けて動く段階は現れる文字を読める速さまでゆっくりにし終わりに現れる文字を読む時間を取る() {
        let long = String(repeating: "あ", count: 40)
        #expect(SceneStep("", motion: 2, text: long).motion == 10)
        #expect(SceneStep("", motion: 2, text: "あ", lastText: long).motion == 2)
        #expect(SceneStep("", motion: 2, text: long).rest == 2)
        #expect(SceneStep("", motion: 2, lastText: long).rest == 10)
        #expect(SceneStep("一", motion: 2, text: "途中", lastText: "終わり").narration == "一\n途中、終わり")
    }

    @Test func 動きの長さによらず最後の動きは段階の終わりにちょうど終わる() {
        for count in 0 ..< 1000 {
            let beats = (0 ... count % 7).map { SceneBeat(motion: 0.3 + Double($0 * count) * 0.1, text: String(repeating: "あ", count: count % 23)) }
            #expect(SceneStep("", beats: beats).beatRanges.last!.upperBound == 1)
        }
    }

    @Test func 読み上げる文は説明文の後に図の中で現れる文字を続け1つの動きを1行にする() {
        let beats = [SceneBeat(motion: 1, text: "はい", spokenText: "右から左へ、はい"), SceneBeat(motion: 1, text: ""), SceneBeat(motion: 1, text: "上\n下")]
        #expect(SceneStep("始めます。", opening: ["左", "", "右"], beats: beats).narration == "始めます。\n左、右\n右から左へ、はい\n上 下")
    }

    @Test func 過ぎた段階は終わった状態になる() {
        let moment = SceneMoment(step: 1, progress: 0.3)
        #expect(moment.progress(of: 0) == 1)
        #expect(moment.progress(of: 1) == 0.3)
        #expect(moment.progress(of: 2) == 0)
    }

    @Test func 段階が変わると直前に表示していた段階の位置から滑らかに移って止まる() {
        let positions: [CGFloat] = [40, 100]
        let start = timeline.start(of: 1)
        #expect(timeline.position(at: start, from: 0, in: positions) == 40)
        #expect((60 ... 80).contains(timeline.position(at: start + 0.175, from: 0, in: positions)))
        #expect(timeline.position(at: start + 0.4, from: 0, in: positions) == 100)
        #expect(timeline.position(at: 100, from: 0, in: positions) == 100)
        // 段階を戻したとき
        #expect(timeline.position(at: 0, from: 1, in: positions) == 100)
        #expect(timeline.position(at: 0.4, from: 1, in: positions) == 40)
    }

    /// 位置で図を上下に分けるため、図の高さをわずかでも超えると、範囲を作れない
    @Test func 移り終わる直前でも計算の誤差で行き過ぎない() {
        for count in 0 ..< 1000 {
            let time = timeline.start(of: 1) + 0.35 - Double(count) * 1e-11
            #expect(timeline.position(at: time, from: 0, in: [90, 250]) <= 250)
            #expect(timeline.position(at: time, from: 0, in: [250, 0]) >= 0)
        }
    }
}

@MainActor
struct ArticlePlaybackTests {
    private let a: ScenePlayer
    private let b: ScenePlayer
    private let playback: ArticlePlayback

    init() {
        let timeline = SceneTimeline(steps: [SceneStep("一", motion: 1), SceneStep("二", motion: 1), SceneStep("三", motion: 1)])
        a = ScenePlayer(id: "a", timeline: timeline)
        b = ScenePlayer(id: "b", timeline: timeline)
        playback = ArticlePlayback(players: [a, b], allowsAutoplay: true)
    }

    @Test func 画面に入ると再生し出ると止まる() {
        playback.setVisible(true, id: "a")
        #expect(a.isPlaying)
        playback.setVisible(false, id: "a")
        #expect(!a.isPlaying)
    }

    @Test func 途中で画面から出たアニメーションは戻ると続きから再生する() {
        playback.setVisible(true, id: "a")
        playback.advance(a, by: 0.5)
        playback.setVisible(false, id: "a")
        playback.setVisible(true, id: "a")
        #expect(a.isPlaying && a.time == 0.5)
    }

    @Test func 一部しか見えなくなったとき始めたばかりなら止め再生してきたものは続ける() {
        playback.setVisible(true, id: "a")
        playback.advance(a, by: 0.3)
        playback.setPartlyVisible(id: "a")
        #expect(!a.isPlaying)

        playback.setVisible(true, id: "a")
        playback.advance(a, by: 0.3)
        playback.setPartlyVisible(id: "a")
        #expect(a.isPlaying)
    }

    @Test func 自動再生を許す前に一部しか見えなくなったアニメーションは始めない() {
        playback.allowsAutoplay = false
        playback.setVisible(true, id: "a")
        playback.setPartlyVisible(id: "a")
        playback.allowsAutoplay = true
        #expect(!a.isPlaying)
    }

    @Test func ページを離れると止まり戻ると見えているものを続きから再生する() {
        playback.setVisible(true, id: "a")
        playback.advance(a, by: 0.5)
        playback.suspend()
        #expect(!a.isPlaying)
        playback.allowsAutoplay = true
        #expect(a.isPlaying && a.time == 0.5)
    }

    @Test func 二本見えているページに戻ると離れたときに再生していたほうを続ける() {
        playback.setVisible(true, id: "a")
        playback.setVisible(true, id: "b")
        playback.seek(b, to: 1)
        playback.suspend()
        #expect(!b.isPlaying)
        playback.allowsAutoplay = true
        #expect(!a.isPlaying && b.isPlaying && b.time == 1)
    }

    @Test func 手で止めてからページを離れると戻っても再生しない() {
        playback.setVisible(true, id: "a")
        playback.togglePlay(a)
        playback.suspend()
        playback.allowsAutoplay = true
        #expect(!a.isPlaying)
    }

    @Test func 最後まで再生したアニメーションは戻っても再生し直さない() {
        playback.setVisible(true, id: "a")
        playback.advance(a, by: 100)
        playback.setVisible(false, id: "a")
        playback.setVisible(true, id: "a")
        #expect(!a.isPlaying)
    }

    @Test func 手で止めたアニメーションは戻っても再生しない() {
        playback.setVisible(true, id: "a")
        playback.togglePlay(a)
        playback.setVisible(false, id: "a")
        playback.setVisible(true, id: "a")
        #expect(!a.isPlaying)
    }

    @Test func 直前に表示していた段階は進めても戻しても移す前の段階になる() {
        playback.setVisible(true, id: "a")
        #expect(a.previousStep == 0)
        playback.advance(a, by: a.timeline.start(of: 2))
        #expect(a.moment.step == 2 && a.previousStep == 0)
        playback.stepBackward(a)
        #expect(a.moment.step == 1 && a.previousStep == 2)
        playback.seek(a, to: a.time + 0.1)
        #expect(a.moment.step == 1 && a.previousStep == 2)
        playback.seek(a, to: a.time - 0.1)
        #expect(a.moment.step == 1 && a.previousStep == 1)
        playback.advance(a, by: 100)
        #expect(a.moment.step == 2 && a.previousStep == 1)
        playback.togglePlay(a)
        #expect(a.moment.step == 0 && a.previousStep == 2)
    }

    @Test func 止まっているところから再生すると直前の段階は表示中の段階と同じになる() {
        playback.setVisible(true, id: "a")
        playback.advance(a, by: a.timeline.start(of: 1))
        playback.togglePlay(a)
        #expect(a.moment.step == 1 && a.previousStep == 0)
        playback.togglePlay(a)
        #expect(a.moment.step == 1 && a.previousStep == 1)
        playback.togglePlay(a)
        playback.seek(a, to: 0)
        playback.togglePlay(a)
        #expect(a.moment.step == 0 && a.previousStep == 0)
    }

    @Test func 再生していないときに止めたアニメーションも自動では再生しない() {
        playback.setVisible(true, id: "a")
        playback.pause(b)
        #expect(a.isPlaying)
        playback.setVisible(true, id: "b")
        playback.advance(a, by: 100)
        #expect(!b.isPlaying)
        playback.togglePlay(b)
        #expect(b.isPlaying)
    }

    @Test func 終わった後に止めても位置を指定するとそこから再生する() {
        playback.setVisible(true, id: "a")
        playback.advance(a, by: 100)
        playback.pause(a)
        playback.seek(a, to: 1)
        #expect(a.isPlaying)
    }

    @Test func 段階や位置を移しただけのアニメーションは戻ると続きから再生する() {
        playback.setVisible(true, id: "a")
        playback.stepForward(a)
        playback.seek(a, to: 0.5)
        playback.setVisible(false, id: "a")
        playback.setVisible(true, id: "a")
        #expect(a.isPlaying && a.time == 0.5)
    }

    @Test func 二本見えていれば上から順に1本ずつ再生する() {
        playback.setVisible(true, id: "a")
        playback.setVisible(true, id: "b")
        #expect(a.isPlaying && !b.isPlaying)
        playback.advance(a, by: 100)
        #expect(!a.isPlaying && a.isFinished && b.isPlaying)
    }

    @Test func 次のアニメーションは前の最後の文字を読む時間を取ってから動かす() {
        var events: [ScenePlaybackEvent] = []
        playback.setVisible(true, id: "a")
        playback.setVisible(true, id: "b")
        playback.advance(a, by: 100)
        playback.onEvent = { events.append($0) }
        // 読む時間は2秒。速さを2倍にすると1秒になる
        playback.advance(b, by: 0.9, speed: 2)
        playback.advance(b, by: 0.2, speed: 2)
        #expect(b.time == 0)
        playback.advance(b, by: 1.5)
        #expect(b.time == 1.5 && events.isEmpty)
    }

    @Test func 次のアニメーションを待っている間に操作すると待たずに動かす() {
        playback.setVisible(true, id: "a")
        playback.setVisible(true, id: "b")
        playback.advance(a, by: 100)
        playback.togglePlay(b)
        #expect(!b.isPlaying)
        playback.togglePlay(b)
        playback.advance(b, by: 0.5)
        #expect(b.time == 0.5)
    }

    @Test func 手で再生すると他のアニメーションは止まる() {
        playback.setVisible(true, id: "a")
        playback.togglePlay(b)
        #expect(!a.isPlaying && b.isPlaying)
    }

    @Test func 自動再生を許さない設定では手で再生したときだけ動く() {
        playback.allowsAutoplay = false
        playback.setVisible(true, id: "a")
        #expect(!a.isPlaying)
        playback.togglePlay(a)
        #expect(a.isPlaying)
    }

    @Test func 自動再生を許すと見えているアニメーションから始まる() {
        let playback = ArticlePlayback(players: [a, b], allowsAutoplay: false)
        playback.setVisible(true, id: "a")
        playback.setVisible(true, id: "b")
        playback.setVisible(false, id: "a")
        playback.allowsAutoplay = true
        #expect(!a.isPlaying && b.isPlaying)
    }

    @Test func 再生の開始と完了を1本ごとに1度だけ知らせる() {
        var events: [ScenePlaybackEvent] = []
        playback.onEvent = { events.append($0) }
        playback.setVisible(true, id: "a")
        playback.advance(a, by: 0.5)
        playback.advance(a, by: 100)
        #expect(events == [.started(id: "a"), .finished(id: "a")])

        playback.togglePlay(a)
        playback.advance(a, by: 100)
        #expect(events.count == 2)
    }

    @Test func 速さを変えると進み方だけが変わり開始の判定は実際に再生した時間で行う() {
        var events: [ScenePlaybackEvent] = []
        playback.onEvent = { events.append($0) }
        playback.setVisible(true, id: "a")
        playback.advance(a, by: 1, speed: 2)
        #expect(a.time == 2 && events.isEmpty)
        playback.advance(a, by: 1, speed: 0.5)
        #expect(a.time == 2.5 && events == [.started(id: "a")])
    }

    @Test func 通り過ぎただけのアニメーションは再生の開始を知らせない() {
        var events: [ScenePlaybackEvent] = []
        playback.onEvent = { events.append($0) }
        playback.setVisible(true, id: "a")
        playback.advance(a, by: 1)
        playback.setVisible(false, id: "a")
        #expect(events.isEmpty)

        playback.setVisible(true, id: "a")
        playback.advance(a, by: 1)
        #expect(events == [.started(id: "a")])
    }

    @Test func 再生位置を最後へ動かしただけでは完了と見なさない() {
        var events: [ScenePlaybackEvent] = []
        playback.onEvent = { events.append($0) }
        playback.seek(a, to: a.timeline.duration)
        playback.advance(a, by: 0.1)
        #expect(a.isFinished && events.isEmpty)
    }

    @Test func 段階を送ると続けて最後まで再生する() {
        playback.setVisible(true, id: "a")
        playback.stepForward(a)
        #expect(a.moment == SceneMoment(step: 1, progress: 0))
        playback.advance(a, by: 100)
        #expect(a.isFinished)
        playback.stepBackward(a)
        #expect(a.moment.step == 1 && a.isPlaying)
        playback.advance(a, by: 100)
        #expect(a.isFinished)
    }

    @Test func 一時停止しているときは送った段階だけを再生して止まる() {
        playback.togglePlay(a)
        playback.togglePlay(a)
        playback.stepForward(a)
        playback.advance(a, by: 100)
        #expect(a.moment == SceneMoment(step: 1, progress: 1))
        #expect(!a.isPlaying && !a.isFinished)
        playback.stepBackward(a)
        playback.advance(a, by: 100)
        #expect(a.moment == SceneMoment(step: 0, progress: 1))
    }

    @Test func 一時停止して最後の段階まで送っても見えている次の図は再生しない() {
        playback.setVisible(true, id: "a")
        playback.setVisible(true, id: "b")
        playback.togglePlay(a)
        playback.seek(a, to: a.timeline.start(of: 1))
        playback.stepForward(a)
        playback.advance(a, by: 100)
        #expect(a.isFinished && !b.isPlaying)
    }

    @Test func 一時停止して段階を送った後に再生すると最後まで進む() {
        playback.togglePlay(a)
        playback.togglePlay(a)
        playback.stepForward(a)
        playback.advance(a, by: 100)
        playback.togglePlay(a)
        playback.advance(a, by: 100)
        #expect(a.isFinished)
    }

    @Test func 終わった後の再生は最初から始まる() {
        playback.togglePlay(a)
        playback.advance(a, by: 100)
        playback.togglePlay(a)
        #expect(a.time == 0 && a.isPlaying)
    }

    @Test func 位置の指定は範囲に収め再生中か終わった後ならそこから再生する() {
        playback.togglePlay(a)
        playback.seek(a, to: 1)
        #expect(a.time == 1 && a.isPlaying)
        playback.seek(a, to: 999)
        #expect(a.time == a.timeline.duration && !a.isPlaying)
        playback.seek(a, to: -1)
        #expect(a.time == 0 && a.isPlaying)
    }

    @Test func ほかの図の再生中に位置を指定すると指定したほうを再生する() {
        playback.setVisible(true, id: "a")
        playback.seek(b, to: 1)
        #expect(!a.isPlaying && b.isPlaying && b.time == 1)
    }

    @Test func 一時停止した図の位置を移しても再生中の図は止まらない() {
        playback.togglePlay(b)
        playback.togglePlay(b)
        playback.setVisible(true, id: "a")
        playback.seek(b, to: 1)
        #expect(a.isPlaying && !b.isPlaying && b.time == 1)
    }

    @Test func 位置を最後へ移すと見えている次の図を再生する() {
        playback.setVisible(true, id: "a")
        playback.setVisible(true, id: "b")
        playback.seek(b, to: 1)
        playback.seek(b, to: 999)
        #expect(a.isPlaying && b.isFinished)
    }

    @Test func 自動再生しない設定では再生していない図の位置を指定しても再生しない() {
        playback.allowsAutoplay = false
        playback.seek(a, to: 1)
        #expect(a.time == 1 && !a.isPlaying)
    }

    @Test func 一時停止しているときに位置を指定しても再生しない() {
        playback.togglePlay(a)
        playback.togglePlay(a)
        playback.seek(a, to: 999)
        playback.seek(a, to: 1)
        #expect(a.time == 1 && !a.isPlaying)
    }
}

@MainActor
struct ReadingPositionStoreTests {
    @Test func 保存した節を次の起動で読み戻す() throws {
        let suite = "ReadingPositionStoreTests"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let article = try ArticleParser.parse(id: "a", markdown: "# 題名\n\n概要\n\n## 節1\n\n1\n\n## 節2\n\n2")

        ReadingPositionStore(defaults: defaults).save(article.sections[1], in: article, onlyForward: false)
        #expect(ReadingPositionStore(defaults: defaults).section(in: article)?.title == "節2")

        let updated = try ArticleParser.parse(id: "a", markdown: "# 題名\n\n概要\n\n## 節1\n\n1")
        #expect(ReadingPositionStore(defaults: defaults).section(in: updated) == nil)
    }

    @Test func 先へ進んだときだけ保存する指定では前の節で上書きしない() throws {
        let suite = "ReadingPositionStoreTests.onlyForward"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let article = try ArticleParser.parse(id: "a", markdown: "# 題名\n\n概要\n\n## 節1\n\n1\n\n## 節2\n\n2\n\n## 節3\n\n3")
        let positions = ReadingPositionStore(defaults: defaults)

        positions.save(article.sections[1], in: article, onlyForward: true)
        positions.save(article.sections[0], in: article, onlyForward: true)
        #expect(positions.section(in: article)?.title == "節2")
        positions.save(article.sections[2], in: article, onlyForward: true)
        #expect(positions.section(in: article)?.title == "節3")
        positions.save(article.sections[0], in: article, onlyForward: false)
        #expect(positions.section(in: article)?.title == "節1")
    }
}
