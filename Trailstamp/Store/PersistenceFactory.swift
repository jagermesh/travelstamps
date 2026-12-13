import Foundation
import SwiftData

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
}

enum PersistenceFactory {
    static let containerID = "iCloud.com.jagermesh.trailstamp"

    /// CloudKit only when the user is signed in to iCloud AND the app's container is reachable
    /// (this fails without the iCloud entitlement, e.g. unsigned builds). Then local, then memory. Never crashes.
    static func make() -> PersistenceSetup {
        let schema = Schema([VisitEntity.self])
        if FileManager.default.ubiquityIdentityToken != nil,
           FileManager.default.url(forUbiquityContainerIdentifier: containerID) != nil,
           let container = try? ModelContainer(for: schema, configurations: [
               ModelConfiguration(schema: schema, cloudKitDatabase: .private(containerID))]) {
            return PersistenceSetup(container: container, mode: .cloudKit)
        }
        if let container = try? ModelContainer(for: schema, configurations: [
            ModelConfiguration(schema: schema, cloudKitDatabase: .none)]) {
            return PersistenceSetup(container: container, mode: .localDevice)
        }
        let memory = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        // An in-memory container for a valid schema does not fail in practice.
        return PersistenceSetup(container: try! ModelContainer(for: schema, configurations: [memory]), mode: .memoryOnly)
    }
}
