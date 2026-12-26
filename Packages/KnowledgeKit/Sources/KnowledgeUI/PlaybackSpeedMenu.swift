import SwiftUI

/// 再生の速さ。すべてのアニメーションで共通にし、アプリを終了しても保つ
enum PlaybackSpeed {
    static let key = "playbackSpeed"
    static let standard = 1.0
    static let choices = [0.5, 0.75, standard, 1.25, 1.5, 2]
}

/// 再生中に更新され続ける操作の部品から分け、メニューを開いている間に作り直されないようにする
struct PlaybackSpeedMenu: View {
    @AppStorage(PlaybackSpeed.key) private var speed = PlaybackSpeed.standard

    var body: some View {
        Menu {
            Picker("再生速度", selection: $speed) {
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

    private static func title(of speed: Double) -> String { "\(speed.formatted())倍" }
}
