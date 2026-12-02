import Foundation
import StoreKit

/// StoreKit 2 subscription state for the one "Replace It Premium" group.
@MainActor
@Observable
final class SubscriptionStore {
    static let monthlyID = "com.jupy.replaceit.monthly"
    static let yearlyID = "com.jupy.replaceit.yearly"
    static let productIDs = [yearlyID, monthlyID]

    /// Shown until the store answers, or if products cannot be loaded.
    static let fallbackMonthlyPrice = "$1.99"
    static let fallbackYearlyPrice = "$15.00"

    enum Access { case checking, subscribed, locked }

    private(set) var access: Access = .checking
    private(set) var products: [String: Product] = [:]
    private(set) var isBusy = false
    private(set) var isLoadingProducts = false
    var message: String?

    @ObservationIgnored private var updatesTask: Task<Void, Never>?

    var yearly: Product? { products[Self.yearlyID] }
    var monthly: Product? { products[Self.monthlyID] }

    init() {
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                guard let self else { return }
                if case .verified(let transaction) = update {
                    await transaction.finish()
                }
                await self.refreshEntitlements()
            }
        }
    }

    deinit { updatesTask?.cancel() }

    /// Never leave the launch splash waiting on the App Store: after a grace period, show the paywall.
    func resolveIfStuck() {
        if access == .checking { access = .locked }
    }

    /// Called once at launch.
    func start() async {
        await refreshEntitlements()
        await loadProducts()
    }

    func loadProducts() async {
        guard !isLoadingProducts else { return }
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        do {
            let loaded = try await Product.products(for: Self.productIDs)
            products = Dictionary(uniqueKeysWithValues: loaded.map { ($0.id, $0) })
            if products.isEmpty {
                message = "Plans aren't available right now. Check your connection and try again."
            } else if message?.hasPrefix("Plans aren't") == true {
                message = nil
            }
        } catch {
            message = "Couldn't reach the App Store. Check your connection and try again."
        }
    }

    func refreshEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result,
                  Self.productIDs.contains(transaction.productID),
                  transaction.revocationDate == nil else { continue }
            if let expiry = transaction.expirationDate, expiry < .now { continue }
            active = true
        }
        access = active ? .subscribed : .locked
    }

    func purchase(_ id: String) async {
        if products[id] == nil { await loadProducts() }
        guard let product = products[id] else { return }
        isBusy = true
        message = nil
        defer { isBusy = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    await refreshEntitlements()
                case .unverified:
                    message = "The App Store couldn't verify that purchase. Please try again."
                }
            case .pending:
                message = "Your purchase is waiting for approval."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            message = "The purchase didn't go through. You haven't been charged."
        }
    }

    func restore() async {
        isBusy = true
        message = nil
        defer { isBusy = false }
        do {
            try await AppStore.sync()
        } catch {
            // AppStore.sync throws when the user cancels the sign-in sheet.
        }
        await refreshEntitlements()
        if access != .subscribed {
            message = "No active subscription was found for this Apple ID."
        }
    }

    #if DEBUG
    /// Debug builds launched with `-demo` skip the paywall unless `-demo-paywall` is also passed.
    func applyDemoOverrides() {
        guard DemoSeed.isRequested else { return }
        access = DemoSeed.hasFlag("-demo-paywall") ? .locked : .subscribed
    }
    #endif
}
