import KnowledgeCore
import SwiftUI

/// 図の色。同じ意味のものを、どの図でも同じ色で示す
enum DiagramTone: String, SettingChoice {
    case request, response, failure, note, waiting

    var color: Color {
        switch self {
        case .request: .blue
        case .response: .green
        case .failure: .red
        case .note: .orange
        case .waiting: .gray
        }
    }
}

/// 四角と矢印の後ろに敷いてある枠。矢印に重ねる文字の背景を、枠の色に合わせるために使う
struct DiagramBackdrop {
    /// 左端の位置と幅。図の幅を 1 とする
    var x: Double
    var width: Double
    var y: CGFloat
    var height: CGFloat
    var color: Color
}

extension EnvironmentValues {
    @Entry var diagramBackdrops: [DiagramBackdrop] = []
}

extension View {
    /// 近くの動きの意味や結果を書く、点線の吹き出しの背景
    func noteBackground(_ color: Color, cornerRadius: CGFloat = 8) -> some View {
        background(color.opacity(0.14), in: .rect(cornerRadius: cornerRadius))
            .overlay { RoundedRectangle(cornerRadius: cornerRadius).strokeBorder(color.opacity(0.7), style: .init(lineWidth: 1, dash: [3, 2])) }
    }
}

extension Path {
    /// 矢じり。伸び始めは、出発するものに重ならないよう、進んだ距離 `travel` までの長さに、形を保って縮める
    static func arrowHead(at tip: CGPoint, direction: CGVector, length: CGFloat, halfWidth: CGFloat, travel: CGFloat) -> Path {
        let scale = min(1, max(0, travel) / length)
        let length = length * scale, halfWidth = halfWidth * scale
        return Path { path in
            path.move(to: tip)
            for side in [halfWidth, -halfWidth] {
                path.addLine(to: CGPoint(
                    x: tip.x - direction.dx * length - direction.dy * side, y: tip.y - direction.dy * length + direction.dx * side
                ))
            }
            path.closeSubpath()
        }
    }
}

/// 付けた順に並べた色から決まる、今の色。付け直すときは、前の色から移る
struct MarkColor {
    var color = Color.clear
    /// 色が付いている割合
    var coverage = 0.0

    init(_ marks: [(tone: DiagramTone, progress: Double)]) {
        guard let last = marks.last else { return }
        if let previous = marks.dropLast().last {
            color = previous.tone.color.mix(with: last.tone.color, by: last.progress)
            coverage = 1
        } else {
            color = last.tone.color.opacity(last.progress)
            coverage = last.progress
        }
    }
}

extension Double {
    /// 全体の進み具合のうち、`start` から `end` までの間を 0〜1 に直す
    func part(_ start: Double, _ end: Double) -> Double {
        Swift.min(Swift.max((self - start) / (end - start), 0), 1)
    }

    func part(_ range: ClosedRange<Double>) -> Double { part(range.lowerBound, range.upperBound) }
}

extension SceneMoment {
    /// 今の段階の動きを見分けられるよう、過ぎた段階の動きを薄くする
    func emphasis(of step: Int) -> Double { 1 - 0.55 * progress(of: step + 1).part(0, 0.08) }
}

extension String {
    /// 文字のない四角を描くための空白だけの文字を含む
    var isBlank: Bool { allSatisfy(\.isWhitespace) }
    var lineCount: Int { components(separatedBy: "\n").count }
    /// 狭い四角に1文字ずつ縦に並べた語を、説明文と読み上げのために1つの語に戻す
    var joiningVerticalText: String {
        components(separatedBy: "\n").allSatisfy { $0.count == 1 } ? replacing("\n", with: "") : self
    }
}

extension Color {
    /// 設定ファイルで使う色の名前
    static let diagramColors: [String: Color] = [
        "blue": .blue, "brown": .brown, "gray": .gray, "green": .green, "indigo": .indigo,
        "orange": .orange, "primary": .primary, "purple": .purple, "red": .red, "teal": .teal,
    ]
}

extension SettingFields {
    /// `["from", "to"]` のように、2つを並べて書いた値
    func pair<Value: Decodable>(_ name: String) throws -> (from: Value, to: Value) {
        try pair(self(name), at: name)
    }

    func pair<Value>(_ values: [Value], at name: String) throws -> (from: Value, to: Value) {
        guard values.count == 2 else { throw error("2つ並べて書きます", at: name) }
        return (values[0], values[1])
    }

    /// 動きの秒数。0 では、進み具合を計算できない
    func motion() throws -> TimeInterval {
        let seconds: TimeInterval = try self("motion")
        guard seconds > 0 else { throw error("0 より大きい秒数にします", at: "motion") }
        return seconds
    }

    /// 図に置いたものの id を指しているかを確かめる
    func check(_ ids: some Sequence<String>, in known: [String]) throws {
        let missing = Set(ids).subtracting(known).sorted()
        guard missing.isEmpty else { throw error("指せない id があります：\(missing.joined(separator: "、"))") }
    }

    func checkUnique(_ ids: [String]) throws {
        let repeated = Dictionary(grouping: ids, by: \.self).filter { $0.value.count > 1 }.keys.sorted()
        guard repeated.isEmpty else { throw error("同じ id が2つあります：\(repeated.joined(separator: "、"))") }
    }

    /// 何番目かで指す `name` の値が、範囲の中にあるかを確かめる。番号は 0 から数える
    func check(_ name: String, _ numbers: some Sequence<Int>, in range: Range<Int>) throws {
        let outside = Set(numbers).filter { !range.contains($0) }.sorted()
        guard outside.isEmpty else {
            throw error("\(name) の \(outside.map(String.init).joined(separator: "、")) は使えません。使えるのは \(range.lowerBound)〜\(range.upperBound - 1)")
        }
    }

    /// 順に対応させる `name` と `other` の数が、同じかを確かめる
    func check(_ name: String, _ values: some Collection, matches other: String, _ others: some Collection) throws {
        guard values.count == others.count else { throw error("\(name) は \(other) と同じ \(others.count) 個にします。今は \(values.count) 個です") }
    }
}
