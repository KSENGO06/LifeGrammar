import SwiftUI

/// Профіль: герой, ім'я, три показники, прогрес за рівнями,
/// картка LifeGrammar Plus і короткий список налаштувань.
struct ProfileView: View {
    @AppStorage("userName") private var userName = ""
    @State private var levels = LevelSelectionViewModel()
    private let progress = ProgressStore.shared
    private let subscriptions = SubscriptionStore.shared
    @State private var showPaywall = false
    @State private var confirmSignOut = false
    @State private var showPlacement = false
    @AppStorage("placement.level") private var recommendedLevel = ""
    @AppStorage("didFinishAuth") private var didFinishAuth = true

    private var totalTopics: Int { Level.allCases.reduce(0) { $0 + levels.count(for: $1) } }
    private var totalDone: Int { progress.completedTotal }
    private var coursePercent: Int {
        totalTopics == 0 ? 0 : Int((Double(totalDone) / Double(totalTopics) * 100).rounded())
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    stats
                    levelProgress
                    plusCard
                    settingsList
                    signOutButton
                }
                .padding(20)
            }
            .appBackground()
        }
        .task { levels.load() }
    }

    // MARK: - Шапка

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 6) {
                Text(userName.isEmpty ? "Мій профіль" : userName)
                    .font(AppFont.title(32))
                    .foregroundStyle(AppColor.ink)
                Text("Граматика крок за кроком — з усмішкою")
                    .font(AppFont.body(15))
                    .foregroundStyle(AppColor.muted)
            }
            Spacer(minLength: 0)
            Image("mascot")
                .resizable()
                .scaledToFit()
                .frame(height: 104)
                .accessibilityHidden(true)
        }
    }

    // MARK: - Три показники

    private var stats: some View {
        HStack(spacing: 10) {
            statTile(value: "\(progress.streak)", title: progress.streak == 1 ? "день поспіль" : "днів поспіль")
            statTile(value: "\(totalDone)", title: "тем пройдено")
            statTile(value: "\(coursePercent)%", title: "курсу пройдено")
        }
    }

    private func statTile(value: String, title: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(AppFont.title(26))
                .foregroundStyle(AppColor.accent)
            Text(title)
                .font(AppFont.body(12))
                .foregroundStyle(AppColor.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 8)
        .profileCard()
        .accessibilityElement(children: .combine)
    }

    // MARK: - Прогрес за рівнями

    private var levelProgress: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Мій прогрес")
                .font(AppFont.title(19))
                .foregroundStyle(AppColor.ink)
            ForEach(Level.allCases) { level in
                let total = levels.count(for: level)
                let opened = progress.completedCount(in: level)
                let share = total == 0 ? 0 : Double(opened) / Double(total)
                HStack(spacing: 12) {
                    Text(level.code)
                        .font(AppFont.title(13))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(AppColor.accent, in: .circle)
                    ProgressView(value: share)
                        .tint(AppColor.accent)
                    Text("\(opened)/\(total)")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppColor.muted)
                        .frame(width: 44, alignment: .trailing)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(16)
        .profileCard()
    }

    // MARK: - LifeGrammar Plus

    private var plusCard: some View {
        let early = subscriptions.isEarlyAccess && !subscriptions.isPlus
        let full = subscriptions.hasFullAccess
        return Button {
            if !full { showPaywall = true }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: early ? "gift.fill" : (full ? "checkmark" : "plus"))
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(AppColor.accent, in: .circle)
                VStack(alignment: .leading, spacing: 2) {
                    Text(early ? "Ранній доступ"
                         : (subscriptions.isPlus ? "У тебе LifeGrammar Plus" : "LifeGrammar Plus"))
                        .font(AppFont.body(16, weight: .semibold))
                        .foregroundStyle(AppColor.ink)
                    Text(early
                         ? "Усі теми відкриті назавжди — дякуємо, що ти з нами від самого початку"
                         : subscriptions.isPlus
                         ? (subscriptions.activeProductID == SubscriptionStore.yearlyID ? "Річна підписка · усі теми відкриті" : "Місячна підписка · усі теми відкриті")
                         : "Відкрий усі теми всіх рівнів")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppColor.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                if !full {
                    Image(systemName: "chevron.right")
                        .foregroundStyle(AppColor.muted)
                }
            }
            .padding(16)
            .profileCard(highlighted: true)
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showPaywall) { PaywallView() }
    }

    // MARK: - Вийти

    private var signOutButton: some View {
        Button {
            confirmSignOut = true
        } label: {
            Label(AuthManager.shared.isSignedIn ? "Вийти з акаунта" : "Увійти або зареєструватися",
                  systemImage: "rectangle.portrait.and.arrow.right")
                .font(AppFont.body(15, weight: .semibold))
                .foregroundStyle(AppColor.accentDeep)
                .frame(maxWidth: .infinity, minHeight: 52)
                .profileCard()
        }
        .buttonStyle(.plain)
        .confirmationDialog(AuthManager.shared.isSignedIn ? "Вийти з акаунта?" : "Перейти до входу?",
                            isPresented: $confirmSignOut, titleVisibility: .visible) {
            Button(AuthManager.shared.isSignedIn ? "Вийти" : "Перейти") {
                AuthManager.shared.signOut()
                didFinishAuth = false
            }
        } message: {
            Text("Прогрес на цьому телефоні збережеться.")
        }
    }

    // MARK: - Налаштування

    private var settingsList: some View {
        let reminders = ReminderManager.shared
        let reminderText = reminders.isOn
            ? String(format: "%02d:%02d", reminders.hour, reminders.minute)
            : "Вимк."
        return VStack(spacing: 0) {
            // «Вчити слова в LifeWord» — повернемо, коли LifeWord буде в App Store
            NavigationLink { FavoritesView() } label: {
                rowLabel("Збережені шпаргалки", icon: "star",
                         value: FavoritesStore.shared.topicIDs.isEmpty ? nil : "\(FavoritesStore.shared.topicIDs.count)",
                         trailing: "chevron.right")
            }
            .buttonStyle(.plain)
            Divider().overlay(AppColor.line)
            Button { showPlacement = true } label: {
                rowLabel("Тест на рівень", icon: "checklist",
                         value: Level(rawValue: recommendedLevel)?.code, trailing: "chevron.right")
            }
            .buttonStyle(.plain)
            .fullScreenCover(isPresented: $showPlacement) {
                PlacementTestView { level in
                    if let level { recommendedLevel = level.rawValue }
                    showPlacement = false
                }
            }
            Divider().overlay(AppColor.line)
            NavigationLink { RemindersView() } label: {
                rowLabel("Нагадування", icon: "bell", value: reminderText, trailing: "chevron.right")
            }
            .buttonStyle(.plain)
            Divider().overlay(AppColor.line)
            NavigationLink { SettingsView() } label: {
                rowLabel("Налаштування", icon: "gearshape", value: nil, trailing: "chevron.right")
            }
            .buttonStyle(.plain)
        }
        .profileCard()
    }

    private func settingsRow(_ title: String, icon: String, trailing: String,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            rowLabel(title, icon: icon, value: nil, trailing: trailing)
        }
        .buttonStyle(.plain)
    }

    private func rowLabel(_ title: String, icon: String, value: String?, trailing: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(AppColor.accent)
                .frame(width: 24)
            Text(title)
                .font(AppFont.body(15))
                .foregroundStyle(AppColor.ink)
            Spacer()
            if let value {
                Text(value)
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColor.muted)
            }
            Image(systemName: trailing)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(AppColor.muted)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 52)
        .contentShape(.rect)
    }
}

private extension View {
    /// Картка як LevelCard: кремова, з рамкою і м'якою тінню
    func profileCard(highlighted: Bool = false) -> some View {
        background(AppColor.card, in: .rect(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20)
                    .stroke(highlighted ? AppColor.accent : AppColor.line,
                            lineWidth: highlighted ? 1.5 : 1)
            }
            .shadow(color: AppColor.ink.opacity(0.06), radius: 10, y: 4)
    }
}

#Preview { ProfileView() }
