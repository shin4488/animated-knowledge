import CoreGraphics

/// 表の列の幅の決め方
public enum TableColumns {
    /// `words` は、列の中でいちばん長い、途中で折り返すと読みにくい語の幅。`lines` は、列の中身を1行で表示する幅。
    /// 語が途中で切れない幅を先に割り当て、残りを、1行で表示するのに足りない長さに応じて配る
    public static func widths(words: [CGFloat], lines: [CGFloat], available: CGFloat) -> [CGFloat] {
        let lineTotal = lines.reduce(0, +)
        guard lineTotal > available else { return lines.map { $0 + (available - lineTotal) / CGFloat(lines.count) } }
        let words = zip(words, lines).map(min)
        let wordTotal = words.reduce(0, +)
        let share = max(available - wordTotal, 0) / (lineTotal - wordTotal)
        return zip(words, lines).map { $0 + ($1 - $0) * share }
    }
}
