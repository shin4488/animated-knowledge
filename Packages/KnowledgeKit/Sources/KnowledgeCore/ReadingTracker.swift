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
    private var layout: AnyHashable?
    private var isRestoring = false
    private let sectionSpacing: CGFloat
    private let blockSpacing: CGFloat

    /// 節と節、節の中の部品と部品の間隔を渡す
    public init(sectionSpacing: CGFloat, blockSpacing: CGFloat) {
        self.sectionSpacing = sectionSpacing
        self.blockSpacing = blockSpacing
    }

    /// 記事の中での、部品の上端の位置を伝える
    public func place(_ block: BlockID, top: CGFloat) { tops[block] = top }

    /// 画面の上端に来た記事の中の位置と、折り返しを決める条件（画面の幅と文字の大きさ）を伝える。
    /// 条件が変わると、同じスクロール量でも別の場所が見える。そのときは、上端に戻す部品を返す。`restored` を呼ぶまで、読んでいる場所は変えない
    public func scroll(to top: CGFloat, layout: some Hashable) -> BlockID? {
        let previous = self.layout
        self.layout = AnyHashable(layout)
        if let topBlock, let previous, previous != self.layout {
            isRestoring = true
            return topBlock
        }
        guard !isRestoring else { return nil }
        // 一部でも見えている部品のうち、いちばん上のものを選ぶ。部品の上の余白が上端にあるときは、前の部品は隠れている
        topBlock = tops.filter { $0.value < top + ($0.key.index == 0 ? sectionSpacing : blockSpacing) }.keys.max()
        section = tops.filter { $0.key.index == 0 && $0.value < top + 200 }.keys.max()?.section
        return nil
    }

    public func restored() { isRestoring = false }
}
