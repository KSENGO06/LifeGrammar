import Observation

@Observable
final class TopicListViewModel {
    let level: Level
    private(set) var topics: [Topic] = []
    private(set) var errorMessage: String?
    // true після першого завантаження — щоб не показувати «coming soon», поки ще вантажимо
    private(set) var isLoaded = false
    private let repository: TopicRepository

    init(level: Level, repository: TopicRepository = BundleTopicRepository()) {
        self.level = level
        self.repository = repository
    }

    func load() {
        do {
            topics = try repository.topics(for: level).sorted { $0.number < $1.number }
        } catch {
            errorMessage = "Не вдалося завантажити теми"
            print("❌ \(level.code) topics:", error)   // у консолі видно, де помилка в JSON
        }
        isLoaded = true
    }
}
