import Foundation
import Observation

/// Збережені шпаргалки (⭐): id тем у UserDefaults
@Observable
final class FavoritesStore {
    static let shared = FavoritesStore()

    private(set) var topicIDs: [String]   // нові — першими
    @ObservationIgnored private let defaults = UserDefaults.standard
    private static let key = "favorites.v1"

    private init() {
        topicIDs = defaults.stringArray(forKey: Self.key) ?? []
    }

    func contains(_ topicID: String) -> Bool { topicIDs.contains(topicID) }

    func toggle(_ topicID: String) {
        if let index = topicIDs.firstIndex(of: topicID) {
            topicIDs.remove(at: index)
        } else {
            topicIDs.insert(topicID, at: 0)
        }
        defaults.set(topicIDs, forKey: Self.key)
    }
}
