import SwiftUI

/// The "Travel story" card of the place page: one row per story (title, author), each opening the blogger's page in a full-height
/// Safari sheet inside the app (`SafariSheet`). We make no request ourselves; the link carries `ref=roampass` and `pid=<place id>` (`Story.linkURL`).
struct StoryCard: View {
    let stories: [Story]
    /// The canonical place id (what `StoryIndex` is keyed by).
    let placeID: String
    @State private var opened: OpenedStory?

    private struct OpenedStory: Identifiable {
        let id = UUID()
        let url: URL
    }
    var body: some View {
        SectionCard(title: "Travel story") {
            ForEach(Array(stories.enumerated()), id: \.element.id) { i, story in
                if i > 0 { Divider() }
                Button { opened = OpenedStory(url: story.linkURL(forPlaceID: placeID)) } label: {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(story.title).font(Theme.rounded(.body, weight: .semibold)).foregroundStyle(Theme.ink)
                                .lineLimit(2).multilineTextAlignment(.leading)
                            if let author = story.author {
                                Text("by \(author)").font(.footnote).foregroundStyle(Theme.slate).lineLimit(1)
                            }
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "arrow.up.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.slate)
                            .accessibilityHidden(true)
                    }
                    .frame(minHeight: 44).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(story.author.map { "Travel story, \(story.title), by \($0)" } ?? "Travel story, \(story.title)")
                .accessibilityHint("Opens in a browser sheet")
                .accessibilityAddTraits(.isLink)
            }
        }
        .sheet(item: $opened) { SafariSheet(url: $0.url).ignoresSafeArea() }
    }
}
