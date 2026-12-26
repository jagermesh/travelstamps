import Testing
import Foundation

/// The catalog build sources live in Scripts/data/; the app bundle (Roampass/Resources) ships only the one database roampass.sqlite.
struct AppBundleDataFilesTests {
    private static let movedSources = ["catalog.json", "details.sqlite", "geo.json", "outlines.json", "stories.json"]

    @Test func resourcesShipTheBundledDatabase() {
        #expect(FileManager.default.fileExists(atPath: RepoPaths.bundledDatabase.path), "Roampass/Resources/roampass.sqlite is missing")
    }

    @Test func resourcesDoNotShipTheCatalogBuildSources() {
        for name in Self.movedSources {
            let inResources = RepoPaths.resourcesDirectory.appendingPathComponent(name).path
            #expect(!FileManager.default.fileExists(atPath: inResources), "\(name) must live in Scripts/data/, not in the app bundle")
        }
    }

    @Test func scriptsDataHoldsTheCatalogBuildSources() {
        for name in Self.movedSources {
            #expect(FileManager.default.fileExists(atPath: RepoPaths.scriptsData(name).path), "Scripts/data/\(name) is missing")
        }
    }
}
