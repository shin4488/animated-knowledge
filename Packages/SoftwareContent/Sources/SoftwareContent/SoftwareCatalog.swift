import Foundation
import KnowledgeUI

/// ソフトウェアエンジニア向けのアプリに載せるテーマ
public enum SoftwareCatalog {
    public static func load() throws -> KnowledgeCatalog {
        try KnowledgeCatalog(directory: Bundle.module.resourceURL ?? Bundle.module.bundleURL, diagrams: diagrams)
    }

    /// 設定ファイルの `kind` と、図の部品。使い方と書ける項目は、それぞれの部品に書いてある
    private static let diagrams: [String: any DiagramSetting.Type] = [
        // どのテーマでも使う図
        "block": BlockDiagram.self,
        "region": RegionDiagram.self,
        "sequence": SequenceDiagram.self,
        "timeline": TimelineDiagram.self,
        "message": MessageDiagram.self,
        "joined": JoinedDiagram.self,
        // 決まった内容を見せる図
        "backlog": BacklogChart.self,
        "blockPattern": BlockPatternDiagram.self,
        "codeState": CodeStateDiagram.self,
        "commitGraph": CommitGraphDiagram.self,
        "congestion": CongestionChart.self,
        "eventLoop": EventLoopDiagram.self,
        "expiry": ExpiryChart.self,
        "keySize": KeySizeDiagram.self,
        "originLoad": OriginLoadChart.self,
        "renderProfile": RenderProfileDiagram.self,
        "roundTrip": RoundTripDiagram.self,
        "searchRanking": SearchRankingDiagram.self,
        "similarityMap": SimilarityMapDiagram.self,
        "siteOrigin": SiteOriginDiagram.self,
        "tokenSize": TokenSizeChart.self,
        "tokenString": TokenStringDiagram.self,
    ]
}
