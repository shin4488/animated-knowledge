import Foundation
import Observation

/// 1本のアニメーションの再生位置
@MainActor
@Observable
public final class ScenePlayer: Identifiable {
    public let id: String
    public let timeline: SceneTimeline
    public private(set) var time: TimeInterval = 0
    public private(set) var isPlaying = false
    /// 表示中の段階に移る前に表示していた段階。段階を戻したときは、表示中の段階より後になる。止まっているところから再生したときと、同じ段階の中で戻ったときは、表示中の段階と同じになる
    public private(set) var previousStep = 0
    /// 段階を1つだけ再生するときに止まる時刻
    @ObservationIgnored private var stopTime: TimeInterval?
    /// 再生を始めてから、図を動かさずに待つ残りの時間
    @ObservationIgnored private var delay: TimeInterval = 0

    public init(id: String, timeline: SceneTimeline) {
        self.id = id
        self.timeline = timeline
    }

    public var moment: SceneMoment { timeline.moment(at: time) }
    public var isFinished: Bool { time >= timeline.duration }
    public var canStepForward: Bool { moment.step < timeline.steps.count - 1 }
    public var canStepBackward: Bool { moment.step > 0 }
    var isWaiting: Bool { delay > 0 }

    /// 最後まで再生した後は、最初から再生する
    func play(after delay: TimeInterval = 0) {
        move(to: isFinished ? 0 : time)
        self.delay = delay
        stopTime = nil
        isPlaying = true
    }

    func pause() {
        isPlaying = false
        stopTime = nil
    }

    /// 指定した段階から再生する。`stopsAfterStep` なら、その段階の動きが終わったところで止まる
    func play(step: Int, stopsAfterStep: Bool) {
        move(to: timeline.start(of: step))
        stopTime = stopsAfterStep ? timeline.settledTime(of: step) : nil
        isPlaying = true
    }

    /// 再生する位置を移す。`plays` なら、そこから最後まで再生する
    func seek(to time: TimeInterval, plays: Bool) {
        move(to: min(max(time, 0), timeline.duration))
        stopTime = nil
        isPlaying = plays && !isFinished
    }

    private func move(to time: TimeInterval) {
        let step = moment.step
        if !isPlaying || time < self.time || timeline.moment(at: time).step != step { previousStep = step }
        self.time = time
        delay = 0
    }

    func advance(by interval: TimeInterval) {
        guard isPlaying else { return }
        guard !isWaiting else {
            delay -= interval
            return
        }
        let end = stopTime ?? timeline.duration
        let step = moment.step
        time = min(time + interval, end)
        if moment.step != step { previousStep = step }
        if time >= end { pause() }
    }
}

/// アニメーションの再生のイベント。開始と完了は、1回のページ表示につき、1本ごとに1度だけ通知する
public enum ScenePlaybackEvent: Equatable, Sendable {
    /// 目次やスクロールで通り過ぎたものを含めないよう、合計で2秒以上再生したときに知らせる
    case started(id: String)
    case finished(id: String)
    /// 利用者が、このアニメーションのメニューで再生の速さを変えた
    case speedChanged(id: String)
}

/// 1つのページにある複数のアニメーションの再生。同時に再生するのは1本だけにする
@MainActor
public final class ArticlePlayback {
    public let players: [ScenePlayer]
    /// 前回読んだ節へ移動し終えるまで、ページが画面から消えている間、アニメーションの自動再生をオフにする設定のときは、図が見えても再生を始めない
    public var allowsAutoplay: Bool {
        didSet {
            guard allowsAutoplay else { return }
            if let suspendedID, !pausedIDs.contains(suspendedID) { player(id: suspendedID)?.play() }
            suspendedID = nil
            autoplayIfIdle()
        }
    }

    public var onEvent: ((ScenePlaybackEvent) -> Void)?

    private var playedTimes: [String: TimeInterval] = [:]
    private var startedIDs: Set<String> = []
    private var finishedIDs: Set<String> = []
    private var visibleIDs: Set<String> = []
    /// 利用者が一時停止したアニメーション。再生ボタンを押すまで、自動では再生しない
    private var pausedIDs: Set<String> = []
    /// ページが画面から消えたときに再生していたアニメーション
    private var suspendedID: String?

