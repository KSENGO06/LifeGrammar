import Foundation
import Observation
import UserNotifications

/// Локальні сповіщення (без сервера):
/// • щоденне нагадування у вибраний час і дні тижня;
/// • «рятівник серії» о 21:00 — лише в ті дні, коли денну ціль ще не виконано.
@Observable
final class ReminderManager {
    static let shared = ReminderManager()

    var isOn: Bool { didSet { save(); Task { await apply() } } }
    var hour: Int { didSet { save(); Task { await apply() } } }
    var minute: Int { didSet { save(); Task { await apply() } } }
    /// Дні тижня у форматі Calendar: 1 = неділя, 2 = понеділок … 7 = субота
    var weekdays: Set<Int> { didSet { save(); Task { await apply() } } }
    var streakSaverOn: Bool { didSet { save(); refreshStreakSaver() } }
    /// «Давно не бачились» через 3 і 7 днів без навчання
    var comebackOn: Bool { didSet { save(); refreshComeback() } }
    /// Похвала за серії, першу тему і пройдені рівні
    var achievementsOn: Bool { didSet { save() } }

    /// Чи заборонила людина сповіщення в Параметрах iPhone
    private(set) var isDenied = false

    private let center = UNUserNotificationCenter.current()
    private let defaults = UserDefaults.standard

    private init() {
        isOn = defaults.bool(forKey: Keys.isOn)
        hour = defaults.object(forKey: Keys.hour) as? Int ?? 19
        minute = defaults.object(forKey: Keys.minute) as? Int ?? 0
        weekdays = Set(defaults.array(forKey: Keys.weekdays) as? [Int] ?? Array(1...7))
        streakSaverOn = defaults.object(forKey: Keys.streakSaver) as? Bool ?? true
        comebackOn = defaults.object(forKey: Keys.comeback) as? Bool ?? true
        achievementsOn = defaults.object(forKey: Keys.achievements) as? Bool ?? true
    }

    /// Час як Date — для DatePicker
    var time: Date {
        get { Calendar.current.date(from: DateComponents(hour: hour, minute: minute)) ?? .now }
        set {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            hour = parts.hour ?? 19
            minute = parts.minute ?? 0
        }
    }

    // MARK: - Дозвіл

    /// Питаємо дозвіл лише тоді, коли людина вмикає нагадування
    @discardableResult
    func requestPermission() async -> Bool {
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        await MainActor.run { isDenied = !granted }
        return granted
    }

    func refreshPermissionStatus() async {
        let status = await center.notificationSettings().authorizationStatus
        await MainActor.run { isDenied = status == .denied }
    }

    // MARK: - Щоденні нагадування

    private static let dailyMessages = [
        "æ чекає на тебе з новою темою 📚",
        "5 хвилин граматики — і день зараховано ✨",
        "Тітка Соня вже на Привозі, а граматика ще не повторена 😄",
        "Кум Петро каже: «Practice makes perfect!» 💪",
        "Тарас знову запізнюється, а ти — ні. Одна вправа? ⏰",
        "Бабуся спекла пиріг і питає, як там твій Past Perfect 🥧",
        "Маленький крок сьогодні — велика англійська завтра 🌱",
    ]

    /// Перепланувати щоденні нагадування за поточними налаштуваннями
    func apply() async {
        let ids = (1...7).map { "daily-\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        guard isOn else { return }
        for weekday in weekdays {
            let content = UNMutableNotificationContent()
            content.title = "LifeGrammar"
            content.body = Self.dailyMessages[(weekday - 1) % Self.dailyMessages.count]
            content.sound = .default
            content.threadIdentifier = "daily"
            var when = DateComponents()
            when.weekday = weekday
            when.hour = hour
            when.minute = minute
            let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: true)
            try? await center.add(UNNotificationRequest(identifier: "daily-\(weekday)",
                                                        content: content, trigger: trigger))
        }
    }

    // MARK: - Тестове сповіщення

    /// Через 5 секунд — щоб перевірити, як виглядає сповіщення
    func sendTest() async {
        guard await requestPermission() else { return }
        let content = UNMutableNotificationContent()
        content.title = "LifeGrammar"
        content.body = Self.dailyMessages.randomElement() ?? "æ чекає на тебе!"
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        try? await center.add(UNNotificationRequest(identifier: "test-\(UUID().uuidString)",
                                                    content: content, trigger: trigger))
    }

    // MARK: - Рятівник серії (21:00)

