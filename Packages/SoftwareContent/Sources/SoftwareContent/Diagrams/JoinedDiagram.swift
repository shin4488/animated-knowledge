import KnowledgeCore
import KnowledgeUI
import SwiftUI

/// 別々に作った図を、1本のアニメーションとして続けて見せる。参加者や配置が、途中で変わる図に使う
struct JoinedDiagram: DiagramSetting {
    private struct Part: SettingValue {
        let diagram: any DiagramSetting

        init(_ field: SettingFields) throws { diagram = try field.diagram() }
    }

    private let parts: [Part]

    init(_ field: SettingFields) throws { parts = try field.list("scenes") }

    func scene(id: String) -> KnowledgeScene {
        let scenes = parts.map { $0.diagram.scene(id: id) }
        return KnowledgeScene(
            id: id,
            height: scenes.map(\.height).max() ?? 0,
            steps: scenes.flatMap(\.timeline.steps),
            captionPositions: scenes.flatMap(\.captionPositions)
        ) { moment in
            let starts = scenes.indices.map { index in scenes[..<index].reduce(0) { $0 + $1.timeline.steps.count } }
            let current = starts.lastIndex { $0 <= moment.step } ?? 0
            scenes[current]
                .stage(at: SceneMoment(step: moment.step - starts[current], progress: moment.progress))
                .frame(maxHeight: .infinity, alignment: .top)
        }
    }
}
