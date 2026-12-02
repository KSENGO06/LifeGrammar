import Foundation
import Observation
import SwiftUI

/// Одне питання для повторення, розминки чи тесту на рівень.
/// .choice — вибрати варіант, .typed — вписати відповідь.
struct QuizQuestion: Codable, Hashable, Identifiable {
    enum Kind: String, Codable { case choice, typed }

    var id: String
    var topicID: String
    var kind: Kind
    var prompt: String          // речення з ___
    var subtitle: String?       // підказка над реченням
    var options: [String]       // лише для .choice
    var accepted: [String]      // перша — правильна відповідь, решта теж зараховуються
    var explanation: String

    var correctAnswer: String { accepted.first ?? "" }

    func isCorrect(_ input: String) -> Bool {
        kind == .choice ? input == correctAnswer : AnswerChecker.isCorrectIgnoringPunctuation(input, accepted: accepted)
    }

    /// Вправи не знають id теми — ExercisesView дописує його тут
    func withTopic(_ topicID: String) -> QuizQuestion {
        var copy = self
        copy.topicID = topicID
        copy.id = topicID + id
        return copy
    }
}

/// «Мої помилки»: інтервальне повторення.
/// Помилка потрапляє сюди й повторюється через 1, 3 і 7 днів.
/// Три правильні відповіді поспіль — і помилка вивчена.
@Observable
final class ReviewStore {
    static let shared = ReviewStore()

    struct Entry: Codable, Identifiable {
        var question: QuizQuestion
        var box: Int            // 0, 1, 2
        var due: Date
        var id: String { question.id }
    }

    /// Через скільки днів повторювати на кожному кроці
    static let intervals = [1, 3, 7]

    private(set) var entries: [Entry] = []
    private(set) var masteredCount = 0

    @ObservationIgnored private let defaults = UserDefaults.standard
    private static let key = "review.v1"
    private static let masteredKey = "review.mastered"

    private init() {
        if let data = defaults.data(forKey: Self.key),
           let saved = try? JSONDecoder().decode([Entry].self, from: data) {
            entries = saved
        }
        masteredCount = defaults.integer(forKey: Self.masteredKey)
    }

    var dueEntries: [Entry] { entries.filter { $0.due <= .now } }
    var dueCount: Int { dueEntries.count }
    var totalCount: Int { entries.count }

    /// Найближча дата наступного повторення (для «на сьогодні все»)
    var nextDue: Date? { entries.map(\.due).filter { $0 > .now }.min() }

    /// Додати помилки (повторення — від завтра)
    func add(_ questions: [QuizQuestion]) {
        guard !questions.isEmpty else { return }
        let tomorrow = Self.startOfDay(in: 1)
        for question in questions {
            if let index = entries.firstIndex(where: { $0.id == question.id }) {
                entries[index].box = 0
                entries[index].due = tomorrow
            } else {
                entries.append(Entry(question: question, box: 0, due: tomorrow))
            }
        }
        save()
    }

    /// Результат відповіді під час повторення
    func record(_ id: String, correct: Bool) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        if correct {
            let nextBox = entries[index].box + 1
            if nextBox >= Self.intervals.count {
                entries.remove(at: index)
                masteredCount += 1
            } else {
                entries[index].box = nextBox
                entries[index].due = Self.startOfDay(in: Self.intervals[nextBox])
            }
        } else {
            entries[index].box = 0
            entries[index].due = Self.startOfDay(in: 1)
        }
        save()
    }

    func reset() {
        entries = []
        masteredCount = 0
        save()
    }

    private static func startOfDay(in days: Int) -> Date {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        return calendar.date(byAdding: .day, value: days, to: today) ?? today
    }

    private func save() {
        if let data = try? JSONEncoder().encode(entries) { defaults.set(data, forKey: Self.key) }
        defaults.set(masteredCount, forKey: Self.masteredKey)
    }
}

extension EnvironmentValues {
    /// Вправа повідомляє, в яких завданнях були помилки (після Check)
    @Entry var mistakesFound: ([QuizQuestion]) -> Void = { _ in }
}
