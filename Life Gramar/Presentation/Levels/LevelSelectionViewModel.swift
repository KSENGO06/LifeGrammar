import Observation

@Observable
final class LevelSelectionViewModel {
    private(set) var topicCounts: [Level: Int] = [:]
    private let repository: TopicRepository
    
    init(repository: TopicRepository = BundleTopicRepository()) {
        self.repository = repository
    }
    
    func load() {
        for lever in Level.allCases {
            topicCounts[lever] = (try? repository.topics(for: lever).count) ?? 0
        }
    }
    func count(for level: Level) -> Int {topicCounts[level] ?? 0}
}
