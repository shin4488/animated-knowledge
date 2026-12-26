import CoreGraphics

/// アニメーションが画面に見えている程度。説明文と図の両方が見えてから再生を始め、少し動かしただけでは止めないために使う
public enum SceneVisibility: Sendable, Equatable {
    case shown
    /// 再生してきたものは続け、まだ再生していないものは始めない範囲
    case partial
    case hidden

    /// `viewport` は、アニメーションの上端を 0 としたときの、画面に見えている範囲。アニメーションが画面より高いときは、画面を占める割合で決める
    public init(sceneHeight: CGFloat, viewport: ClosedRange<CGFloat>) {
        let height = min(sceneHeight, viewport.upperBound - viewport.lowerBound)
        guard height > 0 else {
            self = .hidden
            return
        }
        let visibleHeight = min(sceneHeight, viewport.upperBound) - max(0, viewport.lowerBound)
        switch visibleHeight / height {
        case 0.8...: self = .shown
        case 0.4...: self = .partial
        default: self = .hidden
        }
    }
}
