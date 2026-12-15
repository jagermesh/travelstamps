import Foundation
import StoreKit

/// The tip jar: four consumable in-app purchases that unlock nothing. StoreKit talks to Apple; our code makes no
/// network request and keeps no purchase history.
@MainActor @Observable
final class TipJarService {
    /// A tip tier: product id and display name. The price always comes from `Product.displayPrice`.
    struct Tier: Identifiable, Equatable {
        let id: String
        let name: String
        /// Bundled picture `PlaceArt/tips/<image>.heic`.
        let image: String
    }

    static let tiers: [Tier] = [
        Tier(id: "com.jagermesh.roampass.tip.small", name: "Trail snack", image: "tip_1"),
        Tier(id: "com.jagermesh.roampass.tip.medium", name: "Coffee on the road", image: "tip_2"),
        Tier(id: "com.jagermesh.roampass.tip.large", name: "A treat for Neeka", image: "tip_3"),
        Tier(id: "com.jagermesh.roampass.tip.xlarge", name: "A book for the journey", image: "tip_4"),
    ]

    enum LoadState: Equatable { case idle, loading, loaded, unavailable }
    enum Outcome: Equatable { case thanks, pending, failed, unverified }

    private(set) var products: [String: Product] = [:]
    private(set) var loadState = LoadState.idle
    private(set) var isPurchasing = false
    /// Product id being bought, for the progress indicator on its card.
    private(set) var purchasingID: String?
    /// Last purchase result to show; nil after a cancellation or before any purchase.
    private(set) var outcome: Outcome?

    @ObservationIgnored private nonisolated(unsafe) var updatesTask: Task<Void, Never>?

    @ObservationIgnored private let ledger: TipLedger

    init(ledger: TipLedger) {
        self.ledger = ledger
        // Finishes consumables that complete outside a purchase call (Ask to Buy approvals, interrupted purchases).
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                switch update {
                case .verified(let transaction):
                    let isTip = Self.tiers.contains { $0.id == transaction.productID }
                    if isTip { self?.record(transaction) }
                    await transaction.finish()
                    if isTip { self?.outcome = .thanks }
                case .unverified(let transaction, _):
                    // A tip unlocks nothing, so there is nothing to withhold: it is not recorded (no badge, no ledger entry),
                    // but it is finished so it does not come back on every launch.
                    let isTip = Self.tiers.contains { $0.id == transaction.productID }
                    await transaction.finish()
                    if isTip { self?.outcome = .unverified }
                }
            }
        }
    }

    deinit { updatesTask?.cancel() }

    func loadProducts() async {
        guard loadState != .loading else { return }
        loadState = .loading
        do {
            let found = try await Product.products(for: Self.tiers.map(\.id))
            products = Dictionary(uniqueKeysWithValues: found.map { ($0.id, $0) })
            loadState = products.isEmpty ? .unavailable : .loaded
        } catch {
            loadState = .unavailable
        }
    }

    func buy(_ tier: Tier) async {
        guard let product = products[tier.id], !isPurchasing else { return }
        isPurchasing = true
        purchasingID = tier.id
        outcome = nil
        defer { isPurchasing = false; purchasingID = nil }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    record(transaction)
                    await transaction.finish()
                    outcome = .thanks
                case .unverified(let transaction, _):
                    // Not recorded (no badge), but finished: the tip unlocks nothing, and an unfinished transaction would
                    // come back on every launch.
                    await transaction.finish()
                    outcome = .unverified
                }
            case .pending: outcome = .pending
            case .userCancelled: outcome = nil
            @unknown default: outcome = .failed
            }
        } catch {
            outcome = .failed
        }
    }

    /// Records the tip once per transaction id (replays and unfinished transactions on launch are ignored).
    private func record(_ transaction: Transaction) {
        ledger.add(TipRecord(id: String(transaction.id), date: transaction.purchaseDate, tierID: transaction.productID))
    }

    func resetOutcome() { outcome = nil }
}