    /// Плануємо на 7 днів уперед, пропускаючи дні, де ціль уже виконано.
    /// Викликаємо при запуску, після кожної перевіреної вправи і при зміні налаштувань.
    func refreshStreakSaver() {
        refreshComeback()
        let ids = (0..<7).map { "streak-\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        guard streakSaverOn else { return }

        let progress = ProgressStore.shared
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        for offset in 0..<7 {
            guard let day = calendar.date(byAdding: .day, value: offset, to: today),
                  let fireDate = calendar.date(bySettingHour: 21, minute: 0, second: 0, of: day),
                  fireDate > .now else { continue }
            if offset == 0 && progress.isGoalMetToday { continue }

            let content = UNMutableNotificationContent()
            content.title = "Не втрать серію 🔥"
            let streak = progress.streak
            content.body = offset == 0 && streak > 0
                ? "Твоя серія — \(streak) дн. Одна вправа, 3 хвилини — і вона збережеться!"
                : "Ще є час на одну вправу сьогодні. æ вже чекає!"
            content.sound = .default
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            center.add(UNNotificationRequest(identifier: "streak-\(offset)", content: content, trigger: trigger))
        }
    }

    // MARK: - «Давно не бачились» (3 і 7 днів без навчання)

    private static let comebackMessages: [Int: (title: String, body: String)] = [
        3: ("æ скучає 🥺", "Три дні без граматики. Повернімось з однієї короткої вправи — 3 хвилини?"),
        7: ("Тиждень без тебе", "Тітка Соня вже питала на Привозі, куди всі поділись 😄 Твоя тема чекає на тебе там, де ми зупинились."),
    ]

    /// Плануємо від останнього дня навчання. Щойно людина вчиться — перепланується.
    func refreshComeback() {
        let ids = Self.comebackMessages.keys.map { "comeback-\($0)" }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        guard comebackOn else { return }

        let calendar = Calendar.current
        let lastDay = ProgressStore.shared.lastActiveDate ?? calendar.startOfDay(for: .now)
        for (days, text) in Self.comebackMessages {
            guard let day = calendar.date(byAdding: .day, value: days, to: lastDay),
                  let fireDate = calendar.date(bySettingHour: 18, minute: 0, second: 0, of: day),
                  fireDate > .now else { continue }
            let content = UNMutableNotificationContent()
            content.title = text.title
            content.body = text.body
            content.sound = .default
            let parts = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
            center.add(UNNotificationRequest(identifier: "comeback-\(days)", content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
        }
    }

    // MARK: - Похвала за досягнення

    private static let streakMilestones = [3, 7, 14, 30, 50, 100, 365]
    @ObservationIgnored private lazy var topicTotals: [Level: Int] = {
        let repository = BundleTopicRepository()
        var totals: [Level: Int] = [:]
        for level in Level.allCases { totals[level] = (try? repository.topics(for: level).count) ?? 0 }
        return totals
    }()

    /// Викликається після кожної перевіреної вправи. Кожне досягнення — лише один раз.
    func checkAchievements() {
        guard achievementsOn else { return }
        let progress = ProgressStore.shared
        var awarded = Set(defaults.stringArray(forKey: Keys.awarded) ?? [])
        var newOnes: [(id: String, title: String, body: String)] = []

        if progress.completedTotal >= 1 {
            newOnes.append(("first-topic", "Перша тема пройдена! 🎉", "Усі вправи перевірено. æ пишається тобою!"))
        }
        let streak = progress.streak
        for milestone in Self.streakMilestones where streak >= milestone {
            newOnes.append(("streak-\(milestone)", "🔥 \(milestone) днів поспіль!",
                            milestone >= 30 ? "Це вже звичка. Кум Петро аплодує стоячи 👏" : "Так тримати — серія росте!"))
        }
        for level in Level.allCases {
            let total = topicTotals[level] ?? 0
            if total > 0, progress.completedCount(in: level) >= total {
                newOnes.append(("level-\(level.rawValue)", "🏆 Рівень \(level.code) пройдено!",
                                "Усі \(total) тем рівня \(level.title). Час переходити далі!"))
            }
        }

        for item in newOnes where !awarded.contains(item.id) {
            awarded.insert(item.id)
            let content = UNMutableNotificationContent()
            content.title = item.title
            content.body = item.body
            content.sound = .default
            center.add(UNNotificationRequest(identifier: "award-\(item.id)", content: content,
                                             trigger: UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)))
        }
        defaults.set(Array(awarded), forKey: Keys.awarded)
    }

    /// «Почати спочатку» — досягнення можна отримати знову
    func resetAchievements() {
        defaults.removeObject(forKey: Keys.awarded)
    }

    // MARK: - Кінець пробного тижня Plus

    /// За добу до кінця пробного періоду. nil — не в пробному періоді, прибираємо.
    func scheduleTrialEnding(expiration: Date?, price: String?) {
        center.removePendingNotificationRequests(withIdentifiers: ["trial-ending"])
        guard let expiration,
              let fireDate = Calendar.current.date(byAdding: .hour, value: -24, to: expiration),
              fireDate > .now else { return }
        let content = UNMutableNotificationContent()
        content.title = "Пробний тиждень Plus закінчується завтра"
        content.body = "Далі — \(price ?? "річна підписка"). Якщо передумаєш, скасуй у налаштуваннях Apple ID до завтра — і нічого не заплатиш."
        content.sound = .default
        let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        center.add(UNNotificationRequest(identifier: "trial-ending", content: content,
                                         trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
    }

    private func save() {
        defaults.set(isOn, forKey: Keys.isOn)
        defaults.set(hour, forKey: Keys.hour)
        defaults.set(minute, forKey: Keys.minute)
        defaults.set(Array(weekdays).sorted(), forKey: Keys.weekdays)
        defaults.set(streakSaverOn, forKey: Keys.streakSaver)
        defaults.set(comebackOn, forKey: Keys.comeback)
        defaults.set(achievementsOn, forKey: Keys.achievements)
    }

    private enum Keys {
        static let isOn = "reminders.isOn"
        static let hour = "reminders.hour"
        static let minute = "reminders.minute"
        static let weekdays = "reminders.weekdays"
        static let streakSaver = "reminders.streakSaver"
        static let comeback = "reminders.comeback"
        static let achievements = "reminders.achievements"
        static let awarded = "reminders.awarded"
    }
}
