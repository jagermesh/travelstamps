import SwiftUI

/// One source row of the "Sources and licenses" screen. `link` is shown only when the repository records a real URL.
struct SourceEntry: Identifiable {
    let name: String
    let use: String
    let licence: String
    /// Our own one-sentence paraphrase of the terms; nil when the records give no honest summary.
    var summary: String? = nil
    var link: URL? = nil
    var linkTitle: String = "Licence and source"
    var id: String { name }
}

struct SourceSection: Identifiable {
    let title: String
    let entries: [SourceEntry]
    var id: String { title }
}

/// The content of the screen, in one place. UPDATE THIS LIST whenever a data source or an art source is added or changed
/// (see docs/architecture.md, "Sources and licenses screen").
enum SourcesContent {
    static let sections: [SourceSection] = [
        SourceSection(title: "Place data", entries: [
            SourceEntry(name: "Wikidata", use: "Names, coordinates, countries, areas, film locations and release years, and other facts about places.",
                        licence: "CC0 1.0",
                        summary: "No rights reserved: free to use and redistribute.",
                        link: URL(string: "https://www.wikidata.org/wiki/Wikidata:Licensing"))]),
        SourceSection(title: "Descriptions", entries: [
            SourceEntry(name: "Wikipedia", use: "Short descriptions on place pages. The text is shown with attribution and a link to the article next to it, and is only shortened at a sentence.",
                        licence: "CC BY-SA 4.0",
                        summary: "Free to reuse with credit and a link; changes must be shared alike.",
                        link: URL(string: "https://creativecommons.org/licenses/by-sa/4.0/"))]),
        SourceSection(title: "National parks", entries: [
            SourceEntry(name: "National Park Service", use: "NPS Data API: facts about US national park units.",
                        licence: "US public domain",
                        summary: "US government work, in the public domain.",
                        link: URL(string: "https://www.nps.gov/subjects/developer/get-started.htm"))]),
        SourceSection(title: "Airports", entries: [
            SourceEntry(name: "OurAirports", use: "Identifies airports only (codes, coordinates, type).",
                        licence: "Public domain",
                        summary: "Public domain: free to use.",
                        link: URL(string: "https://ourairports.com/data/"))]),
        SourceSection(title: "Travel stories", entries: [
            SourceEntry(name: "Every Mile Story", use: "Travel blog Everymilestory.com. A place page can link to its story about the place; it opens inside the app (a system Safari sheet) and the link carries ref=roampass and the place id.",
                        licence: "The author's own; linked, not copied",
                        link: URL(string: "https://everymilestory.com"), linkTitle: "Blog")]),
        SourceSection(title: "Map outlines", entries: [
            SourceEntry(name: "Natural Earth", use: "Country, continent, state and province outlines on collection medals. We simplified the shapes ourselves.",
                        licence: "Public domain",
                        summary: "Public domain: free to use.",
                        link: URL(string: "https://www.naturalearthdata.com/about/"))]),
        SourceSection(title: "Popularity", entries: [
            SourceEntry(name: "Wikimedia pageviews", use: "Used offline to compute our own ratings. The raw counts are not included in the app.",
                        licence: "CC0 1.0",
                        summary: "No rights reserved: free to use and redistribute.",
                        link: URL(string: "https://dumps.wikimedia.org/other/pageviews/readme.html"))]),
        SourceSection(title: "Map", entries: [
            SourceEntry(name: "Apple MapKit", use: "The system loads the map tiles; our code makes no network requests. Location is used only when you tap the locate button, and stays on your device.",
                        licence: "Apple",
                        summary: "Map tiles are loaded by Apple; no data from your device leaves through our code.")]),
        SourceSection(title: "Artwork", entries: [
            SourceEntry(name: "Place, travel and tip illustrations", use: "Original illustrations created for Roampass with AI image tools, commissioned by the owner. No logos, no copies of existing posters or stickers. OpenAI's Terms of Use say: \"you (a) retain your ownership rights in Input and (b) own the Output\". OpenAI also assigns us whatever rights it has in the output, and says output may not be unique, so other users may receive similar results. Whether AI-generated images get copyright protection of their own depends on the law of each country. This is not legal advice.",
                        licence: "Output rights under OpenAI's terms (checked 2026-12-15)",
                        link: URL(string: "https://openai.com/policies/terms-of-use/"), linkTitle: "OpenAI Terms of Use"),
            SourceEntry(name: "Stamps, medals and icons", use: "Drawn by us in code. System symbols are SF Symbols from Apple.",
                        licence: "Ours; SF Symbols under Apple's terms")]),
        SourceSection(title: "Highlighted places and ratings", entries: [
            SourceEntry(name: "Our own selection", use: "Which places are highlighted and how they are rated is chosen by us from public data, with help from AI.",
                        licence: "Ours")]),
        SourceSection(title: "Fonts", entries: [
            SourceEntry(name: "System fonts", use: "Roampass uses the fonts that come with iOS.", licence: "Apple")]),
    ]
}

/// Settings > Sources and licenses: one card per source group, the title above the card (the shared `SectionCard`).
struct SourcesView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
                ForEach(SourcesContent.sections) { section in
                    SectionCard(title: section.title) {
                        ForEach(Array(section.entries.enumerated()), id: \.element.id) { index, entry in
                            if index > 0 { Divider() }
                            VStack(alignment: .leading, spacing: 4) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(entry.name).font(.body.weight(.semibold)).foregroundStyle(Theme.ink)
                                    Text(entry.use).font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                                    Text("Licence: \(entry.licence)").font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                                    if let summary = entry.summary {
                                        Text("Summary: \(summary)").font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                                    }
                                }
                                .accessibilityElement(children: .combine)
                                if let url = entry.link {
                                    Link(entry.linkTitle, destination: url).font(Theme.rounded(.footnote))
                                        .accessibilityLabel("\(entry.linkTitle), \(entry.name)")
                                        .accessibilityHint("Opens in your browser")
                                }
                            }
                        }
                    }
                }
                // The version and the About text live in Settings; this one statement exists only here, so it stays as a closing line.
                Text("No third-party code, no analytics, no accounts, no ads.")
                    .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .screenContentPadding()
        }
        .background(Theme.canvas)
        .navigationTitle("Sources and licenses")
        .navigationBarTitleDisplayMode(.inline)
    }
}
