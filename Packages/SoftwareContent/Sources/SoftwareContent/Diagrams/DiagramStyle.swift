import SwiftUI

/// 図の色。同じ意味のものを、どの図でも同じ色で示す
enum DiagramTone {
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

extension Double {
    /// 全体の進み具合のうち、`start` から `end` までの間を 0〜1 に直す
    func part(_ start: Double, _ end: Double) -> Double {
        Swift.min(Swift.max((self - start) / (end - start), 0), 1)
    }
}
