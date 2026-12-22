import KnowledgeCore
import SwiftUI

/// 一覧のテーマを並び替える画面。動かすたびに保存する
struct TopicOrderView: View {
    /// アプリの標準の順番
    let topics: [KnowledgeTopic]
    let order: TopicOrderStore
    let onEvent: @MainActor (KnowledgeEvent) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(topics.sorted(by: order)) { topic in
                    Label(topic.article.title, systemImage: topic.symbolName)
                }
                .onMove { source, destination in
                    var ids = topics.sorted(by: order).map(\.id)
                    ids.move(fromOffsets: source, toOffset: destination)
                    order.save(ids, standardIDs: topics.map(\.id))
                    onEvent(.topicsReordered)
                }
            }
            #if os(iOS)
            .environment(\.editMode, .constant(.active))
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .navigationTitle("並び替え")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("標準に戻す") {
                        withAnimation { order.reset() }
                        onEvent(.topicOrderReset)
                    }
                        .disabled(!order.isCustomized)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }
                }
            }
        }
    }
}

extension [KnowledgeTopic] {
    @MainActor
    func sorted(by order: TopicOrderStore) -> [KnowledgeTopic] {
        order.sorted(map(\.id)).compactMap { id in first { $0.id == id } }
    }
}
