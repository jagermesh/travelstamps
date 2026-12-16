import SwiftUI

/// The category filter row shared by Explore (list and map) and Journey: one horizontally scrolling line of chips, a chip per
/// group (symbol in the group colour and the title). Single-select: choosing a chip replaces the previous one and tapping the selected chip clears it; nothing selected means
/// no filter. A selection of several groups (from an older version or a caller) is still shown and simply replaced by the next tap.
/// `onCustomize` adds a trailing neutral "Customize" chip (Explore only).
struct CategoryChipRow: View {
    let groups: [PlaceGroup]
    @Binding var selection: Set<PlaceGroup>
    var onMap = false
    var onCustomize: (() -> Void)? = nil
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(groups, id: \.self) { group in
                        let selected = selection.contains(group)
                        let tint = Theme.color(for: group)
                        Button {
                            selection = selected ? [] : [group]
                        } label: {
                            HStack(spacing: 6) {
                                SymbolIcon(group.symbol).foregroundStyle(tint).accessibilityHidden(true)
                                Text(group.title).lineLimit(1)
                            }
                            .font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(Theme.ink)
                            .padding(.horizontal, 14).frame(minHeight: 44)
                            .background { fill(selected: selected, tint: tint) }
                            .overlay { if selected { Capsule().strokeBorder(tint, lineWidth: 1.5) } }
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(group.title)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .id(group)
                    }
                    if let onCustomize {
                        Button(action: onCustomize) {
                            HStack(spacing: 6) {
                                Image(systemName: "slider.horizontal.3").accessibilityHidden(true)
                                Text("Customize").lineLimit(1)
                            }
                            .font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(Theme.slate)
                            .padding(.horizontal, 14).frame(minHeight: 44)
                            .background { fill(selected: false, tint: Theme.slate) }
                            .contentShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Opens Settings to choose categories")
                        .id("customize")
                    }
                }
                .padding(.horizontal, ScreenTitle.horizontalPadding)
            }
            // The row runs edge to edge while its content lines up with the page margins.
            .padding(.horizontal, -ScreenTitle.horizontalPadding)
            .onChange(of: selection) { old, now in
                if let g = now.subtracting(old).first {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.25)) { proxy.scrollTo(g, anchor: .center) }
                }
            }
            .onAppear { if let g = PlaceGroup.allCases.first(where: selection.contains) { proxy.scrollTo(g, anchor: .center) } }
        }
    }

    /// The surface colour in lists, a blurred material over the map (legible in light and dark).
    @ViewBuilder
    private func fill(selected: Bool, tint: Color) -> some View {
        if onMap {
            Capsule().fill(.regularMaterial).overlay(Capsule().fill(selected ? tint.opacity(0.18) : Color.clear))
        } else {
            Capsule().fill(selected ? tint.opacity(0.16) : Theme.surface)
        }
    }
}
