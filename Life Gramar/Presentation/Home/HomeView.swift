import SwiftUI

/// Вкладки нижнього меню
enum AppTab: Hashable { case home, levels, books, review, profile }

/// Головна: привітання, серія днів, «Продовжити», тема дня і мої рівні.
/// Усі цифри — справжні, з ProgressStore.
struct HomeView: View {
    @Binding var selectedTab: AppTab
    @AppStorage("userName") private var userName = ""
    @State private var topicsByLevel: [Level: [Topic]] = [:]
    @AppStorage("warmup.lastDay") private var warmUpDay = ""
    @AppStorage("placement.level") private var recommendedLevel = ""
    @State private var warmUp: [QuizQuestion]?
    @State private var showPaywall = false
    private let review = ReviewStore.shared
    private let progress = ProgressStore.shared
    private let repository: TopicRepository = BundleTopicRepository()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    streakCard
                    warmUpCard
                    if review.dueCount > 0 {
                        reviewCard
                    }
                    if let topic = continueTopic {
                        continueCard(topic)
                    }
                    if let topic = topicOfTheDay {
                        topicOfTheDayCard(topic)
                    }
                    levelsRow
                }
                .padding(20)
            }
            .appBackground()
            .navigationDestination(for: Topic.self) { TopicDetailView(topic: $0) }
            .navigationDestination(for: Level.self) { TopicListView(level: $0) }
        }
        .task { loadTopics() }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .fullScreenCover(isPresented: Binding(get: { warmUp != nil }, set: { if !$0 { warmUp = nil } })) {
            QuizSessionView(title: "Розминка дня", questions: warmUp ?? [],
                            onAnswer: { question, correct in
                                if !correct { ReviewStore.shared.add([question]) }
                            },
                            onFinish: { _ in
                                warmUpDay = ProgressStore.dayKey(.now)
                                ProgressStore.shared.recordPractice()
                                warmUp = nil
                            })
        }
    }

    /// Лише ім'я: «Оксана Григорів» → «Оксана»
    private var firstName: String {
        userName.split(separator: " ").first.map(String.init) ?? ""
    }

    // MARK: - Дані

    private func loadTopics() {
        guard topicsByLevel.isEmpty else { return }
        for level in Level.allCases {
            topicsByLevel[level] = (try? repository.topics(for: level)) ?? []
        }
    }

    private func topic(withID id: String) -> Topic? {
        guard let level = ProgressStore.level(forTopicID: id) else { return nil }
        return topicsByLevel[level]?.first { $0.id == id }
    }

    /// Рівень із тесту (якщо тест пройдено)
    private var placementLevel: Level? { Level(rawValue: recommendedLevel) }

    /// Остання відкрита тема — але тільки якщо вона не нижча за рівень із тесту.
    /// Інакше (тест не проходили / тема з нижчого рівня) — перша непройдена тема рекомендованого рівня.
    private var lastTopic: Topic? {
        guard let id = progress.lastTopicID, let topic = topic(withID: id),
              let level = ProgressStore.level(forTopicID: id) else { return nil }
        if let placementLevel, level.order < placementLevel.order { return nil }
        return topic
    }

    private var continueTopic: Topic? {
        if let lastTopic { return lastTopic }
        let start = placementLevel ?? .a1
        let topics = topicsByLevel[start] ?? []
        return topics.first { !progress.isCompleted($0.id) } ?? topics.first ?? topicsByLevel[.a1]?.first
    }

    private var hasStarted: Bool { lastTopic != nil }

    /// Тема дня: ще не пройдена тема з поточного рівня (не та, що в «Продовжити»).
    /// Обирається за датою, тож протягом дня не змінюється.
    private var topicOfTheDay: Topic? {
        let currentLevel = continueTopic.flatMap { ProgressStore.level(forTopicID: $0.id) } ?? .a1
        let order = Array(Level.allCases.drop(while: { $0 != currentLevel }))
            + Array(Level.allCases.prefix(while: { $0 != currentLevel }))
        let dayNumber = Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0
        for level in order {
            let candidates = (topicsByLevel[level] ?? []).filter {
                !progress.isCompleted($0.id) && $0.id != continueTopic?.id
                    && !SubscriptionStore.shared.isLocked($0)
            }
            if !candidates.isEmpty { return candidates[dayNumber % candidates.count] }
        }
        return nil
    }

    // MARK: - Шапка

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text(Date.now.formatted(.dateTime.weekday(.wide).day().month(.wide)
                    .locale(Locale(identifier: "uk_UA"))).capitalized)
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColor.muted)
                Text(firstName.isEmpty ? "Привіт!" : "Привіт, \(firstName)!")
                    .font(AppFont.title(30))
                    .foregroundStyle(AppColor.ink)
            }
            Spacer(minLength: 0)
            Image("mascot")
                .resizable()
                .scaledToFit()
                .frame(height: 92)
                .accessibilityHidden(true)
        }
    }

    // MARK: - Серія днів і тиждень

    private var weekDays: [Date] {
        var calendar = Calendar.current
        calendar.firstWeekday = 2   // тиждень з понеділка
        let today = calendar.startOfDay(for: .now)
        let start = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    private static let dayLetters = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Нд"]

    private var streakCard: some View {
        let streak = progress.streak
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(streak == 0 ? "Почни серію сьогодні" : "🔥 \(streak) \(Self.daysWord(streak)) поспіль")
                    .font(AppFont.body(15, weight: .semibold))
                    .foregroundStyle(AppColor.ink)
                Spacer()
                Text("Сьогодні: \(min(progress.exercisesToday, progress.dailyGoal))/\(progress.dailyGoal) \(progress.dailyGoal == 1 ? "вправа" : "вправи")")
                    .font(AppFont.body(12))
                    .foregroundStyle(AppColor.muted)
            }
            HStack {
                ForEach(Array(weekDays.enumerated()), id: \.offset) { index, day in
                    let isToday = Calendar.current.isDateInToday(day)
                    let done = progress.wasActive(on: day)
                    VStack(spacing: 4) {
                        ZStack {
                            Circle()
                                .fill(done ? AppColor.accent : .clear)
                            Circle()
                                .stroke(isToday && !done ? AppColor.accent : AppColor.line,
                                        lineWidth: done ? 0 : (isToday ? 2 : 1.5))
                            if done {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                        }
                        .frame(width: 34, height: 34)
                        Text(Self.dayLetters[index])
                            .font(AppFont.body(12))
                            .foregroundStyle(isToday ? AppColor.ink : AppColor.muted)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(Self.dayLetters[index]): \(done ? "навчання було" : "без навчання")")
                }
            }
        }
        .padding(16)
        .homeCard()
    }

    private static func daysWord(_ n: Int) -> String {
        let lastTwo = n % 100, last = n % 10
        if (11...14).contains(lastTwo) { return "днів" }
        if last == 1 { return "день" }
        if (2...4).contains(last) { return "дні" }
        return "днів"
    }

    // MARK: - Розминка дня і повторення

    private var warmUpDone: Bool { warmUpDay == ProgressStore.dayKey(.now) }

    private var warmUpCard: some View {
        Button {
            if !warmUpDone { warmUp = QuizFactory.warmUpQuestions() }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: warmUpDone ? "checkmark" : "bolt.fill")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(AppColor.accent, in: .circle)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Розминка дня")
                        .font(AppFont.body(16, weight: .semibold))
                        .foregroundStyle(AppColor.ink)
                    Text(warmUpDone ? "Зроблено! Завтра будуть нові питання" : "5 питань з пройдених тем · 2 хвилини")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppColor.muted)
                }
                Spacer(minLength: 0)
                if !warmUpDone {
                    Image(systemName: "chevron.right").foregroundStyle(AppColor.muted)
                }
            }
            .padding(14)
            .homeCard()
        }
        .buttonStyle(.plain)
        .disabled(warmUpDone)
    }

    private var reviewCard: some View {
        Button {
            selectedTab = .review
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(AppColor.accentDeep)
                    .frame(width: 48, height: 48)
                    .background(AppColor.accent.opacity(0.15), in: .circle)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Повторити помилки")
                        .font(AppFont.body(16, weight: .semibold))
                        .foregroundStyle(AppColor.ink)
                    Text("\(review.dueCount) на сьогодні")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppColor.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(AppColor.muted)
            }
            .padding(14)
            .homeCard()
        }
        .buttonStyle(.plain)
    }

    // MARK: - Продовжити

    private func continueCard(_ topic: Topic) -> some View {
        let state = progress.progress(for: topic.id)
        let total = state?.exerciseCount ?? 0
        let done = state?.doneCount ?? 0
        let level = ProgressStore.level(forTopicID: topic.id)?.code ?? ""
        // після закінчення підписки тема може бути закрита → екран Plus
        let locked = SubscriptionStore.shared.isLocked(topic)
        return NavigationLink(value: topic) {
            VStack(alignment: .leading, spacing: 0) {
                // обкладинка повністю, без обрізання (як у списку тем)
                Image(topic.coverImage)
                    .resizable()
                    .scaledToFit()
                    .frame(maxWidth: .infinity)
                    .overlay(alignment: .topLeading) {
                        Text("\(hasStarted ? "ПРОДОВЖИТИ" : "ПОЧНИ ТУТ") · \(level) · \(topic.number)")
                            .font(AppFont.body(12, weight: .bold))
                            .foregroundStyle(AppColor.accentDeep)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(AppColor.card, in: .capsule)
                            .padding(12)
                    }
                VStack(alignment: .leading, spacing: 10) {
                    Text(topic.title)
                        .font(AppFont.body(17, weight: .semibold))
                        .foregroundStyle(AppColor.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    if total > 0 {
                        HStack(spacing: 10) {
                            ProgressView(value: Double(done), total: Double(total))
                                .tint(AppColor.accent)
                            Text(done == total ? "Пройдено ✓" : "\(done) з \(total) вправ")
                                .font(AppFont.body(13))
                                .foregroundStyle(AppColor.muted)
                        }
                    }
                    Text(hasStarted ? "Продовжити" : "Почати")
                        .font(AppFont.body(16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(AppColor.accent, in: .rect(cornerRadius: 16))
                }
                .padding(16)
            }
            .homeCard()
        }
        .buttonStyle(.plain)
        .disabled(locked)
        .overlay {
            if locked {
                Color.clear
                    .contentShape(.rect)
                    .onTapGesture { showPaywall = true }
            }
        }
    }

    // MARK: - Тема дня

    private func topicOfTheDayCard(_ topic: Topic) -> some View {
        let level = ProgressStore.level(forTopicID: topic.id)?.code ?? ""
        return NavigationLink(value: topic) {
            HStack(spacing: 12) {
                Image(topic.coverImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 64, height: 64)
                    .clipShape(.rect(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 3) {
                    Text("ТЕМА ДНЯ · \(level) · \(topic.number)")
                        .font(AppFont.body(12, weight: .bold))
                        .foregroundStyle(AppColor.accentDeep)
                    Text(topic.title)
                        .font(AppFont.body(15, weight: .semibold))
                        .foregroundStyle(AppColor.ink)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                    Text("Шпаргалка + вправи")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppColor.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .foregroundStyle(AppColor.muted)
            }
            .padding(12)
            .homeCard()
        }
        .buttonStyle(.plain)
    }

    // MARK: - Мої рівні

    private var levelsRow: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Мої рівні")
                    .font(AppFont.title(20))
                    .foregroundStyle(AppColor.ink)
                Spacer()
                Button("Усі рівні →") { selectedTab = .levels }
                    .font(AppFont.body(14, weight: .semibold))
                    .foregroundStyle(AppColor.accentDeep)
            }
            HStack {
                ForEach(Level.allCases) { level in
                    let total = topicsByLevel[level]?.count ?? 0
                    let done = progress.completedCount(in: level)
                    NavigationLink(value: level) {
                        VStack(spacing: 6) {
                            ZStack {
                                Circle().stroke(AppColor.line, lineWidth: 5)
                                Circle()
                                    .trim(from: 0, to: total == 0 ? 0 : CGFloat(done) / CGFloat(total))
                                    .stroke(AppColor.accent, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                                    .rotationEffect(.degrees(-90))
                                Text(level.code)
                                    .font(AppFont.title(17))
                                    .foregroundStyle(AppColor.ink)
                            }
                            .frame(width: 58, height: 58)
                            Text("\(done)/\(total)")
                                .font(AppFont.body(12))
                                .foregroundStyle(AppColor.muted)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(level.code): пройдено \(done) з \(total)")
                }
            }
        }
    }
}

private extension View {
    func homeCard() -> some View {
        background(AppColor.card, in: .rect(cornerRadius: 20))
            .clipShape(.rect(cornerRadius: 20))
            .overlay {
                RoundedRectangle(cornerRadius: 20).stroke(AppColor.line, lineWidth: 1)
            }
            .shadow(color: AppColor.ink.opacity(0.06), radius: 10, y: 4)
    }
}

#Preview { HomeView(selectedTab: .constant(.home)) }
