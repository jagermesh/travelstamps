#if DEBUG
import Foundation
import SwiftData

/// Debug-only sample data for reproducible screenshots on a fresh simulator. Runs only when the app is launched with
/// `-RoampassDemo YES` AND the visit store is empty (existing visits are never touched). In a demo run the iCloud key-value
/// mirror is off (`KeyValueMirror`): the demo settings and the demo tip stay on the device and never reach a real account.
/// The demo visits go into the normal visit store, which CloudKit syncs when the device has an iCloud account: use a
/// simulator or device without one. Not compiled into Release.
enum DemoData {
    static var isRequested: Bool { UserDefaults.standard.bool(forKey: "RoampassDemo") }

    /// (catalog id, name for reference, days fraction of the current year elapsed, or days ago when `earlier`, checked in).
    private struct Seed { let id: String; let name: String; let when: When; var checkedIn = false }
    private enum When { case thisYear(Double), daysAgo(Int), recent(Int), undated }

    private static let seeds: [Seed] = [
        Seed(id: "wd:Q44440", name: "Golden Gate Bridge", when: .thisYear(0.97), checkedIn: true),
        Seed(id: "wd:Q9202", name: "Statue of Liberty", when: .thisYear(0.90)),
        Seed(id: "wd:Q180402", name: "Yosemite National Park", when: .thisYear(0.80), checkedIn: true),
        Seed(id: "wd:Q41858", name: "Banff National Park", when: .thisYear(0.72), checkedIn: true),
        Seed(id: "wd:Q34221", name: "Niagara Falls", when: .thisYear(0.66)),
        Seed(id: "wd:Q243", name: "Eiffel Tower", when: .thisYear(0.58), checkedIn: true),
        Seed(id: "wd:Q41225", name: "Big Ben", when: .thisYear(0.50)),
        Seed(id: "wd:Q10285", name: "Colosseum", when: .thisYear(0.42)),
        Seed(id: "wd:Q48435", name: "Sagrada Família", when: .thisYear(0.33)),
        Seed(id: "wd:Q45178", name: "Sydney Opera House", when: .thisYear(0.24), checkedIn: true),
        Seed(id: "wd:Q39231", name: "Mount Fuji", when: .thisYear(0.14)),
        Seed(id: "wd:Q9141", name: "Taj Mahal", when: .thisYear(0.05)),
        Seed(id: "wd:Q220289", name: "Grand Canyon National Park", when: .daysAgo(60 + 365 / 2), checkedIn: true),
        Seed(id: "wd:Q3331815", name: "Historic Sanctuary of Machu Picchu", when: .daysAgo(352)),
        Seed(id: "wd:Q83125", name: "Tower Bridge", when: .daysAgo(365)),
        Seed(id: "wd:Q125006", name: "Brooklyn Bridge", when: .daysAgo(385)),
        Seed(id: "wd:Q79961", name: "Christ the Redeemer", when: .daysAgo(410)),
        Seed(id: "wd:Q213360", name: "Table Mountain", when: .undated),
        Seed(id: "wd:Q274131", name: "Everglades National Park", when: .recent(5)),
        Seed(id: "wd:Q219562", name: "Bryce Canyon National Park", when: .recent(58), checkedIn: true),
        Seed(id: "wd:Q351", name: "Yellowstone National Park", when: .recent(111)),
        Seed(id: "wd:Q289466", name: "Dinosaur Provincial Park", when: .recent(164)),
        Seed(id: "wd:Q787425", name: "Papahānaumokuākea Marine National Monument", when: .recent(217)),
        Seed(id: "wd:Q7343", name: "Great Barrier Reef", when: .recent(270)),
        Seed(id: "wd:Q237", name: "Vatican City", when: .recent(323)),
        Seed(id: "wd:Q43473", name: "Angkor Wat", when: .recent(376)),
        Seed(id: "wd:Q2946", name: "Palace of Versailles", when: .recent(29)),
        Seed(id: "wd:Q47476", name: "Alhambra", when: .recent(82)),
        Seed(id: "wd:Q4152", name: "Neuschwanstein Castle", when: .recent(135)),
        Seed(id: "wd:Q7296", name: "Mount Kilimanjaro", when: .recent(188)),
        Seed(id: "wd:Q583", name: "Mont Blanc", when: .recent(241)),
        Seed(id: "wd:Q86486", name: "Great Blue Hole", when: .recent(294)),
        Seed(id: "wd:Q620472", name: "HMS Royal Oak", when: .recent(347)),
        Seed(id: "wd:Q44889", name: "Son Doong Cave", when: .recent(400)),
        Seed(id: "wd:Q184427", name: "Ajanta Caves", when: .recent(53)),
        Seed(id: "wd:Q133575", name: "Cave of Altamira", when: .recent(106)),
        Seed(id: "wd:Q60", name: "New York City", when: .recent(159)),
        Seed(id: "wd:Q84", name: "London", when: .recent(212)),
        Seed(id: "wd:Q1490", name: "Tokyo", when: .recent(265)),
        Seed(id: "wd:Q202730", name: "Copacabana", when: .recent(318)),
        Seed(id: "wd:Q468540", name: "Ipanema District", when: .recent(371)),
        Seed(id: "wd:Q464257", name: "Omaha Beach", when: .recent(24)),
        Seed(id: "wd:Q83236", name: "Chamonix-Mont-Blanc", when: .recent(77)),
        Seed(id: "wd:Q205842", name: "Aspen", when: .recent(130)),
        Seed(id: "wd:Q68097", name: "Davos", when: .recent(183)),
        Seed(id: "wd:Q2981", name: "Notre-Dame de Paris", when: .recent(236)),
        Seed(id: "wd:Q8691", name: "London Heathrow Airport", when: .recent(289)),
        Seed(id: "wd:Q32159", name: "Singapore Changi Airport", when: .recent(342)),
        Seed(id: "wd:Q8685", name: "John F. Kennedy International Airport", when: .recent(395)),
        Seed(id: "wd:Q181185", name: "Disneyland", when: .recent(48), checkedIn: true),
        Seed(id: "wd:Q843997", name: "Tokyo Disneyland", when: .recent(101)),
        Seed(id: "wd:Q206521", name: "Disneyland Paris", when: .recent(154)),
        Seed(id: "wd:Q188617", name: "Kew Gardens", when: .recent(207)),
        Seed(id: "wd:Q739792", name: "Bronx Zoo", when: .recent(260)),
        Seed(id: "wd:Q3046409", name: "Singapore Botanic Gardens", when: .recent(313)),
        Seed(id: "wd:Q546122", name: "Eddystone Lighthouse", when: .recent(366)),
        Seed(id: "wd:Q776666", name: "Lighthouse of Genoa", when: .recent(19)),
        Seed(id: "wd:Q454681", name: "Lighthouse Westerheversand", when: .recent(72)),
    ]

