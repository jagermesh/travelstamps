import SwiftUI

/// The appearance choice, kept in this device's UserDefaults only (never iCloud). An unknown stored value means Auto.
enum AppearanceChoice: String, CaseIterable, Identifiable {
    case auto, light, dark
    static let storageKey = "appearance.v1"
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
    /// nil follows the system.
    var colorScheme: ColorScheme? {
        switch self {
        case .auto: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
    init(stored: String) { self = AppearanceChoice(rawValue: stored) ?? .auto }
}

/// Applies the stored appearance live. `preferredColorScheme` alone does not make an already presented sheet go back to the
/// system setting (nil does not re-evaluate there), so the choice is also set as the user interface style of every window of
/// the app (`.unspecified` for Auto), which every presentation inherits. Use it on the app root and on sheet roots.
struct AppearanceModifier: ViewModifier {
    @AppStorage(AppearanceChoice.storageKey) private var raw = AppearanceChoice.auto.rawValue

    func body(content: Content) -> some View {
        let choice = AppearanceChoice(stored: raw)
        content
            .preferredColorScheme(choice.colorScheme)
            .onChange(of: raw, initial: true) { _, new in Self.apply(AppearanceChoice(stored: new)) }
    }

    @MainActor private static func apply(_ choice: AppearanceChoice) {
        let style: UIUserInterfaceStyle = choice == .light ? .light : choice == .dark ? .dark : .unspecified
        for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
            for window in scene.windows { window.overrideUserInterfaceStyle = style }
        }
    }
}

extension View {
    func appearanceChoice() -> some View { modifier(AppearanceModifier()) }
}

struct SettingsView: View {
    @AppStorage(AppearanceChoice.storageKey) private var appearanceRaw = AppearanceChoice.auto.rawValue
    let catalog: Catalog
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(TipLedger.self) private var tipLedger

    private var iCloudSignedIn: Bool { FileManager.default.ubiquityIdentityToken != nil }

    /// All categories, alphabetical by display title (the stored and enum order are unchanged).
    private var sortedGroups: [Category] {
        Category.allCases.sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }

    /// The storage state: an icon and one headline, a divider, then one quiet paragraph.
    @ViewBuilder private var iCloudRows: some View {
        switch settings.persistence {
        case .cloudKit:
            Label { Text("Stored in iCloud").font(Theme.rounded(.headline, weight: .semibold)) } icon: {
                Image(systemName: "icloud").foregroundStyle(Theme.accent)
            }
            Divider()
            Text("Your visits sync to your other devices with the same Apple ID.")
                .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
        case .localDevice:
            Label { Text("iCloud is not available").font(Theme.rounded(.headline, weight: .semibold)) } icon: {
                Image(systemName: "icloud.slash").foregroundStyle(Theme.coralText)
            }
            Divider()
            Text(iCloudSignedIn ? "iCloud sync could not start. Your visits stay on this device for now."
                                : "Sign in to iCloud in the iPhone Settings to sync visits. Until then they stay on this device.")
                .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
        case .memoryOnly:
            PersistenceWarning(mode: .memoryOnly)
        }
    }

