import SwiftUI
import SwiftData

/// "850 m", "3.2 km", "42 km".
func checkInDistanceText(_ meters: Double) -> String {
    if meters < 1000 { return "\(Int((meters / 10).rounded()) * 10) m" }
    let km = meters / 1000
    return km < 10 ? String(format: "%.1f km", km) : "\(Int(km.rounded())) km"
}

/// Explore's "Check in here": one fix, then the places that position is at (tap = check in), or the nearest places and
/// a way to suggest the missing one. The position never leaves the device, except in the mail the user chooses to send.
struct CheckInSheet: View {
    let catalog: Catalog
    @Environment(CheckInService.self) private var service
    @Environment(VisitStore.self) private var store
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Query private var entities: [VisitEntity]
    @State private var phase: Phase = .locating
    @State private var moment = MarkMoment()

    private enum Phase {
        case locating
        case failed(CheckInFailure)
        case matches(GeoPosition, [CheckInMatch])
        case nothing(GeoPosition, [NearbyPlace])
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) { content }
                    .padding(.horizontal, 18).padding(.vertical, 12)
            }
            .background(Theme.canvas)
            .navigationTitle("Check in here").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
            .hostedMilestoneBanners(moment)
        }
        .task { await locate() }
        .onChange(of: router.dismissPresentationsTick) { _, _ in dismiss() }
        .onDisappear { moment.cancel() }
    }

    @ViewBuilder private var content: some View {
        switch phase {
        case .locating:
            VStack(spacing: 12) {
                ProgressView()
                Text("Finding your position…").font(Theme.rounded(.subheadline)).foregroundStyle(Theme.slate)
            }
            .frame(maxWidth: .infinity).padding(.vertical, 60)
            .accessibilityElement(children: .combine)
        case .failed(let failure):
            VStack(spacing: 14) {
                EmptyStateView(title: "No position", message: failure.message, systemImage: "location.slash")
                if failure == .denied {
                    Button("Open Settings") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }.buttonStyle(.borderedProminent).tint(Theme.buttonBlue)
                } else {
                    Button("Try Again") { Task { await locate() } }.buttonStyle(.borderedProminent).tint(Theme.buttonBlue)
                }
            }
            .frame(maxWidth: .infinity)
        case .matches(_, let found):
            Text("You are at").font(Theme.rounded(.subheadline, weight: .bold)).foregroundStyle(Theme.slate)
                .accessibilityAddTraits(.isHeader)
            let visits = resolvedVisits(entities, catalog: catalog)
            ForEach(found.prefix(12), id: \.place.id) { match in matchCard(match, visit: visits[match.place.id]) }
            Text("Tap a place to check in. Your position is used on this device only and is not stored.")
                .font(.footnote).foregroundStyle(Theme.slate)
        case .nothing(let position, let near):
            nothingHere(position: position, near: near)
        }
    }

    /// A card of the places the position is at: tap = check in. The top-right chip is the same Mark / Visited chip as on the
    /// other place cards; a "Checked in" marker stays on the left once the visit carries a check-in.
    private func matchCard(_ match: CheckInMatch, visit: Visit?) -> some View {
        let place = match.place
        let done = visit?.checkedInAt != nil
        let home = settings.homeCountry(in: catalog)
        return Button { checkIn(place) } label: {
            VStack(alignment: .leading, spacing: 6) {
                PlateText(place: place, subtitle: place.locationLine(in: catalog, home: home))
            }
            .frame(maxWidth: .infinity, minHeight: 100, alignment: .bottomLeading)
            .padding(14)
            .background { PlateBackground(place: place) }
            .clipShape(RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(done ? "\(place.name), checked in" : "Check in at \(place.name)")
        .overlay(alignment: .topTrailing) {
            VisitChip(placeName: place.name, visited: visit != nil, checkedIn: done, onMark: { checkIn(place) }, onRemove: { store.unmark(placeID: place.id) })
                .id(place.id)
        }
    }

    private func nothingHere(position: GeoPosition, near: [NearbyPlace]) -> some View {
        VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
            EmptyStateView(title: "Nothing from Roampass is here yet",
                           message: near.isEmpty ? "No places within 30 km." : nil, systemImage: "mappin.slash")
            if !near.isEmpty {
                Text("Nearest places").font(Theme.rounded(.subheadline, weight: .bold)).foregroundStyle(Theme.slate)
                    .accessibilityAddTraits(.isHeader)
                ForEach(near, id: \.place.id) { n in
                    NavigationLink(value: n.place) {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(n.place.name).font(Theme.rounded(.headline, weight: .semibold)).foregroundStyle(Theme.ink)
                                    .multilineTextAlignment(.leading)
                                Text(n.place.typeLabel).font(.footnote).foregroundStyle(Theme.slate)
                            }
                            Spacer(minLength: 8)
                            Text(checkInDistanceText(n.distance)).font(.subheadline.monospacedDigit()).foregroundStyle(Theme.slate)
                            Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.slate)
                                .accessibilityHidden(true)
                        }
                        .padding(14).frame(minHeight: 44)
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: ScreenMetrics.cardRadius, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(n.place.name), \(checkInDistanceText(n.distance)) away")
                }
            }
            Button {
                openURL(SuggestPlaceMail.url(position: position))
            } label: {
                Label("Suggest a missing place", systemImage: "envelope").placeAction(.primary)
            }
            .accessibilityHint("Opens a mail you can edit before sending")
            Text("Your position is added to this message only because you just checked in. You can edit the message before you send it.")
                .font(.footnote).foregroundStyle(Theme.slate)
        }
    }

    private func locate() async {
        phase = .locating
        switch await service.locateAndMatch(catalog: catalog) {
        case .failed(let failure): phase = .failed(failure)
        case .found(let position, let found):
            if found.isEmpty {
                let m = await service.matcher(catalog: catalog)
                phase = .nothing(position, m.nearby(to: position, within: 30_000, limit: 5))
            } else { phase = .matches(position, found) }
        }
    }

    private func checkIn(_ place: Place) {
        ListMarking.mark(place, catalog: catalog, home: settings.homeCountry(in: catalog), store: store, moment: moment, checkedIn: true)
    }
}