    /// Seeds the demo visits and the home country once. Unknown ids are skipped.
    @MainActor
    static func seedIfRequested(store: VisitStore, settings: AppSettings, tips: TipLedger, catalog: Catalog) {
        guard isRequested, store.visitedPlaceIDs().isEmpty else { return }
        let cal = Calendar.current
        let now = Date()
        let elapsedDays = Double(max(1, (cal.ordinality(of: .day, in: .year, for: now) ?? 2) - 1))
        func noon(daysAgo: Int) -> Date {
            let day = cal.date(byAdding: .day, value: -daysAgo, to: now) ?? now
            return cal.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day
        }
        settings.setHomeCountry("US")
        // Every category switched on and the scope worldwide, so all rings and lists show the demo places.
        for group in PlaceGroup.allCases { settings.setGroup(group, enabled: true) }
        settings.setScope(.worldwide, catalog: catalog)
        for (index, seed) in seeds.enumerated() where catalog.place(id: seed.id) != nil {
            let date: Date?
            switch seed.when {
            case .thisYear(let fraction): date = noon(daysAgo: Int(elapsedDays * (1 - fraction)))
            case .daysAgo(let days): date = noon(daysAgo: max(days, Int(elapsedDays) + 1))
            case .recent(let days): date = noon(daysAgo: days)
            case .undated: date = nil
            }
            let stamp = date ?? now
            let visit = Visit(id: UUID(), placeID: seed.id, visitedAt: date, note: "", inscription: "", stampSeed: 1000 + index * 37,
                              createdAt: stamp, updatedAt: stamp,
                              checkedInAt: seed.checkedIn ? date.map { $0.addingTimeInterval(3600) } : nil)
            store.context.insert(VisitEntity(visit: visit))
        }
        try? store.context.save()
        // One tip within the last month, so the Activity row and the filled heart can be shown.
        tips.add(TipRecord(id: "demo-tip-1", date: noon(daysAgo: 9), tierID: "com.jagermesh.roampass.tip.large"))
    }
}
#endif
