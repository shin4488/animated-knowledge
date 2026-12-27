import KnowledgeCore
import Testing
@testable import SoftwareContent

@MainActor
struct BlockDiagramTests {
    @Test func 新しいページの読み上げでは前のページと同じ四角に同じ文字があるときだけ省く() {
        let diagram = BlockDiagram(
            blocks: [
                .init(id: "kept", text: "残る文字", x: 0, width: 0.3, y: 0),
                .init(id: "left", text: "", x: 0, width: 0.3, y: 40),
                .init(id: "right", text: "", x: 0.5, width: 0.3, y: 40),
            ],
            steps: [
                .init(caption: "1つ目。", events: [.text("left", "受付済み")]),
                .init(caption: "2つ目。", events: [.text("right", "受付済み"), .mark(["right"], .request)], startsNewPage: true),
            ]
        )
        #expect(diagram.scene(id: "").timeline.steps.map(\.narration) == ["1つ目。\n残る文字\n受付済み", "2つ目。\n受付済み"])
    }

    @Test func 矢印と一緒に変わる文字は矢印が届いてから現れる() {
        let diagram = BlockDiagram(
            blocks: [.init(id: "a", text: "A", x: 0, width: 0.3, y: 0), .init(id: "b", text: "", x: 0.5, width: 0.3, y: 0)],
            steps: [.init(caption: "", events: [.together([.link(from: "a", to: "b", .request), .text("b", "届いた")])])]
        )
        // 動きの後に、文字を読む時間が続く
        let arrival = diagram.scene(id: "").timeline.steps[0].beatRanges[0].upperBound * 0.8
        #expect(diagram.firstTextProgress(in: ["b"], at: SceneMoment(step: 0, progress: arrival * 0.99)) == 0)
        #expect(diagram.firstTextProgress(in: ["b"], at: SceneMoment(step: 0, progress: 1)) == 1)
        #expect(diagram.firstTextProgress(in: ["a"], at: SceneMoment(step: 0, progress: 0)) == 1)
    }

    @Test func 始めに現れた文字を最初の動きで書き換えるときだけ先に読む時間を取る() {
        func firstChange(to text: String) -> Double {
            let diagram = BlockDiagram(
                blocks: [.init(id: "a", text: "count = 0", x: 0, width: 0.5, y: 0)],
                steps: [.init(caption: "", events: [.text("a", text)])]
            )
            let timeline = diagram.scene(id: "").timeline
            return stride(from: 0, through: timeline.duration, by: 0.01).first {
                diagram.firstTextProgress(in: ["a"], at: timeline.moment(at: $0)) > 0
            }!
        }
        // 囲む動きに0.5秒、9文字を読むのに2.25秒
        #expect(abs(firstChange(to: "count = 1") - (0.35 + 0.5 + 2.25)) < 0.02)
        // 元の文字が残るときは、すぐに書き足す
        #expect(firstChange(to: "count = 0\n書き足す") < 0.4)
    }

    @Test func 新しいページの先頭に並べた指す矢印は初めから表示する() {
        let diagram = BlockDiagram(
            blocks: [.init(id: "a", text: "A", x: 0, width: 0.3, y: 0), .init(id: "b", text: "B", x: 0.5, width: 0.3, y: 0)],
            steps: [.init(caption: "", events: [.point(from: "a", to: "b"), .mark(["b"], .request)], startsNewPage: true)]
        )
        let events = diagram.startedEvents(at: SceneMoment(step: 0, progress: 0))
        #expect(events.map(\.event.blockIDs) == [["a", "b"]])
        #expect(events.map(\.progress) == [1])
    }

    @Test func コードの行を実行するときはその行を読む時間を取る() {
        func motion(_ event: BlockDiagram.Event) -> Double {
            let diagram = BlockDiagram(
                blocks: [.init(id: "a", text: "count += 1", x: 0, width: 0.5, y: 0, style: .line)],
                steps: [.init(caption: "", events: [event, .mark(["a"], .request)])]
            )
            return diagram.scene(id: "").timeline.steps[0].motion
        }
        // 10文字を読むのに2.5秒。文字がなければ0.6秒
        #expect(abs(motion(.run("a", text: "count += 1")) - motion(.run("a", text: "")) - 1.9) < 0.01)
    }
}
