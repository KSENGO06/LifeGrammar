import Foundation

enum Level: String, CaseIterable, Identifiable, Codable {
    case a1, a2, b1, b1plus, b2, c1
    
    var id: String { rawValue }
    /// Порядковий номер рівня: A1 = 0 … C1 = 5
    var order: Int { Self.allCases.firstIndex(of: self) ?? 0 }
    var code: String {
        switch self {
        case .b1plus: return "B1+"
        default: return rawValue.uppercased()
        }
    }
    
    var title: String {
        switch self {
        case .a1: return "Початковий"
        case .a2: return "Елементарний"
        case .b1: return "Середній"
        case .b1plus: return "Середній плюс"
        case .b2: return "Вище середнього"
        case .c1: return "Просунутий"
        }
    }
}
