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
    /// 段階を1つだけ再生するときに止まる時刻
    @ObservationIgnored private var stopTime: TimeInterval?

    public init(id: String, timeline: SceneTimeline) {
        self.id = id
        self.timeline = timeline
    }

    public var moment: SceneMoment { timeline.moment(at: time) }
    public var isFinished: Bool { time >= timeline.duration }
    public var canStepForward: Bool { moment.step < timeline.steps.count - 1 }
    public var canStepBackward: Bool { moment.step > 0 }

    /// 最後まで再生した後は、最初から再生する
    func play() {
        if isFinished { time = 0 }
        stopTime = nil
        isPlaying = true
    }

    func pause() {
        isPlaying = false
        stopTime = nil
    }

    /// 指定した段階だけを再生し、動きが終わったところで止まる
    func play(step: Int) {
        time = timeline.start(of: step)
        stopTime = timeline.settledTime(of: step)
        isPlaying = true
    }

    func seek(to time: TimeInterval) {
        pause()
        self.time = min(max(time, 0), timeline.duration)
    }

    func advance(by interval: TimeInterval) {
        guard isPlaying else { return }
        let end = stopTime ?? timeline.duration
        time = min(time + interval, end)
        if time >= end { pause() }
    }
}

/// アニメーションの再生開始・完了イベント。1回のページ表示につき、1本ごとに1度だけ通知する
public enum ScenePlaybackEvent: Equatable, Sendable {
    /// 目次やスクロールで通り過ぎたものを含めないよう、合計で2秒以上再生したときに知らせる
    case started(id: String)
    case finished(id: String)
}

/// 1つのページにある複数のアニメーションの再生。同時に再生するのは1本だけにする
@MainActor
public final class ArticlePlayback {
    public let players: [ScenePlayer]
    /// 前回読んだ節へ移動し終えるまでと、アニメーションの自動再生をオフにする設定のときは、画面に入っても再生を始めない
    public var allowsAutoplay: Bool {
        didSet { autoplayIfIdle() }
    }

    public var onEvent: ((ScenePlaybackEvent) -> Void)?

    private var playedTimes: [String: TimeInterval] = [:]
    private var startedIDs: Set<String> = []
    private var finishedIDs: Set<String> = []
    private var visibleIDs: Set<String> = []
    /// 利用者が操作したアニメーション。止めた位置から勝手に動き出さないよう、自動では再生しない
    private var touchedIDs: Set<String> = []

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

    public func togglePlay(_ player: ScenePlayer) {
        if player.isPlaying {
            touchedIDs.insert(player.id)
            player.pause()
        } else {
            takeOver(player)
            player.play()
        }
    }

    public func stepForward(_ player: ScenePlayer) {
        guard player.canStepForward else { return }
        takeOver(player)
        player.play(step: player.moment.step + 1)
    }

    public func stepBackward(_ player: ScenePlayer) {
        guard player.canStepBackward else { return }
        takeOver(player)
        player.play(step: player.moment.step - 1)
    }

    public func seek(_ player: ScenePlayer, to time: TimeInterval) {
        takeOver(player)
        player.seek(to: time)
    }

    public func advance(_ player: ScenePlayer, by interval: TimeInterval) {
        let wasPlaying = player.isPlaying
        player.advance(by: interval)
        if wasPlaying {
            playedTimes[player.id, default: 0] += interval
            if playedTimes[player.id, default: 0] >= 2 || player.isFinished, startedIDs.insert(player.id).inserted {
                onEvent?(.started(id: player.id))
            }
            if player.isFinished, finishedIDs.insert(player.id).inserted { onEvent?(.finished(id: player.id)) }
        }
        // 最後まで終わったら、同じ画面に見えている次のアニメーションへ進む
        if player.isFinished { autoplayIfIdle() }
    }

    private func takeOver(_ player: ScenePlayer) {
        touchedIDs.insert(player.id)
        for other in players where other !== player { other.pause() }
    }

    private func autoplayIfIdle() {
        guard allowsAutoplay, !players.contains(where: \.isPlaying) else { return }
        players.first { visibleIDs.contains($0.id) && !touchedIDs.contains($0.id) && !$0.isFinished }?.play()
    }
}
