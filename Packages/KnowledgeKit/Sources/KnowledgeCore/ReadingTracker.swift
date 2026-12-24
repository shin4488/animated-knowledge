import CoreGraphics

/// 記事の中で読んでいる場所。部品の位置とスクロール量から、画面の上端にある部品と、読んでいる節を決める
@MainActor
public final class ReadingTracker {
    /// 記事の中の部品。上から順に並ぶ
    public struct BlockID: Hashable, Comparable, Sendable {
        public let section: Int
        /// 0 は節の見出し、1 以降は本文の部品
        public let index: Int

        public init(section: Int, index: Int = 0) {
            self.section = section
            self.index = index
        }

        public static func < (lhs: Self, rhs: Self) -> Bool { (lhs.section, lhs.index) < (rhs.section, rhs.index) }
    }

    public private(set) var topBlock: BlockID?
    public private(set) var section: Int?
    private var tops: [BlockID: CGFloat] = [:]
    private var width: CGFloat?
    private var isRestoring = false

    public init() {}

    /// 記事の中での、部品の上端の位置を伝える
    public func place(_ block: BlockID, top: CGFloat) { tops[block] = top }

    /// 画面の上端に来た記事の中の位置と、画面の幅を伝える。
    /// 幅が変わると折り返しが変わり、同じスクロール量でも別の場所が見える。そのときは、上端に戻す部品を返す。`restored` を呼ぶまで、読んでいる場所は変えない
    public func scroll(to top: CGFloat, width: CGFloat) -> BlockID? {
        defer { self.width = width }
        if let topBlock, let previousWidth = self.width, previousWidth != width {
            isRestoring = true
            return topBlock
        }
        guard !isRestoring else { return nil }
        // 部品と部品の間の余白が上端にあるときは、すぐ下の部品を選ぶ
        topBlock = tops.filter { $0.value < top + 44 }.keys.max()
        section = tops.filter { $0.key.index == 0 && $0.value < top + 200 }.keys.max()?.section
        return nil
    }

    public func restored() { isRestoring = false }
}