    public init(players: [ScenePlayer], allowsAutoplay: Bool) {
        self.players = players
        self.allowsAutoplay = allowsAutoplay
    }

    public func player(id: String) -> ScenePlayer? { players.first { $0.id == id } }

    public func setVisible(_ isVisible: Bool, id: String) {
        if isVisible {
            visibleIDs.insert(id)
        } else {
            visibleIDs.remove(id)
            player(id: id)?.pause()
        }
        autoplayIfIdle()
    }

    /// 一部だけが見えているときに呼ぶ。
    /// ページを開いた直後は、ナビゲーションバーに隠れる分を除く前の広い範囲で、見えていると判定されることがある。範囲が決まって一部しか見えていないと分かったら、始めたばかりの再生を止める
    public func setPartlyVisible(id: String) {
        guard playedTimes[id, default: 0] < 0.5 else { return }
        setVisible(false, id: id)
    }

    /// ほかのページを重ねて開いたときやほかのアプリへ移ったときなど、ページが画面から消えたときに呼ぶ。戻ったときに `allowsAutoplay` を設定し直すと、再生していたものを続きから再生する
    public func suspend() {
        suspendedID = players.first(where: \.isPlaying)?.id
        allowsAutoplay = false
        players.forEach { $0.pause() }
    }

    public func togglePlay(_ player: ScenePlayer) {
        if player.isPlaying {
            pause(player)
        } else {
            pausedIDs.remove(player.id)
            pauseOthers(player)
            player.play()
        }
    }

    /// 再生ボタンを押すまで再生しない。まだ再生していないアニメーションも、自動では始めない
    public func pause(_ player: ScenePlayer) {
        guard !player.isFinished else { return }
        pausedIDs.insert(player.id)
        player.pause()
    }

    public func stepForward(_ player: ScenePlayer) {
        guard player.canStepForward else { return }
        play(player, step: player.moment.step + 1)
    }

    public func stepBackward(_ player: ScenePlayer) {
        guard player.canStepBackward else { return }
        play(player, step: player.moment.step - 1)
    }

    public func seek(_ player: ScenePlayer, to time: TimeInterval) {
        let plays = !pausedIDs.contains(player.id) && (allowsAutoplay || player.isPlaying || player.isFinished)
        if plays { pauseOthers(player) }
        player.seek(to: time, plays: plays)
        autoplayIfIdle()
    }

    /// `speed` は、1秒の間に図の時間を何秒進めるか
    public func advance(_ player: ScenePlayer, by interval: TimeInterval, speed: Double = 1) {
        guard player.isPlaying else { return }
        if !player.isWaiting { playedTimes[player.id, default: 0] += interval }
        player.advance(by: interval * speed)
        if playedTimes[player.id, default: 0] >= 2 || player.isFinished, startedIDs.insert(player.id).inserted {
            onEvent?(.started(id: player.id))
        }
        guard player.isFinished else { return }
        if finishedIDs.insert(player.id).inserted { onEvent?(.finished(id: player.id)) }
        // 同じ画面に見えている次のアニメーションへ、最後に現れた文字を読む時間を取ってから進む。1段階ずつ確かめているときは進まない
        if !pausedIDs.contains(player.id) { autoplayIfIdle(after: player.timeline.steps.last!.rest) }
    }

    /// 一時停止しているときに段階を送ると、1段階ずつ確かめられるよう、その段階だけを再生する
    private func play(_ player: ScenePlayer, step: Int) {
        pauseOthers(player)
        player.play(step: step, stopsAfterStep: pausedIDs.contains(player.id))
    }

    private func pauseOthers(_ player: ScenePlayer) {
        for other in players where other !== player { other.pause() }
    }

    private func autoplayIfIdle(after delay: TimeInterval = 0) {
        guard allowsAutoplay, !players.contains(where: \.isPlaying) else { return }
        players.first { visibleIDs.contains($0.id) && !pausedIDs.contains($0.id) && !$0.isFinished }?.play(after: delay)
    }
}
