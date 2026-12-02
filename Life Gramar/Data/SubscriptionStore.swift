import Foundation
import Observation
import Security
import StoreKit

/// LifeGrammar Plus через StoreKit 2: місячна і річна підписка.
/// Безкоштовно — перші 10 тем кожного рівня, решта — з Plus.
@MainActor
@Observable
final class SubscriptionStore {
    static let shared = SubscriptionStore()

    /// ID мають збігатися з App Store Connect і файлом LifeGrammar.storekit
    static let yearlyID = "ksengo.lifegrammar.plus.yearly"
    static let monthlyID = "ksengo.lifegrammar.plus.monthly"
    static let productIDs = [yearlyID, monthlyID]

    static let freeTopicsPerLevel = 10

    /// Безкоштовний запуск: поки true, усі теми відкриті всім, і кожен, хто відкрив
    /// додаток у цей період, НАЗАВЖДИ отримує повний доступ («ранній користувач»).
    /// Коли покупки запрацюють — постав false у наступній версії: платні теми
    /// закриються лише для нових людей, ранні користувачі нічого не втратять.
    static let freeLaunchPeriod = true

    private(set) var products: [Product] = []
    private(set) var isPlus = false
    /// Ранній користувач — повний доступ назавжди (зберігається в Keychain,
    /// тож переживає перевстановлення і переходить на новий iPhone через iCloud Keychain)
    private(set) var isEarlyAccess = false
    /// Чи відкриті всі теми: підписка, ранній доступ або тестовий режим
    var hasFullAccess: Bool { isPlus || isEarlyAccess || Self.unlockAllForTesting }
    private(set) var isLoading = false
    /// Яка підписка зараз активна (для профілю)
    private(set) var activeProductID: String?
    var errorMessage: String?

    @ObservationIgnored private var updatesTask: Task<Void, Never>?

    private init() {
        isEarlyAccess = EarlyAccessKeychain.isGranted
        if Self.freeLaunchPeriod && !isEarlyAccess {
            EarlyAccessKeychain.grant()
            isEarlyAccess = true
        }
        // Покупки, що прийшли «збоку»: продовження, повернення коштів, покупка на іншому пристрої
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                }
                await self?.refreshEntitlements()
            }
        }
    }

    var yearly: Product? { products.first { $0.id == Self.yearlyID } }
    var monthly: Product? { products.first { $0.id == Self.monthlyID } }

    /// Тема закрита, якщо це не перші 10 тем рівня і немає Plus
    func isLocked(_ topic: Topic) -> Bool {
        !hasFullAccess && topic.number > Self.freeTopicsPerLevel
    }

    /// Усі теми відкриті — ЛИШЕ при запуску з Xcode (Debug).
    /// У збірці для App Store (Release) завжди false, тож користувачам нічого не відкриється.
    /// Щоб перевірити екран оплати з Xcode — постав тут false.
    #if DEBUG
    static let unlockAllForTesting = false
    #else
    static let unlockAllForTesting = false
    #endif

    // MARK: - Завантаження

    func loadProducts() async {
        if products.isEmpty {
            isLoading = true
            defer { isLoading = false }
            do {
                products = try await Product.products(for: Self.productIDs)
                    .sorted { $0.price > $1.price }   // спершу річна
            } catch {
                errorMessage = "Не вдалося завантажити ціни. Перевір інтернет і спробуй ще раз."
            }
        }
        await refreshEntitlements()
    }

    /// Чи є зараз активна підписка
    func refreshEntitlements() async {
        var active: String?
        var trialEnds: Date?
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               Self.productIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                active = transaction.productID
                // зараз пробний період (introductory offer)?
                if transaction.offer?.type == .introductory {
                    trialEnds = transaction.expirationDate
                }
            }
        }
        activeProductID = active
        isPlus = active != nil
        let price = products.first { $0.id == active }.map {
            "\($0.displayPrice) \($0.id == Self.yearlyID ? "на рік" : "на місяць")"
        }
        ReminderManager.shared.scheduleTrialEnding(expiration: trialEnds, price: price)
    }

    // MARK: - Покупка і відновлення

    @discardableResult
    func purchase(_ product: Product) async -> Bool {
        do {
            switch try await product.purchase() {
            case .success(let verification):
                guard case .verified(let transaction) = verification else {
                    errorMessage = "Не вдалося підтвердити покупку."
                    return false
                }
                await transaction.finish()
                await refreshEntitlements()
                return true
            case .pending:
                errorMessage = "Покупка очікує підтвердження (наприклад, від батьків у «Сімейному доступі»)."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            errorMessage = error.localizedDescription
        }
        return false
    }

    func restore() async {
        do {
            try await AppStore.sync()
            await refreshEntitlements()
            if !isPlus { errorMessage = "Активної підписки на цьому Apple ID не знайдено." }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Допоміжне для екрана

    /// На скільки відсотків річна вигідніша за 12 місяців
    var yearlySavingsPercent: Int? {
        guard let yearly, let monthly, monthly.price > 0 else { return nil }
        let ratio = NSDecimalNumber(decimal: yearly.price / (monthly.price * 12)).doubleValue
        let percent = Int(((1 - ratio) * 100).rounded())
        return percent > 0 ? percent : nil
    }

    /// Річна ціна в перерахунку на місяць: «≈ 2,50 € / міс»
    var yearlyPerMonth: String? {
        guard let yearly else { return nil }
        return (yearly.price / 12).formatted(yearly.priceFormatStyle)
    }
}


// MARK: - Ранній доступ у Keychain

/// Мітка «ранній користувач». Keychain не стирається при видаленні додатка,
/// а з kSecAttrSynchronizable переїжджає на новий iPhone через iCloud Keychain.
private enum EarlyAccessKeychain {
    private static let service = "ksengo.lifegrammar"
    private static let account = "earlyAccess"

    private static var baseQuery: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account,
         kSecAttrSynchronizable as String: kSecAttrSynchronizableAny]
    }

    static var isGranted: Bool {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecSuccess { return true }
        // запасний варіант, якщо Keychain недоступний
        return UserDefaults.standard.bool(forKey: "earlyAccess.v1")
    }

    static func grant() {
        UserDefaults.standard.set(true, forKey: "earlyAccess.v1")
        var item = baseQuery
        item[kSecAttrSynchronizable as String] = kCFBooleanTrue
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        item[kSecValueData as String] = Data("1".utf8)
        let status = SecItemAdd(item as CFDictionary, nil)
        if status == errSecDuplicateItem { return }
    }
}
