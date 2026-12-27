import SwiftUI

/// 利用者の閲覧操作を表すイベント。何に使うか、どこへ送るかはアプリが決める
public enum KnowledgeEvent: Equatable, Sendable {
    public enum Source: String, Sendable {
        case list, link
    }

    case listShown
    case topicOpened(topicID: String, source: Source)
    /// 用語のリンク先から戻ったときも含め、テーマのページが画面に出た
    case topicShown(topicID: String)
    /// 節を開いたまま、通り過ぎたのではないと見なせる時間がたった。1回の表示で、節ごとに1度だけ
    case sectionRead(topicID: String, number: Int, title: String)
    /// ページの最後まで表示した。1回の表示で1度だけ
    case topicFinished(topicID: String)
    /// アニメーションの再生が始まった・最後まで終わった。1回の表示で、1本ごとに1度だけ
    /// `speed` は、標準を 1 とした、そのときの再生の速さ
    case sceneStarted(topicID: String, sceneID: String, speed: Double)
    case sceneFinished(topicID: String, sceneID: String, speed: Double)
    /// アニメーションのメニューで再生の速さを変えた。`speed` は、変えた後の速さ
    case playbackSpeedChanged(topicID: String, sceneID: String, speed: Double)
    case codeCopied(topicID: String)
    case topicsReordered
    case topicOrderReset
}

/// コードをコピーしたことを、記事の部品からページへ知らせる
struct CodeCopyAction: Equatable {
    var topicID: String?
    var handler: @MainActor () -> Void = {}

    /// クロージャは比較できないため、テーマが同じなら同じものと見なし、記事の部品を描き直さない
    nonisolated static func == (lhs: Self, rhs: Self) -> Bool { lhs.topicID == rhs.topicID }
}

extension EnvironmentValues {
    @Entry var codeCopyAction = CodeCopyAction()
}
