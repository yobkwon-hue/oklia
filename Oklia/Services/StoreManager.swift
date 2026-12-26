import Foundation
import StoreKit

@MainActor
final class StoreManager: ObservableObject {
    static let lifetimeProductID = "com.yobkwonhue.oklia.lifetime"

    @Published private(set) var lifetimeProduct: Product?
    @Published private(set) var isLifetimeUnlocked: Bool = false
    @Published private(set) var isPurchasing: Bool = false

    private var updatesTask: Task<Void, Never>?
    private let cacheKey = "oklia.lifetime.unlocked"

    init() {
        isLifetimeUnlocked = UserDefaults.standard.bool(forKey: cacheKey)
        updatesTask = listenForTransactionUpdates()
        Task {
            await loadProducts()
            await refreshEntitlements()
        }
    }

    deinit {
        updatesTask?.cancel()
    }

    var localizedDisplayPrice: String {
        lifetimeProduct?.displayPrice ?? L10n.paywallFallbackPrice
    }

    func loadProducts() async {
        do {
            let products = try await Product.products(for: [Self.lifetimeProductID])
            lifetimeProduct = products.first
        } catch {
            lifetimeProduct = nil
        }
    }

    func purchaseLifetime() async -> Bool {
        if lifetimeProduct == nil {
            await loadProducts()
        }
        guard let product = lifetimeProduct else { return false }
        isPurchasing = true
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if let transaction = checkVerified(verification) {
                    unlockPro()
                    await transaction.finish()
                    return true
                }
                return false
            case .userCancelled, .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            return false
        }
    }

    func restorePurchases() async {
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            try await AppStore.sync()
            await refreshEntitlements()
        } catch {
            await refreshEntitlements()
        }
    }

    func refreshEntitlements() async {
        var found = false
        for await result in Transaction.currentEntitlements {
            if let transaction = checkVerified(result),
               transaction.productID == Self.lifetimeProductID,
               transaction.revocationDate == nil {
                found = true
            }
        }
        if found {
            unlockPro()
        }
    }

    private func unlockPro() {
        isLifetimeUnlocked = true
        UserDefaults.standard.set(true, forKey: cacheKey)
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) -> T? {
        switch result {
        case .unverified:
            return nil
        case .verified(let safe):
            return safe
        }
    }

    private func listenForTransactionUpdates() -> Task<Void, Never> {
        Task.detached { [weak self] in
            for await result in Transaction.updates {
                guard let self else { return }
                await self.handleUpdatedTransaction(result)
            }
        }
    }

    private func handleUpdatedTransaction(_ result: VerificationResult<Transaction>) async {
        guard let transaction = checkVerified(result) else { return }
        if transaction.productID == Self.lifetimeProductID && transaction.revocationDate == nil {
            unlockPro()
        }
        await transaction.finish()
    }
}
