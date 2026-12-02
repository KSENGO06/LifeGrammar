import StoreKit
import SwiftUI

/// Екран переходу на LifeGrammar Plus: річна і місячна підписка, обидві з пробним тижнем.
struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    private let store = SubscriptionStore.shared

    @State private var selectedID = SubscriptionStore.yearlyID
    @State private var isPurchasing = false
    @State private var trialEligible = false

    private var selected: Product? { store.products.first { $0.id == selectedID } }

    /// Пробний період плану, якщо людина ще ним не користувалась
    /// (право на пробний період одне на всю групу підписок).
    private func trialText(for product: Product?) -> String? {
        guard trialEligible,
              let offer = product?.subscription?.introductoryOffer,
              offer.paymentMode == .freeTrial else { return nil }
        let period = offer.period
        switch period.unit {
        case .day: return "\(period.value) днів безкоштовно"
        case .week: return period.value == 1 ? "7 днів безкоштовно" : "\(period.value * 7) днів безкоштовно"
        case .month: return "\(period.value) міс. безкоштовно"
        default: return "Пробний період"
        }
    }

    /// Поки ціни не завантажились — показуємо пробний тиждень для обох планів
    private func planTrialText(for product: Product?) -> String? {
        trialText(for: product)
    }

    private var hasTrialSelected: Bool {
        let product = selectedID == SubscriptionStore.yearlyID ? store.yearly : store.monthly
        return planTrialText(for: product) != nil
    }

    private var priceAfterTrial: String {
        selectedID == SubscriptionStore.yearlyID
            ? "\(store.yearly?.displayPrice ?? "…") на рік"
            : "\(store.monthly?.displayPrice ?? "…") на місяць"
    }

    private static let benefits: [(icon: String, text: String)] = [
        ("books.vertical", "Усі теми всіх рівнів — від A1 до C1"),
        ("doc.richtext", "Шпаргалки до кожної теми"),
        ("pencil.and.list.clipboard", "Усі 4 види вправ з поясненнями"),
        ("sparkles", "Нові теми — без доплат"),
    ]

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ScrollView {
                VStack(spacing: 18) {
                    header
                    benefits
                    plans
                    purchaseButton
                    footerLinks
                    legal
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 32)
            }

            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(AppColor.muted)
                    .frame(width: 36, height: 36)
                    .background(AppColor.card, in: .circle)
                    .overlay { Circle().stroke(AppColor.line, lineWidth: 1) }
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Закрити")
            .padding(.trailing, 12)
            .padding(.top, 8)
        }
        .appBackground()
        .task {
            await store.loadProducts()
            let sub = store.yearly?.subscription ?? store.monthly?.subscription
            trialEligible = await sub?.isEligibleForIntroOffer ?? false
        }
        .onChange(of: store.isPlus) { _, isPlus in
            if isPlus { dismiss() }
        }
        .alert("Упс", isPresented: Binding(
            get: { store.errorMessage != nil },
            set: { if !$0 { store.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(store.errorMessage ?? "")
        }
    }

    // MARK: - Шапка

    private var header: some View {
        VStack(spacing: 6) {
            Image("mascot")
                .resizable()
                .scaledToFit()
                .frame(height: 150)
                .accessibilityHidden(true)
            (Text("LifeGrammar ") + Text("Plus").foregroundColor(AppColor.accent))
                .font(AppFont.title(32, bold: true))
                .foregroundStyle(AppColor.ink)
            Text("Уся граматика англійської — простими словами, українською")
                .font(AppFont.body(15))
                .foregroundStyle(AppColor.muted)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Що входить

    private var benefits: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Self.benefits, id: \.text) { item in
                HStack(spacing: 12) {
                    Image(systemName: item.icon)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 32, height: 32)
                        .background(AppColor.accent, in: .circle)
                    Text(item.text)
                        .font(AppFont.body(15))
                        .foregroundStyle(AppColor.ink)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .paywallCard(highlighted: false)
    }

    // MARK: - Плани

    /// Обидва плани показуємо завжди. Поки ціни з App Store не завантажились
    /// (або StoreKit ще не налаштовано) — показуємо орієнтовні ціни.
    private var plans: some View {
        let yearly = store.yearly
        let monthly = store.monthly
        return VStack(spacing: 10) {
            planCard(id: SubscriptionStore.yearlyID,
                     title: "Річна",
                     price: "\(yearly?.displayPrice ?? "…") / рік",
                     note: store.yearlyPerMonth.map { "≈ \($0) / міс" },
                     badge: store.yearlySavingsPercent.map { "−\($0)%" },
                     extra: planTrialText(for: yearly))
            planCard(id: SubscriptionStore.monthlyID,
                     title: "Місячна",
                     price: "\(monthly?.displayPrice ?? "…") / міс",
                     note: "Скасуй будь-коли",
                     badge: nil,
                     extra: planTrialText(for: monthly))
            if store.isLoading {
                ProgressView().tint(AppColor.accent)
            }
        }
    }

    private func planCard(id: String, title: String, price: String,
                          note: String?, badge: String?, extra: String?) -> some View {
        let isSelected = selectedID == id
        return Button {
            selectedID = id
        } label: {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(isSelected ? AppColor.accent : AppColor.line, lineWidth: isSelected ? 7 : 1.5)
                        .frame(width: 22, height: 22)
                }
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(AppFont.body(17, weight: .semibold))
                            .foregroundStyle(AppColor.ink)
                        if let badge {
                            Text(badge)
                                .font(AppFont.body(12, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(AppColor.accent, in: .capsule)
                        }
                    }
                    if let extra {
                        Text(extra)
                            .font(AppFont.body(13, weight: .semibold))
                            .foregroundStyle(AppColor.accentDeep)
                    }
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 3) {
                    Text(price)
                        .font(AppFont.body(15, weight: .semibold))
                        .foregroundStyle(AppColor.ink)
                    if let note {
                        Text(note)
                            .font(AppFont.body(12))
                            .foregroundStyle(AppColor.muted)
                    }
                }
            }
            .padding(16)
            .paywallCard(highlighted: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: - Кнопка

    private var purchaseButton: some View {
        VStack(spacing: 8) {
            Button {
                guard let selected else {
                    store.errorMessage = "Не вдалося завантажити ціни з App Store. Перевір інтернет і спробуй ще раз."
                    Task { await store.loadProducts() }
                    return
                }
                isPurchasing = true
                Task {
                    await store.purchase(selected)
                    isPurchasing = false
                }
            } label: {
                ZStack {
                    if isPurchasing {
                        ProgressView().tint(.white)
                    } else {
                        Text(hasTrialSelected ? "Спробувати безкоштовно" : "Оформити Plus")
                            .font(AppFont.body(17, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(AppColor.accent, in: .rect(cornerRadius: 18))
            }
            .buttonStyle(.plain)
            .disabled(isPurchasing)

            if hasTrialSelected {
                Text("Потім \(priceAfterTrial). Скасуй до кінця пробного періоду — і нічого не заплатиш.")
                    .font(AppFont.body(12))
                    .foregroundStyle(AppColor.muted)
                    .multilineTextAlignment(.center)
            }
        }
    }

    // MARK: - Посилання і юридичний текст (вимога Apple)

    private var footerLinks: some View {
        HStack(spacing: 16) {
            Button("Відновити покупки") { Task { await store.restore() } }
            Text("·").foregroundStyle(AppColor.muted)
            Button("Умови") { openURL(AppLinks.terms) }
            Text("·").foregroundStyle(AppColor.muted)
            Button("Конфіденційність") { openURL(AppLinks.privacy) }
        }
        .font(AppFont.body(13, weight: .medium))
        .foregroundStyle(AppColor.accentDeep)
    }

    private var legal: some View {
        Text("Підписка продовжується автоматично, якщо не скасувати її щонайменше за 24 години до кінця поточного періоду. Оплата знімається з Apple ID після підтвердження покупки. Керувати підпискою чи скасувати її можна в налаштуваннях Apple ID.")
            .font(AppFont.body(11))
            .foregroundStyle(AppColor.muted)
            .multilineTextAlignment(.center)
    }
}

private extension View {
    func paywallCard(highlighted: Bool) -> some View {
        background(AppColor.card, in: .rect(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(highlighted ? AppColor.accent : AppColor.line,
                            lineWidth: highlighted ? 2 : 1)
            }
            .shadow(color: AppColor.ink.opacity(0.06), radius: 10, y: 4)
    }
}

#Preview { PaywallView() }
