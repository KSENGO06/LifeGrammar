import Foundation
import Observation

@Observable
final class TopicDetailViewModel {
    /// Дві вкладки вгорі екрана. CaseIterable — щоб Picker сам пройшовся по всіх.
    enum Tab: String, CaseIterable, Identifiable {
        case rules = "Правила"
        case exercises = "Вправи"
        var id: String { rawValue }
    }

    let topic: Topic
    var selectedTab: Tab = .rules
    private(set) var lesson: Lesson?
    private(set) var errorMessage: String?
    private let repository: LessonRepository

    init(topic: Topic, repository: LessonRepository = BundleLessonRepository()) {
        self.topic = topic
        self.repository = repository
    }

    /// Назва шпаргалки: cover_a1_01 → cheatsheet_a1_01
    var cheatSheetName: String {
        topic.coverImage.replacingOccurrences(of: "cover_", with: "cheatsheet_")
    }

    func load() {
        guard lesson == nil else { return }   // не вантажимо вдруге при поверненні на екран
        do {
            lesson = try repository.lesson(for: topic)
        } catch {
            errorMessage = "Не вдалося відкрити тему"
            print("❌ lesson \(topic.id):", error)
        }
    }
}
