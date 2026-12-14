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
    @State private var checkedIn: Set<String> = []

    private enum Phase {
        case locating
        case failed(CheckInFailure)
        case matches(GeoPosition, [CheckInMatch])
        case nothing(GeoPosition, [NearbyPlace])
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) { content }
                    .padding(.horizontal, 18).padding(.vertical, 12)
            }
            .background(Theme.canvas)
            .navigationTitle("Check in here").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .navigationDestination(for: Place.self) { PlaceDetailView(place: $0, catalog: catalog) }
            .overlay(alignment: .top) { MilestoneBanners(moment: moment) }
        }
        .task { await locate() }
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
                    }.buttonStyle(.borderedProminent)
                } else {
                    Button("Try Again") { Task { await locate() } }.buttonStyle(.borderedProminent)
                }
            }
            .frame(maxWidth: .infinity)
        case .matches(_, let found):
            Text("You are at").font(Theme.rounded(.subheadline, weight: .bold)).foregroundStyle(Theme.slate)
                .accessibilityAddTraits(.isHeader)
            ForEach(found.prefix(12), id: \.place.id) { match in matchCard(match) }
            Text("Tap a place to check in. Your position is used on this device only and is not stored.")
                .font(.footnote).foregroundStyle(Theme.slate)
        case .nothing(let position, let near):
            nothingHere(position: position, near: near)
        }
    }

    private func matchCard(_ match: CheckInMatch) -> some View {
        let place = match.place
        let done = checkedIn.contains(place.id)
        let visit = resolvedVisits(entities)[place.id]
        let home = settings.homeCountry(in: catalog)
        return Button { checkIn(place) } label: {
            PlateText(place: place, subtitle: done ? "Checked in" : (visit != nil ? "Visited \u{00B7} tap to confirm check-in"
                                                                    : place.locationLine(in: catalog, home: home)))
                .frame(maxWidth: .infinity, minHeight: 100, alignment: .bottomLeading)
                .padding(14)
                .background { PlateBackground(place: place) }
                .overlay(alignment: .topTrailing) {
                    Image(systemName: done ? "checkmark.circle.fill" : "location")
                        .font(.title3).foregroundStyle(done ? Theme.accent : Theme.ink)
                        .padding(12).accessibilityHidden(true)
                }
                .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(done ? "\(place.name), checked in" : "Check in at \(place.name)")
    }

    private func nothingHere(position: GeoPosition, near: [NearbyPlace]) -> some View {
        VStack(alignment: .leading, spacing: 14) {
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
                        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(n.place.name), \(checkInDistanceText(n.distance)) away")
                }
            }
            Button {
                openURL(SuggestPlaceMail.url(position: position))
            } label: {
                Label("Suggest this place", systemImage: "envelope")
                    .font(Theme.rounded(.headline, weight: .bold)).foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Theme.actionFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .accessibilityHint("Opens a mail you can edit before sending")
            Text("Your position is added to the mail only because you just checked in. It is your mail to edit before you send it.")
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
        let visited = Set(resolvedVisits(entities).keys)
        moment.mark(place, visitedBefore: visited, catalog: catalog, home: settings.homeCountry(in: catalog), store: store,
                    stamp: false, checkedIn: true, announceCheckIn: false)
        checkedIn.insert(place.id)
    }
}
