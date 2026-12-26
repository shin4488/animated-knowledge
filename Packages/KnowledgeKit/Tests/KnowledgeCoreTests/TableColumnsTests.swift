import CoreGraphics
import KnowledgeCore
import Testing

struct TableColumnsTests {
    @Test("1行で収まる表は、余った幅を等しく分ける")
    func fits() {
        #expect(TableColumns.widths(words: [40, 60], lines: [40, 100], available: 200) == [70, 130])
    }

    @Test("語が途中で切れない幅を先に割り当て、残りを足りない長さに応じて配る")
    func keepsWords() {
        #expect(TableColumns.widths(words: [120, 60, 30], lines: [120, 260, 30], available: 300) == [120, 150, 30])
        #expect(TableColumns.widths(words: [40, 40], lines: [140, 340], available: 180) == [65, 115])
    }

    @Test("1行の幅のほうが狭い列は、1行の幅で足りる")
    func lineNarrowerThanWord() {
        #expect(TableColumns.widths(words: [80, 40], lines: [30, 400], available: 200) == [30, 170])
    }
}
