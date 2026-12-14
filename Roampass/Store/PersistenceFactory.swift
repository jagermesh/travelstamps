import Foundation
import SwiftData
import os

enum PersistenceMode: Equatable {
    /// Synced through the user's private CloudKit database.
    case cloudKit
    /// On-device store only (iCloud unavailable).
    case localDevice
    /// Nothing is written to disk: visits are lost when the app quits.
    case memoryOnly
}

struct PersistenceSetup {
    let container: ModelContainer
    let mode: PersistenceMode
    /// Why the app fell back from CloudKit (nil when sync is on). Shown in Settings for diagnosis.
    var fallbackReason: String? = nil
}

enum PersistenceFactory {
    static let containerID = "iCloud.com.jagermesh.roampass"

    private static let log = Logger(subsystem: "com.jagermesh.roampass", category: "persistence")

    /// CloudKit when the user is signed in to iCloud and the CloudKit-backed container can be created
    /// (it throws without the iCloud entitlement, e.g. unsigned builds). Then local, then memory. Never crashes.
    /// The ubiquity-container (iCloud Drive) API is deliberately not used: the app declares only the CloudKit service.
    static func make() -> PersistenceSetup {
        let schema = Schema([VisitEntity.self])
        var reason: String?
        if FileManager.default.ubiquityIdentityToken != nil {
            do {
                let container = try ModelContainer(for: schema, configurations: [
                    ModelConfiguration(schema: schema, cloudKitDatabase: .private(containerID))])
                log.info("Persistence: CloudKit")
                return PersistenceSetup(container: container, mode: .cloudKit)
            } catch {
                reason = "container init failed: \(error.localizedDescription)"
            }
        } else {
            reason = "no iCloud account"
        }
        log.error("Persistence fallback to local store: \(reason ?? "unknown", privacy: .public)")
        do {
            let container = try ModelContainer(for: schema, configurations: [
                ModelConfiguration(schema: schema, cloudKitDatabase: .none)])
            return PersistenceSetup(container: container, mode: .localDevice, fallbackReason: reason)
        } catch {
            reason = (reason.map { $0 + "; " } ?? "") + "local store failed: \(error.localizedDescription)"
            log.error("Persistence fallback to memory: \(reason ?? "", privacy: .public)")
        }
        let memory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        // An in-memory container for a valid schema does not fail in practice.
        return PersistenceSetup(container: try! ModelContainer(for: schema, configurations: [memory]),
                                mode: .memoryOnly, fallbackReason: reason)
    }
}
