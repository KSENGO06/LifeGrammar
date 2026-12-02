import Foundation

// Так само, як TopicRepository: протокол + реалізація, що читає з бандла.
// Завтра можна зробити FirebaseLessonRepository, і екрани не зміняться.

protocol LessonRepository {
    func lesson(for topic: Topic) throws -> Lesson
}

struct BundleLessonRepository: LessonRepository {
    enum LoadError: Error { case fileNotFound(String) }

    func lesson(for topic: Topic) throws -> Lesson {
        // id теми "a1-01" → файл "a1_01.json"
        let name = topic.id.replacingOccurrences(of: "-", with: "_")
        guard let url = Bundle.main.url(forResource: name, withExtension: "json") else {
            throw LoadError.fileNotFound(name)
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode(Lesson.self, from: data)
    }
}