    private var versionString: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0" }

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: ScreenMetrics.sectionSpacing) {
                        // The thank-you line sits inside the row under the title (tight, like a list row subtitle).
                        SectionCard {
                            CardLinkRow { TipJarView() } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    // Outline in the accent colour until the first tip; a filled violet heart for good afterwards.
                                    Label {
                                        Text("Support Roampass")
                                    } icon: {
                                        Image(systemName: tipLedger.isSupporter ? "heart.fill" : "heart")
                                            .foregroundStyle(tipLedger.isSupporter ? Theme.violet : Theme.accent)
                                    }
                                    if tipLedger.isSupporter {
                                        Text("Thank you for your support. It means a lot.")
                                            .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                                            .multilineTextAlignment(.leading)
                                    }
                                }
                            }
                        }
                        SectionCard(title: "Appearance") {
                            Picker("Appearance", selection: Binding(
                                get: { AppearanceChoice(stored: appearanceRaw) },
                                set: { appearanceRaw = $0.rawValue })) {
                                ForEach(AppearanceChoice.allCases) { Text($0.title).tag($0) }
                            }
                            .pickerStyle(.segmented).labelsHidden()
                            .accessibilityLabel("Appearance")
                            .accessibilityHint("Auto follows the system setting")
                        }
                        SectionCard(title: "Badge style") { BadgeStylePicker() }
                        SectionCard(title: "Home country") {
                            // The section title says what it is; the row shows only the value (flag and country name).
                            Picker("Home country", selection: Binding(
                                get: { settings.homeCountry(in: catalog) },
                                set: { settings.setHomeCountry($0) })) {
                                ForEach(catalog.countries.sorted { $0.name < $1.name }, id: \.countryCode) { c in
                                    Text("\(Flag.emoji(c.countryCode)) \(c.name)").tag(c.countryCode)
                                }
                            }
                            .pickerStyle(.menu).labelsHidden()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityLabel("Home country")
                        }
                        SectionCard(title: "Categories") {
                            HStack {
                                Button("Select all") { settings.setCategories(Set(Category.allCases)) }
                                    .disabled(settings.enabledCategories == Set(Category.allCases))
                                    .accessibilityLabel("Select all categories")
                                Spacer()
                                Button("Reset to defaults") { settings.setCategories(AppSettings.defaultCategories) }
                                    .disabled(settings.enabledCategories == AppSettings.defaultCategories)
                                    .accessibilityLabel("Reset categories to defaults")
                            }
                            .buttonStyle(.borderless)
                            ForEach(sortedGroups, id: \.self) { group in
                                Toggle(isOn: Binding(
                                    get: { settings.enabledCategories.contains(group) },
                                    set: { settings.setCategory(group, enabled: $0) })) {
                                    HStack(spacing: 12) {
                                        SymbolIcon(group.symbol).foregroundStyle(Theme.color(for: group))
                                            .frame(width: 28).accessibilityHidden(true)
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(group.title)
                                            if let note = group.footnote {
                                                Text(note).font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                                            }
                                        }
                                    }
                                }
                                .accessibilityLabel(group.title)
                            }
                            Text("Choose which categories appear in your lists and on the map. Badges and progress always count everything you visit.")
                                .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                        }
                        .id("categories")
                        SectionCard(title: "iCloud") { iCloudRows }
                        SectionCard(title: "Roampass Pro") {
                            CardLinkRow { ProPreviewView() } label: { Text("About Roampass Pro") }
                        }
                        SectionCard {
                            Button { router.showsOnboarding = true } label: {
                                HStack {
                                    Text("Welcome tour")
                                    Spacer(minLength: 8)
                                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(Theme.slate).accessibilityHidden(true)
                                }
                                .cardRowHitArea()
                            }
                            .buttonStyle(.plain)
                        }
                        SectionCard(title: "About") {
                            LabeledContent("Version", value: versionString)
                            Text("A passport for parks, protected areas and landmarks. All stamps and stickers are drawn by us. Place data comes from open sources and is bundled in the app. Your visits stay on your device and in your own iCloud.")
                                .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                            Text("Roampass features original AI-generated travel illustrations created specifically for our collection. Roampass is an independent project and is not affiliated with the National Park Service.")
                                .font(Theme.rounded(.footnote)).foregroundStyle(Theme.slate)
                        }
                        // The last card: keep it at the bottom.
                        SectionCard {
                            CardLinkRow { SourcesView() } label: { Text("Sources and licenses") }
                        }
                    }
                    .screenContentPadding()
                }
                .scrollDismissesKeyboard(.interactively)
                .task { await settings.refreshAccountStatus() }
                .background(Theme.canvas)
                // The same in-content title block as Explore, Visited places and Awards & Progress (the navigation bar is hidden on root tabs).
                .screenHeader("Settings")
                .toolbar(.hidden, for: .navigationBar)
                // Explore's empty state "Open Settings" switches to this tab and asks for the Categories section.
                .onChange(of: router.settingsScrollsToCategories, initial: true) { _, wanted in
                    guard wanted else { return }
                    router.settingsScrollsToCategories = false
                    // Wait one layout pass so the card position is known.
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(250))
                        withAnimation { proxy.scrollTo("categories", anchor: .top) }
                    }
                }
            }
        }
    }
}

/// The badge style choice: one sample medal per style (a 25-places badge), so the difference is visible before choosing. Applies at once.
struct BadgeStylePicker: View {
    @Environment(AppSettings.self) private var settings
    @ScaledMetric(relativeTo: .body) private var medalSize: CGFloat = 56
    private static let sample = Award(id: "places.25", series: .places, earnedAt: Date(timeIntervalSince1970: 0),
                                      progress: .init(current: 25, target: 25))

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // Accessibility sizes: two per row so a label never breaks inside a word.
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4, alignment: .top), count: dynamicTypeSize >= .accessibility1 ? 2 : 4)
        LazyVGrid(columns: columns, alignment: .center, spacing: 12) {
            ForEach(BadgeStyle.allCases, id: \.self) { style in
                let selected = settings.badgeStyle == style
                Button { settings.setBadgeStyle(style) } label: {
                    VStack(spacing: 6) {
                        MedalArt(award: Self.sample, size: min(medalSize, 72)).environment(\.badgeStyle, style)
                            .padding(4)
                            .background(Circle().strokeBorder(selected ? Theme.accent : Color.clear, lineWidth: 3).padding(-3))
                            .overlay(alignment: .topTrailing) {
                                if selected {
                                    Image(systemName: "checkmark.circle.fill").font(.system(size: 20)).symbolRenderingMode(.palette)
                                        .foregroundStyle(.white, Theme.accent).offset(x: 4, y: -4)
                                }
                            }
                        Text(style.label).font(.caption.weight(selected ? .bold : .regular))
                            .foregroundStyle(selected ? Theme.ink : Theme.slate)
                            .multilineTextAlignment(.center).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(style.label) badge style")
                .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
            }
        }
    }
}
