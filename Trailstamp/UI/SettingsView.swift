import SwiftUI

struct SettingsView: View {
    let catalog: Catalog
    @Environment(AppSettings.self) private var settings

    private var iCloudSignedIn: Bool { FileManager.default.ubiquityIdentityToken != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section { ScopeSwitcher(catalog: catalog) }.listRowBackground(Theme.surface)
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
                }.listRowBackground(Theme.surface)
                Section("Data") {
                    NavigationLink("Other visits") { OtherVisitsView(catalog: catalog) }
                }.listRowBackground(Theme.surface)
                Section("Trailstamp Pro") {
                    NavigationLink("What is coming") { ProPreviewView() }
                }.listRowBackground(Theme.surface)
                Section("About") {
                    LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                    Text("A passport for parks, protected areas and landmarks. All stamps and stickers are drawn by us. Place data comes from open sources and is bundled in the app. Your visits stay on your device and in your own iCloud.")
                        .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                }.listRowBackground(Theme.surface)
            }
            .listRowBackground(Theme.surface)
            .scrollContentBackground(.hidden)
            .background(Theme.canvas)
            .navigationTitle("Settings")
        }
    }
}
