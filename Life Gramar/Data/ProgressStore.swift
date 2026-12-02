import Foundation
import Observation
import SwiftUI

/// Увесь прогрес навчання (зберігається в UserDefaults):
/// • які теми відкривали і яку відкривали останньою (для «Продовжити»);
/// • які вправи в кожній темі вже перевірені й з яким найкращим результатом;
/// • скільки вправ перевірено кожного дня — день іде в серію, якщо виконано денну ціль.
/// Тема вважається ПРОЙДЕНОЮ, коли перевірені всі її вправи (3 або 4).
@Observable
final class ProgressStore {
    static let shared = ProgressStore()

    struct TopicProgress: Codable, Equatable {
        /// Скільки вправ у темі (3 або 4 — якщо є «Перефразуй»)
        var exerciseCount: Int
        /// Номер вправи (1…4) → найкращий результат у відсотках
        var bestScores: [Int: Int] = [:]

        var doneCount: Int { bestScores.count }
        var isCompleted: Bool { exerciseCount > 0 && bestScores.count >= exerciseCount }
    }

    private(set) var topics: [String: TopicProgress] = [:]
    private(set) var openedTopics: Set<String> = []
    private(set) var lastTopicID: String?
    private(set) var activeDays: Set<String> = []
    /// День → скільки вправ перевірено того дня
    private(set) var dayCounts: [String: Int] = [:]

    /// Денна ціль: скільки вправ на день зараховує день у серію (1…3)
    var dailyGoal: Int = 1 {
        didSet {
            // під час init нічого не робимо: інакше ReminderManager звернеться до
            // ProgressStore.shared, який ще створюється, — і додаток зависає
            guard isReady else { return }
            if dailyGoal != min(max(dailyGoal, 1), 3) { dailyGoal = min(max(dailyGoal, 1), 3) }
            defaults.set(dailyGoal, forKey: Self.goalKey)
            ReminderManager.shared.refreshStreakSaver()
        }
    }

    @ObservationIgnored private var isReady = false

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        load()
        dailyGoal = min(max(defaults.integer(forKey: Self.goalKey), 1), 3)
        isReady = true
    }

    // MARK: - Запис

    /// Людина відкрила тему
    func markOpened(_ topicID: String) {
        openedTopics.insert(topicID)
        lastTopicID = topicID
        save()
    }

    /// Людина натиснула Check у вправі
    func recordExercise(topicID: String, exercise: Int, exerciseCount: Int, correct: Int, total: Int) {
        guard !topicID.isEmpty else { return }
        var progress = topics[topicID] ?? TopicProgress(exerciseCount: exerciseCount)
        progress.exerciseCount = exerciseCount
        let percent = total == 0 ? 0 : Int((Double(correct) / Double(total) * 100).rounded())
        progress.bestScores[exercise] = max(progress.bestScores[exercise] ?? 0, percent)
        topics[topicID] = progress
        lastTopicID = topicID
        let today = Self.dayKey(.now)
        activeDays.insert(today)
        dayCounts[today, default: 0] += 1
        save()
        ReminderManager.shared.refreshStreakSaver()
        ReminderManager.shared.checkAchievements()
    }

    /// Розминка чи повторення теж зараховуються в денну ціль
    func recordPractice() {
        let today = Self.dayKey(.now)
        activeDays.insert(today)
        dayCounts[today, default: 0] += 1
        save()
        ReminderManager.shared.refreshStreakSaver()
        ReminderManager.shared.checkAchievements()
    }

    /// «Почати спочатку»: стирає весь прогрес
    func reset() {
        ReviewStore.shared.reset()
        defaults.removeObject(forKey: "warmup.lastDay")
        topics = [:]
        openedTopics = []
        lastTopicID = nil
        activeDays = []
        dayCounts = [:]
        save()
        ReminderManager.shared.resetAchievements()
        ReminderManager.shared.refreshStreakSaver()
    }

    // MARK: - Читання

    func progress(for topicID: String) -> TopicProgress? { topics[topicID] }

    func isCompleted(_ topicID: String) -> Bool { topics[topicID]?.isCompleted ?? false }

    func isExerciseDone(topicID: String, exercise: Int) -> Bool {
        topics[topicID]?.bestScores[exercise] != nil
    }

    func completedCount(in level: Level) -> Int {
        topics.filter { $0.value.isCompleted && Self.level(forTopicID: $0.key) == level }.count
    }

    var completedTotal: Int { topics.values.filter(\.isCompleted).count }

    /// Серія: скільки днів поспіль людина вчилась. Якщо сьогодні ще не вчилась,
    /// серія не згорає — рахуємо від учора.
    var streak: Int {
        let calendar = Calendar.current
        var day = calendar.startOfDay(for: .now)
        if !wasActive(on: day) {
            day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var count = 0
        while wasActive(on: day) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    /// Скільки вправ перевірено того дня
    func exercisesDone(on date: Date) -> Int {
        let key = Self.dayKey(date)
        return dayCounts[key] ?? (activeDays.contains(key) ? 1 : 0)
    }

    /// Останній день, коли людина перевіряла вправи
    var lastActiveDate: Date? {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return activeDays.compactMap { formatter.date(from: $0) }.max()
    }

    var exercisesToday: Int { exercisesDone(on: .now) }

    /// День зараховано, якщо виконано денну ціль
    func wasActive(on date: Date) -> Bool { exercisesDone(on: date) >= dailyGoal }

    var isGoalMetToday: Bool { wasActive(on: .now) }

    /// id тем: a1-01, a2-01, b1-01, b1p-01, b2-01
    static func level(forTopicID id: String) -> Level? {
        let prefix = id.split(separator: "-").first.map(String.init) ?? ""
        return prefix == "b1p" ? .b1plus : Level(rawValue: prefix)
    }

    static func dayKey(_ date: Date) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    // MARK: - Збереження

    private struct Snapshot: Codable {
        var topics: [String: TopicProgress]
        var openedTopics: [String]
        var lastTopicID: String?
        var activeDays: [String]
        var dayCounts: [String: Int]?
    }

    private static let key = "progress.v2"
    private static let goalKey = "settings.dailyGoal"

    private func load() {
        guard let data = defaults.data(forKey: Self.key),
              let snapshot = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        topics = snapshot.topics
        openedTopics = Set(snapshot.openedTopics)
        lastTopicID = snapshot.lastTopicID
        activeDays = Set(snapshot.activeDays)
        dayCounts = snapshot.dayCounts ?? [:]
    }

    private func save() {
        let snapshot = Snapshot(topics: topics, openedTopics: Array(openedTopics),
                                lastTopicID: lastTopicID, activeDays: Array(activeDays),
                                dayCounts: dayCounts)
        if let data = try? JSONEncoder().encode(snapshot) {
            defaults.set(data, forKey: Self.key)
        }
    }
}

// MARK: - Подія «вправу перевірено» для всіх рівнів вправ

extension EnvironmentValues {
    /// (номер вправи 1…4, правильних, усього). ExercisesView підставляє сюди запис у ProgressStore.
    @Entry var exerciseChecked: (Int, Int, Int) -> Void = { _, _, _ in }
}
