import SwiftUI

extension Color {
    init(hex: UInt) {
        self.init(red:   Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8)  & 0xFF) / 255,
                  blue:  Double(hex & 0xFF) / 255)
    }
}

enum AppColor {
    static let cream  = Color(hex: 0xF3EADF)   // фон екрана — темніший за картки
    static let card   = Color(hex: 0xFAF5EE)   // картка — як тло обкладинок
    static let accent = Color(hex: 0xE96A3A)
    static let accentDeep = Color(hex: 0xC9532A) // помаранчевий для тексту на кремовому
    static let ink    = Color(hex: 0x2A2420)
    static let muted  = Color(hex: 0x6B5A4F)
    static let line   = Color(hex: 0xE5D8C9)   // рамка трохи помітніша

    /// Ледь помітні слова на фоні (GrammarBackground)
    static let wordTint = Color(hex: 0xC9532A).opacity(0.16)
    /// М'якші зелений і червоний для перевірки відповідей
    static let correct = Color(hex: 0x3D7A4E)
    static let wrong   = Color(hex: 0xB8432E)
}

enum AppFont {
    /// Заголовки — Lora курсивом (теплий «книжковий» стиль)
    static func title(_ size: CGFloat, bold: Bool = false) -> Font {
        .custom(bold ? "Lora-BoldItalic" : "Lora-SemiBoldItalic", size: size)
    }

    /// Текст — Rubik. Для кожної товщини свій файл, тож беремо точну назву (PostScript name).
    static func body(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .custom(rubikName(for: weight), size: size)
    }

    private static func rubikName(for weight: Font.Weight) -> String {
        switch weight {
        case .bold, .heavy, .black: "Rubik-Bold"
        case .semibold: "Rubik-SemiBold"
        case .medium: "Rubik-Medium"
        default: "Rubik-Regular"
        }
    }
}
