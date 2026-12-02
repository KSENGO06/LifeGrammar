import SwiftUI

/// Спільний фон усіх екранів: кремовий колір і ледь помітні
/// граматичні слова по краях. Змінити слова чи колір — лише тут.
struct GrammarBackground: View {
    private static let words: [(text: String, x: CGFloat, y: CGFloat)] = [
        ("the", 0.16, 0.055),
        ("have been", 0.50, 0.040),
        ("will", 0.84, 0.055),
        ("would", 0.90, 0.40),
        ("if", 0.86, 0.95),
        ("was", 0.50, 0.975),
        ("a / an", 0.16, 0.95),
        ("been", 0.09, 0.40),
    ]

    var body: some View {
        ZStack {
            AppColor.cream
            GeometryReader { geo in
                ForEach(Self.words, id: \.text) { word in
                    Text(word.text)
                        .font(AppFont.title(32))
                        .foregroundStyle(AppColor.wordTint)
                        .fixedSize()
                        .position(x: geo.size.width * word.x,
                                  y: geo.size.height * word.y)
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

extension View {
    /// Кремовий фон зі словами — замість .background(AppColor.cream)
    func appBackground() -> some View {
        background { GrammarBackground() }
    }
}
