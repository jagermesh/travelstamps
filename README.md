# Roampass

An iPhone app (SwiftUI, iOS 17 and later) for keeping a personal record of the places you have visited: national parks, landmarks and other notable places from a bundled catalog. You mark places as visited, browse them on a list or a map, see your progress and badges, and keep passport-style stamps. Visits are stored with SwiftData and synced through your own iCloud account. There are no accounts, no analytics and no third-party packages.

## Build and test

- Xcode project: `Roampass.xcodeproj` (scheme `Roampass`). It is generated: run `python3 Scripts/generate_project.py` after adding or removing files; do not edit it by hand.
- Tests and checks: `./Scripts/check.sh` runs the Core tests, a syntax parse and the plist lint. Add `--build` to also build the app for the iOS Simulator. `--skip <Suite>` skips a test suite.
- Catalog data (`Roampass/Resources/catalog.json`) is built by the scripts in `Scripts/` (see `Scripts/README-catalog.md`). Network access is only used there, never by the app.

## Layout

- `Roampass/Core`: plain Swift logic (catalog, search, progress, awards, journal); no SwiftUI, CoreLocation or StoreKit.
- `Roampass/Store`: SwiftData, iCloud settings, the tip jar.
- `Roampass/UI`: SwiftUI screens.
- `Tests/RoampassCoreTests`: Core tests.
- `AppStore/`: store listing texts.

## Documentation

- `AGENTS.md`: project rules (privacy, dependencies, limits).
- `docs/architecture.md`: how the app is built.
- `docs/art-style.md`: visual design rules.
- `docs/screenshots.md`: how screenshots are produced.
