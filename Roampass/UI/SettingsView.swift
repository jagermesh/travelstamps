import SwiftUI

struct SettingsView: View {
    let catalog: Catalog
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @Environment(AppRouter.self) private var router
    @Environment(TipLedger.self) private var tipLedger

    private var iCloudSignedIn: Bool { FileManager.default.ubiquityIdentityToken != nil }

    /// All groups, alphabetical by display title (the stored and enum order are unchanged).
    private var sortedGroups: [PlaceGroup] {
        PlaceGroup.allCases.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
            Form {
                Section {
                    NavigationLink { TipJarView() } label: {
                        // Outline in the accent colour until the first tip; a filled violet heart for good afterwards.
                        Label {
                            Text("Support Roampass")
                        } icon: {
                            Image(systemName: tipLedger.isSupporter ? "heart.fill" : "heart")
                                .foregroundStyle(tipLedger.isSupporter ? Theme.violet : Theme.accent)
                        }
                    }
                    if tipLedger.isSupporter {
                        Text("Thank you for your support. It means a lot.")
                            .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                    }
                }.listRowBackground(Theme.surface)
                Section("Home country") {
                    Picker("Home country", selection: Binding(
                        get: { settings.homeCountry(in: catalog) },
                        set: { settings.setHomeCountry($0) })) {
                        ForEach(catalog.countries.sorted { $0.name < $1.name }, id: \.countryCode) { c in
                            Text("\(Flag.emoji(c.countryCode)) \(c.name)").tag(c.countryCode)
                        }
                    }
                }.listRowBackground(Theme.surface)
                Section {
                    ForEach(sortedGroups, id: \.self) { group in
                        Toggle(isOn: Binding(
                            get: { settings.enabledGroups.contains(group) },
                            set: { settings.setGroup(group, enabled: $0) })) {
                            HStack(spacing: 12) {
                                Image(systemName: group.symbol).foregroundStyle(Theme.color(for: group))
                                    .frame(width: 28).accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(group.title)
                                    if let note = group.footnote {
                                        Text(note)
                                            .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                                    }
                                }
                            }
                        }
                            .accessibilityLabel(group.title)
                            // The scroll target is the first row: a header cannot be aligned reliably under the bar.
                            .id(group == sortedGroups.first ? "interests" : group.rawValue)
                    }
                } header: { Text("Interests") } footer: { Text("Choose which places appear in your lists and on the map. Badges and progress always count everything you visit.") }
                .listRowBackground(Theme.surface)
#if REVIEW_TOOLS
                ReviewFlagsSettingsSection()
#endif
                Section("iCloud") {
                    switch settings.persistence {
                    case .cloudKit:
                        Text("iCloud sync is on. Visits sync across your devices.").font(Theme.rounded(.subheadline))
                    case .localDevice:
                        Label(iCloudSignedIn ? "iCloud sync could not start. Your visits are stored on this device only."
                                             : "iCloud is unavailable. Sign in to iCloud in Settings to sync visits. Until then they are stored on this device only.",
                              systemImage: "exclamationmark.icloud")
                            .font(Theme.rounded(.subheadline)).foregroundStyle(Theme.coralText)
                    case .memoryOnly:
                        PersistenceWarning(mode: .memoryOnly)
                    }
                    if settings.persistence != .cloudKit, let reason = settings.fallbackReason {
                        Text("Reason: \(reason)").font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                    }
                    Text("iCloud account: \(settings.accountStatus ?? "checking")")
                        .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                }.listRowBackground(Theme.surface)
                Section("Roampass Pro") {
                    NavigationLink("What is coming") { ProPreviewView() }
                }.listRowBackground(Theme.surface)
                Section("About") {
                    LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                    Text("A passport for parks, protected areas and landmarks. All stamps and stickers are drawn by us. Place data comes from open sources and is bundled in the app. Your visits stay on your device and in your own iCloud.")
                        .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                    Text("Roampass features original AI-generated travel illustrations created specifically for our collection. Roampass is an independent project and is not affiliated with the National Park Service.")
                        .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                    Text("Place data: Wikidata (CC0). Descriptions: Wikipedia (CC BY-SA 4.0), shown with attribution and a link.")
                        .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                }.listRowBackground(Theme.surface)
            }
            .scrollContentBackground(.hidden)
            .task { await settings.refreshAccountStatus() }
            .background(Theme.canvas)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
            .onAppear {
                guard router.settingsScrollsToInterests else { return }
                router.settingsScrollsToInterests = false
                // Wait one layout pass so the section positions are known; the y anchor leaves room for the header above the first row.
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(250))
                    proxy.scrollTo("interests", anchor: UnitPoint(x: 0.5, y: 0.17))
                }
            }
            }
        }
    }
}
