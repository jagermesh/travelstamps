import SwiftUI

/// Optional, bundled details for one place. Every card appears only when its data exists;
/// with no details at all the view renders nothing.
struct PlaceDetailsSection: View {
    /// The parent interleaves its own cards (visit, location) with these pieces.
    enum Piece: CaseIterable { case about, facts, films, contact, sources }

    let piece: Piece
    let place: Place
    let details: PlaceDetails?
    let accent: Color
    /// Primary country name for the "Search on Google" link (nil omits it from the query).
    var searchCountry: String? = nil

    @State private var expanded = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private static let summaryLimit = 600

    var body: some View {
        // The website action (official site, else a web search) shows with or without bundled details.
        if piece == .contact {
            contactSection(details)
        } else if let details, details.hasContent {
            switch piece {
            case .about:
                if let text = fullSummary(details) { aboutCard(details, full: text) }
            case .facts:
                let facts = factRows(details)
                let hours = details.hours ?? [], fees = details.fees ?? []
                if !facts.isEmpty || !hours.isEmpty || !fees.isEmpty {
                    VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
                        if !facts.isEmpty { factsCard(facts) }
                        if !hours.isEmpty { hoursCard(hours) }
                        if !fees.isEmpty { feesCard(fees) }
                    }
                }
            case .films:
                if let films = details.filmTitles?.filter({ clean($0.title) != nil }), !films.isEmpty { filmsCard(Array(films.prefix(6))) }
            case .contact:
                EmptyView()
            case .sources:
                sourcesCard(details)
            }
        }
    }

    // MARK: Data helpers

    private func clean(_ s: String?) -> String? {
        guard let t = s?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return nil }
        return t
    }

    private func fullSummary(_ d: PlaceDetails) -> String? { clean(d.summary) }

    private var measurementUnit: MeasurementSystem {
        Locale.current.measurementSystem == .metric ? .metric : .imperial
    }

    /// Address, phone and email are shown in the Contact card instead.
    private func factRows(_ d: PlaceDetails) -> [Fact] {
        let contact: Set<String> = ["Address", "Phone", "Email"]
        return d.facts(unit: measurementUnit, locale: .current).filter { !contact.contains($0.label) }
    }

    private func hasContact(_ d: PlaceDetails) -> Bool {
        clean(d.website) != nil || clean(d.phone) != nil || clean(d.email) != nil || clean(d.address) != nil
    }

    /// Place name and primary country only; the app opens it in the browser and makes no request itself.
    private var googleSearchURL: URL? {
        var parts = URLComponents(string: "https://www.google.com/search")
        let query = [place.name, searchCountry].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }.joined(separator: " ")
        parts?.queryItems = [URLQueryItem(name: "q", value: query)]
        return parts?.url
    }

    private func url(_ s: String?) -> URL? { clean(s).flatMap { URL(string: $0) } }

    private func telURL(_ phone: String) -> URL? {
        let allowed = Set("+0123456789")
        let digits = String(phone.filter { allowed.contains($0) })
        return digits.isEmpty ? nil : URL(string: "tel:\(digits)")
    }

    private var mapsURL: URL? {
        var c = URLComponents(string: "https://maps.apple.com/")
        c?.queryItems = [URLQueryItem(name: "ll", value: "\(place.latitude),\(place.longitude)"),
                         URLQueryItem(name: "q", value: place.name)]
        return c?.url
    }

    // MARK: Cards

    private func card<Content: View>(_ title: String, @ViewBuilder _ content: () -> Content) -> some View {
        SectionCard(title: title) { content() }
    }

    private func aboutCard(_ d: PlaceDetails, full: String) -> some View {
        let short = d.summaryForDisplay(maxCharacters: Self.summaryLimit) ?? full
        let canExpand = short != full
        return card("About") {
            Text(expanded || !canExpand ? full : short)
                .font(Theme.rounded(.body)).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if canExpand {
                Button(expanded ? "Show less" : "Read more") {
                    withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) { expanded.toggle() }
                }
                .font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(accent)
                .accessibilityHint(expanded ? "Collapses the description" : "Shows the full description")
            }
            if d.requiredAttributions().contains(where: { $0.name.localizedCaseInsensitiveContains("wikipedia") }) {
                wikipediaLine(d)
            }
        }
    }

    @ViewBuilder private func wikipediaLine(_ d: PlaceDetails) -> some View {
        let attribution = d.requiredAttributions().first { $0.name.localizedCaseInsensitiveContains("wikipedia") }
        let link = url(d.wikipediaURL) ?? url(attribution?.url)
        if let link {
            Link(destination: link) {
                Label("Text from Wikipedia, CC BY-SA 4.0", systemImage: "link")
                    .font(Theme.rounded(.caption)).foregroundStyle(Theme.slate)
            }
            .accessibilityHint("Opens the Wikipedia article")
        } else {
            Text("Text from Wikipedia, CC BY-SA 4.0").font(Theme.rounded(.caption)).foregroundStyle(Theme.slate)
        }
    }

    private func factsCard(_ facts: [Fact]) -> some View {
        card("Facts") {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(facts, id: \.label) { fact in
                    ViewThatFits(in: .horizontal) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(fact.label).foregroundStyle(Theme.slate)
                            Spacer(minLength: 12)
                            Text(fact.value).foregroundStyle(Theme.ink).multilineTextAlignment(.trailing)
                        }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(fact.label).foregroundStyle(Theme.slate)
                            Text(fact.value).foregroundStyle(Theme.ink)
                        }
                    }
                    .font(Theme.rounded(.subheadline))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(fact.label): \(fact.value)")
                }
            }
        }
    }

    private func hoursCard(_ hours: [DetailEntry]) -> some View {
        card("Hours") {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(hours.enumerated()), id: \.offset) { _, entry in
                    VStack(alignment: .leading, spacing: 2) {
                        if let t = clean(entry.title) {
                            Text(t).font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(Theme.ink)
                        }
                        if let x = clean(entry.text) {
                            Text(x).font(Theme.rounded(.subheadline)).foregroundStyle(Theme.slate)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    /// Titles as plain text; a title with an IMDb id also gets an "IMDb" link that opens in the browser.
    private func filmsCard(_ films: [FilmTitle]) -> some View {
        card("Film locations") {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(films.enumerated()), id: \.offset) { _, film in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(FilmLabel.text(title: clean(film.title) ?? "", year: film.year)).font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(Theme.ink)
                        Spacer(minLength: 12)
                        if let link = film.imdbURL {
                            Link("IMDb", destination: link)
                                .font(Theme.rounded(.footnote, weight: .semibold)).foregroundStyle(accent)
                                .accessibilityLabel("\(film.title) on IMDb")
                        }
                    }
                }
            }
        }
    }

    private func feesCard(_ fees: [FeeEntry]) -> some View {
        card("Fees") {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Array(fees.enumerated()), id: \.offset) { _, fee in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(alignment: .firstTextBaseline) {
                            if let t = clean(fee.title) {
                                Text(t).font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(Theme.ink)
                            }
                            Spacer(minLength: 12)
                            if let c = clean(fee.cost) {
                                Text(c).font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(accent)
                            }
                        }
                        if let x = clean(fee.text) {
                            Text(x).font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    /// One full-width website button (no card around it), then the other contact rows in their card when there are any.
    @ViewBuilder private func contactSection(_ d: PlaceDetails?) -> some View {
        let site = url(d?.website)
        let search = googleSearchURL
        let others = hasOtherContact(d)
        if site != nil || search != nil || others {
            VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
                let buttons = webButtons(site: site, search: search)
                // Side by side (equal widths and heights, one-line labels) when both fit; otherwise one under the other at full width.
                // The labels never wrap: `ViewThatFits` takes the first layout whose one-line ideal width fits.
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .top, spacing: PlaceActionMetrics.spacing) { buttons }.fixedSize(horizontal: false, vertical: true)
                    VStack(spacing: PlaceActionMetrics.spacing) { buttons }
                }
                if others, let d { contactCard(d) }
            }
        }
    }

    @ViewBuilder private func webButtons(site: URL?, search: URL?) -> some View {
        if let site {
            websiteButton(site, title: "Official website", symbol: "globe",
                          label: "Open official website of \(place.name)", hint: "Opens in your browser")
        }
        if let search {
            websiteButton(search, title: "Google search", symbol: "magnifyingglass",
                          label: "Search for \(place.name) on Google", hint: "Opens in your browser")
        }
    }

    private func websiteButton(_ destination: URL, title: String, symbol: String, label: String, hint: String) -> some View {
        Link(destination: destination) {
            Label(title, systemImage: symbol).lineLimit(1).minimumScaleFactor(0.85).placeAction(.secondary).frame(maxHeight: .infinity)
        }
        .accessibilityLabel(label)
        .accessibilityHint(hint)
    }

    private func hasOtherContact(_ d: PlaceDetails?) -> Bool {
        guard let d else { return false }
        return clean(d.phone) != nil || clean(d.email) != nil || clean(d.address) != nil
    }

    private func contactCard(_ d: PlaceDetails) -> some View {
        card("Contact") {
            VStack(alignment: .leading, spacing: 12) {
                if let phone = clean(d.phone), let tel = telURL(phone) {
                    Link(destination: tel) { Label(phone, systemImage: "phone") }
                        .font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(accent)
                        .accessibilityLabel("Call \(phone)")
                }
                if let email = clean(d.email), let mail = URL(string: "mailto:\(email)") {
                    Link(destination: mail) { Label(email, systemImage: "envelope") }
                        .font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(accent)
                        .accessibilityLabel("Email \(email)")
                }
                if let address = clean(d.address) {
                    VStack(alignment: .leading, spacing: 6) {
                        Label(address, systemImage: "mappin.and.ellipse")
                            .font(Theme.rounded(.subheadline)).foregroundStyle(Theme.ink)
                            .accessibilityLabel("Address: \(address)")
                        if let maps = mapsURL {
                            Link(destination: maps) { Label("Open in Maps", systemImage: "map") }
                                .font(Theme.rounded(.subheadline, weight: .semibold)).foregroundStyle(accent)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private func sourcesCard(_ d: PlaceDetails) -> some View {
        let sources = d.requiredAttributions()
        if !sources.isEmpty {
            // Each row keeps a 44 pt tap target (min height). The air that target adds above the first and below the last text line is
            // pulled back out of the card's own padding, so the card looks like the others (same top and bottom space as Facts / About).
            let line = UIFont.preferredFont(forTextStyle: .footnote).lineHeight
            // Only up to the default-and-larger sizes where a source name still fits one line; beyond that a wrapped row would lose its air.
            let trim = dynamicTypeSize <= .large ? max(0, (44 - line) / 2) : 0
            card("Sources") {
                // Rows are 44 pt tall links already: no extra spacing between them.
                VStack(alignment: .leading, spacing: 0) {
                ForEach(sources, id: \.self) { s in
                    if let link = URL(string: s.url) {
                        Link(destination: link) {
                            HStack(alignment: .firstTextBaseline) {
                                Text("\(s.name), \(s.license)").font(.footnote)
                                    .foregroundStyle(Theme.ink).multilineTextAlignment(.leading)
                                Spacer(minLength: 8)
                                Image(systemName: "arrow.up.right").font(.caption.weight(.semibold)).foregroundStyle(accent)
                                    .accessibilityHidden(true)
                            }
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .accessibilityLabel("Source: \(s.name), \(s.license)")
                    } else {
                        Text("\(s.name), \(s.license)").font(.footnote).foregroundStyle(Theme.ink)
                    }
                }
                }
                .padding(.vertical, -trim)
            }
        }
    }
}

#if DEBUG
private enum DetailsPreviewFixture {
    static let place = Place(id: "wd:Q85", name: "Preview Park", countryCodes: ["US"], kind: .national,
                             subtype: "national_park", biome: .mountain, latitude: 44.6, longitude: -110.5)
    static let wiki = Attribution(name: "Wikipedia", license: "CC BY-SA 4.0", url: "https://en.wikipedia.org/wiki/Preview")
    static let nps = Attribution(name: "National Park Service", license: "Public domain", url: "https://www.nps.gov/")
    static let full = PlaceDetails(
        summary: String(repeating: "Preview Park is a sample protected area with long ridges and quiet valleys. ", count: 12),
        shortDescription: "Sample park", inceptionYear: 1872, website: "https://www.nps.gov/",
        wikipediaURL: "https://en.wikipedia.org/wiki/Preview", areaSquareKm: 8983, elevationMeters: 2805,
        managedBy: "National Park Service", annualVisitors: 4_860_000, unescoYear: 1978,
        phone: "+1 307 344 7381", email: "info@example.org", address: "1 Main Street, Sampletown",
        hours: [DetailEntry(title: "Summer", text: "Open 24 hours"), DetailEntry(title: "Visitor center", text: "8:00 to 17:00")],
        fees: [FeeEntry(title: "Private vehicle", cost: "$35", text: "Valid for seven days")],
        sources: [wiki, nps])
    static let sparse = PlaceDetails(inceptionYear: 1900, sources: [nps])
}

#Preview("Full") {
    ScrollView { VStack(spacing: 18) { ForEach(PlaceDetailsSection.Piece.allCases, id: \.self) { PlaceDetailsSection(piece: $0, place: DetailsPreviewFixture.place, details: DetailsPreviewFixture.full, accent: Theme.groupNational) } }.padding() }
        .background(Theme.canvas)
}

#Preview("Sparse, dark") {
    ScrollView { VStack(spacing: 18) { ForEach(PlaceDetailsSection.Piece.allCases, id: \.self) { PlaceDetailsSection(piece: $0, place: DetailsPreviewFixture.place, details: DetailsPreviewFixture.sparse, accent: Theme.groupNational) } }.padding() }
        .background(Theme.canvas).preferredColorScheme(.dark)
}
#endif
