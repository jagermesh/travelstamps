import SwiftUI

/// The one Home / Global switcher, shown on every screen and bound to the shared setting.
struct ScopeSwitcher: View {
    let catalog: Catalog
    var onGradient = false
    @Environment(AppSettings.self) private var settings
    @Environment(\.colorScheme) private var colorScheme
    @AppStorage(AppSettings.scopeKey) private var scope: Scope = .home

    var body: some View {
        let code = settings.homeCountry(in: catalog)
        let name = catalog.profile(for: code)?.name ?? code
        Picker("Scope", selection: $scope) {
            Text("\(Flag.emoji(code)) \(name)").tag(Scope.home)
            Text("Worldwide").tag(Scope.global)
        }
        .pickerStyle(.segmented)
        .environment(\.colorScheme, onGradient ? .dark : colorScheme)
        .accessibilityLabel("Scope")
        .accessibilityHint("Switch between \(name) and all countries")
    }
}
