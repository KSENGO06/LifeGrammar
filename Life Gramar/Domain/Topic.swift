import Foundation

struct Topic: Identifiable, Codable, Hashable {
    let id: String
    let number: Int
    let title: String
    let coverImage: String
}
