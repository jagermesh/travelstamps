import SwiftUI

struct SettingsView: View {
    let catalog: Catalog
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    private var iCloudSignedIn: Bool { FileManager.default.ubiquityIdentityToken != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section("Home country") {
                    Picker("Home country", selection: Binding(
                        get: { settings.homeCountry(in: catalog) },
                        set: { settings.setHomeCountry($0) })) {
                        ForEach(catalog.countries.sorted { $0.name < $1.name }, id: \.countryCode) { c in
                            Text("\(Flag.emoji(c.countryCode)) \(c.name)").tag(c.countryCode)
                        }
                    }
                }.listRowBackground(Theme.surface)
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
            .listRowBackground(Theme.surface)
            .scrollContentBackground(.hidden)
            .task { await settings.refreshAccountStatus() }
            .background(Theme.canvas)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
