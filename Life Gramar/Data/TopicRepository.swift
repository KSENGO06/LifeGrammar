import Foundation

protocol TopicRepository {
    func topics(for level: Level) throws -> [Topic]
}

struct BundleTopicRepository: TopicRepository {
    func topics(for level: Level) throws -> [Topic] {
        guard let url = Bundle.main.url(forResource: "\(level.rawValue)_topics",
                                        withExtension: "json") else {
            return []
        }
        let data = try Data(contentsOf: url)
        return try JSONDecoder().decode([Topic].self, from: data)
    }
}

/// Усі теми всіх рівнів за id — для посилань «Повторити тему» з практики
enum TopicIndex {
    private static let all: [String: Topic] = {
        var dict: [String: Topic] = [:]
        let repository = BundleTopicRepository()
        for level in Level.allCases {
            for topic in (try? repository.topics(for: level)) ?? [] { dict[topic.id] = topic }
        }
        return dict
    }()

    static func topic(_ id: String) -> Topic? { all[id] }
}
