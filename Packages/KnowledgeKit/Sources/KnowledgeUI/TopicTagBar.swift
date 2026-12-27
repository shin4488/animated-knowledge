import SwiftUI

/// 一覧に出すテーマをタグで絞り込むボタンの列。画面の幅に入りきらないタグは、横にスクロールして選ぶ
struct TopicTagBar: View {
    let tags: [String]
    @Binding var selection: String?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach([nil] + tags, id: \.self) { button($0) }
                }
                .padding(.horizontal, 16)
            }
            // 端で切れているタグを選んでも、名前の全体が見えるようにする
            .onChange(of: selection) { withAnimation { proxy.scrollTo(selection, anchor: .center) } }
            .frame(maxWidth: ReadingLayout.maxWidth)
            .frame(maxWidth: .infinity)
            .background(.background)
        }
    }

    /// `tag` が nil のときは「すべて」のボタンになり、押すと絞り込みを解除する
    private func button(_ tag: String?) -> some View {
        let isSelected = selection == tag
        return Button {
            selection = isSelected ? nil : tag
        } label: {
            Text(tag ?? "すべて")
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isSelected ? AnyShapeStyle(.tint.opacity(0.12)) : AnyShapeStyle(.clear), in: .capsule)
                .overlay { Capsule().strokeBorder(isSelected ? AnyShapeStyle(.tint.opacity(0.7)) : AnyShapeStyle(.primary.opacity(0.15))) }
                // 見た目より広い範囲で押せるようにする
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
