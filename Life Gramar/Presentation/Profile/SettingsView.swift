import StoreKit
import SwiftUI

/// Налаштування: акаунт, навчання, прогрес, про додаток.
struct SettingsView: View {
    @AppStorage("userName") private var userName = ""
    @AppStorage("didFinishAuth") private var didFinishAuth = true
    @AppStorage("settings.haptics") private var hapticsOn = true
    @Bindable private var progress = ProgressStore.shared
    @Environment(\.requestReview) private var requestReview
    @Environment(\.openURL) private var openURL

    @State private var confirmReset = false
    @State private var showPaywall = false
    @State private var showManage = false
    private let subscriptions = SubscriptionStore.shared
    @State private var confirmDelete = false
    @State private var deleteError: String?
    @State private var askPassword = false
    @State private var deletePassword = ""


    private var version: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                account
                learning
                subscription
                progressSection
                about
            }
            .padding(20)
        }
        .appBackground()
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .manageSubscriptionsSheet(isPresented: $showManage)
        .alert("Не вдалося видалити", isPresented: Binding(
            get: { deleteError != nil }, set: { if !$0 { deleteError = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(deleteError ?? "")
        }
        .alert("Підписка", isPresented: Binding(
            get: { subscriptions.errorMessage != nil && !showPaywall },
            set: { if !$0 { subscriptions.errorMessage = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(subscriptions.errorMessage ?? "")
        }
        .navigationTitle("Налаштування")
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Почати спочатку?", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("Стерти прогрес", role: .destructive) { progress.reset() }
        } message: {
            Text("Пройдені теми, результати вправ і серія днів будуть видалені. Це не можна скасувати.")
        }
        .confirmationDialog("Видалити акаунт?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Видалити назавжди", role: .destructive) {
                if AuthManager.shared.deletionNeedsPassword {
                    deletePassword = ""
                    askPassword = true
                } else {
                    deleteAccount()
                }
            }
        } message: {
            Text("Ми видалимо твій акаунт і весь прогрес. Це не можна скасувати.")
        }
        .alert("Підтверди пароль", isPresented: $askPassword) {
            SecureField("Пароль", text: $deletePassword)
                .textContentType(.password)
            Button("Видалити", role: .destructive) { deleteAccount(password: deletePassword) }
            Button("Скасувати", role: .cancel) { deletePassword = "" }
        } message: {
            Text("З міркувань безпеки введи пароль від акаунта.")
        }
    }

    // MARK: - Акаунт

    private var account: some View {
        SettingsSection(title: "Акаунт") {
            SettingsRow(icon: "person", title: "Імʼя") {
                TextField("Твоє імʼя", text: $userName)
                    .font(AppFont.body(15))
                    .multilineTextAlignment(.trailing)
                    .foregroundStyle(AppColor.muted)
                    .textContentType(.name)
            }
            if let email = AuthManager.shared.currentUser?.email, !email.isEmpty {
                SettingsDivider()
                SettingsRow(icon: "envelope", title: "Пошта") {
                    Text(email)
                        .font(AppFont.body(14))
                        .foregroundStyle(AppColor.muted)
                        .lineLimit(1)
                }
            }
            if AuthManager.shared.isSignedIn {
                SettingsDivider()
                Button {
                    AuthManager.shared.signOut()
                    didFinishAuth = false
                } label: {
                    SettingsRow(icon: "rectangle.portrait.and.arrow.right", title: "Вийти") { EmptyView() }
                }
                .buttonStyle(.plain)
                SettingsDivider()
                Button {
                    confirmDelete = true
                } label: {
                    SettingsRow(icon: "trash", title: "Видалити акаунт", tint: AppColor.wrong) { EmptyView() }
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// Видаляє акаунт у Firebase і всі локальні дані (вимога Apple).
    private func deleteAccount(password: String? = nil) {
        Task {
            do {
                try await AuthManager.shared.deleteAccount(password: password)
                deletePassword = ""
                progress.reset()
                userName = ""
                didFinishAuth = false
            } catch AuthError.cancelled {
                // людина закрила вікно Apple — нічого не робимо
            } catch {
                deleteError = error.localizedDescription
            }
        }
    }

    // MARK: - Навчання

    private var learning: some View {
        SettingsSection(title: "Навчання",
                        footer: "День іде в серію, коли перевірено стільки вправ, скільки в денній цілі.") {
            SettingsRow(icon: "target", title: "Денна ціль") {
                Picker("", selection: $progress.dailyGoal) {
                    Text("1 вправа").tag(1)
                    Text("2 вправи").tag(2)
                    Text("3 вправи").tag(3)
                }
                .labelsHidden()
                .tint(AppColor.accentDeep)
            }
            SettingsDivider()
            SettingsRow(icon: "iphone.radiowaves.left.and.right", title: "Вібрація при перевірці") {
                Toggle("", isOn: $hapticsOn)
                    .labelsHidden()
                    .tint(AppColor.accent)
            }
        }
    }

    // MARK: - Підписка

    private var subscription: some View {
        let early = subscriptions.isEarlyAccess && !subscriptions.isPlus
        return SettingsSection(title: "Підписка") {
            SettingsRow(icon: early ? "gift" : "star.circle", title: "LifeGrammar Plus") {
                Text(subscriptions.isPlus ? "Активна" : (early ? "Ранній доступ" : "Немає"))
                    .font(AppFont.body(14))
                    .foregroundStyle(subscriptions.hasFullAccess ? AppColor.correct : AppColor.muted)
            }
            if !early {
                SettingsDivider()
                Button {
                    if subscriptions.isPlus { showManage = true } else { showPaywall = true }
                } label: {
                    SettingsRow(icon: subscriptions.isPlus ? "creditcard" : "sparkles",
                                title: subscriptions.isPlus ? "Керувати підпискою" : "Оформити Plus") { chevron }
                }
                .buttonStyle(.plain)
            }
            SettingsDivider()
            Button {
                Task { await subscriptions.restore() }
            } label: {
                SettingsRow(icon: "arrow.clockwise", title: "Відновити покупки") { EmptyView() }
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Прогрес

    private var progressSection: some View {
        SettingsSection(title: "Прогрес") {
            Button {
                confirmReset = true
            } label: {
                SettingsRow(icon: "arrow.counterclockwise", title: "Почати спочатку", tint: AppColor.wrong) { EmptyView() }
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Про додаток

    private var about: some View {
        SettingsSection(title: "Про додаток") {
            Button {
                requestReview()
            } label: {
                SettingsRow(icon: "star", title: "Оцінити LifeGrammar") { chevron }
            }
            .buttonStyle(.plain)
            SettingsDivider()
            Button {
                openURL(AppLinks.feedback)
            } label: {
                SettingsRow(icon: "envelope", title: "Написати відгук") { chevron }
            }
            .buttonStyle(.plain)
            SettingsDivider()
            Button {
                openURL(AppLinks.privacy)
            } label: {
                SettingsRow(icon: "hand.raised", title: "Політика конфіденційності") { chevron }
            }
            .buttonStyle(.plain)
            SettingsDivider()
            Button {
                openURL(AppLinks.terms)
            } label: {
                SettingsRow(icon: "doc.text", title: "Умови використання") { chevron }
            }
            .buttonStyle(.plain)
            SettingsDivider()
            SettingsRow(icon: "info.circle", title: "Версія") {
                Text(version)
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColor.muted)
            }
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(AppColor.muted)
    }
}

#Preview { NavigationStack { SettingsView() } }
