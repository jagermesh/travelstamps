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
    }

    static let tiers: [Tier] = [
        Tier(id: "com.jagermesh.roampass.tip.small", name: "Trail snack"),
        Tier(id: "com.jagermesh.roampass.tip.medium", name: "Coffee on the road"),
        Tier(id: "com.jagermesh.roampass.tip.large", name: "Good dinner"),
        Tier(id: "com.jagermesh.roampass.tip.xlarge", name: "A book for the journey"),
    ]

    enum LoadState: Equatable { case idle, loading, loaded, unavailable }
    enum Outcome: Equatable { case thanks, pending, failed }

    private(set) var products: [String: Product] = [:]
    private(set) var loadState = LoadState.idle
    private(set) var isPurchasing = false
    /// Last purchase result to show; nil after a cancellation or before any purchase.
    private(set) var outcome: Outcome?

    @ObservationIgnored private nonisolated(unsafe) var updatesTask: Task<Void, Never>?

    init() {
        // Finishes consumables that complete outside a purchase call (Ask to Buy approvals, interrupted purchases).
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                guard case .verified(let transaction) = update else { continue }
                await transaction.finish()
                if Self.tiers.contains(where: { $0.id == transaction.productID }) { self?.outcome = .thanks }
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
        outcome = nil
        defer { isPurchasing = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    outcome = .thanks
                } else {
                    outcome = .failed
                }
            case .pending: outcome = .pending
            case .userCancelled: outcome = nil
            @unknown default: outcome = .failed
            }
        } catch {
            outcome = .failed
        }
    }

    func resetOutcome() { outcome = nil }
}
