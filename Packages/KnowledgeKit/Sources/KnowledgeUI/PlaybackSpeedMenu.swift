import KnowledgeCore
import SwiftUI

/// 再生の速さ。すべてのアニメーションで共通にし、アプリを終了しても保つ
enum PlaybackSpeed {
    static let key = "playbackSpeed"
    static let standard = 1.0
    static let choices = [0.5, 0.75, standard, 1.25, 1.5, 2]
    /// 標準の速さで、図の時間（`SceneTimeline` の秒）を進める倍率
    static let timelineRate = 1.15

    static var current: Double { UserDefaults.standard.object(forKey: key) as? Double ?? standard }
}

struct PlaybackSpeedMenu: View {
    let player: ScenePlayer
    let playback: ArticlePlayback
    @AppStorage(PlaybackSpeed.key) private var speed = PlaybackSpeed.standard

    var body: some View {
        Menu {
            Picker("再生速度", selection: selection) {
                ForEach(PlaybackSpeed.choices, id: \.self) { choice in
                    Text(Self.title(of: choice) + (choice == PlaybackSpeed.standard ? "（標準）" : "")).tag(choice)
                }
            }
        } label: {
            Text(Self.title(of: speed))
                .font(.caption.weight(.semibold).monospacedDigit())
                .lineLimit(1)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .accessibilityLabel("再生速度")
        .accessibilityValue(Self.title(of: speed))
    }

    /// 速さはページのすべての図で共通のため、変わったことではなく、このメニューで選んだことを知らせる
    private var selection: Binding<Double> {
        Binding {
            speed
        } set: { choice in
            guard choice != speed else { return }
            speed = choice
            playback.onEvent?(.speedChanged(id: player.id))
        }
    }

    private static func title(of speed: Double) -> String { "\(speed.formatted())倍" }
}
