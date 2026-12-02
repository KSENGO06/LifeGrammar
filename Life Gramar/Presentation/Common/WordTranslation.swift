import SwiftUI
import Translation

/// Переклад слова по натисканню: натиснув англійське слово → угорі з'являється
/// «word — переклад». Перекладає вбудований перекладач Apple (без інтернету
/// після першого завантаження мовного пакета, безкоштовно).
@Observable
final class WordTranslator {
    static let shared = WordTranslator()

    private(set) var word: String?
    var translation: String?
    private(set) var requestID = 0
    /// Яке саме слово підсвітити (у правилах однакових слів багато)
    private(set) var selectedKey: String?

    func lookup(_ raw: String, key: String? = nil) {
        let clean = raw.replacingOccurrences(of: "**", with: "")
            .trimmingCharacters(in: .punctuationCharacters.union(.symbols).union(.whitespaces))
        guard !clean.isEmpty, !clean.contains("___"),
              clean.range(of: "[A-Za-z]", options: .regularExpression) != nil else { return }
        word = clean
        selectedKey = key
        translation = nil
        requestID += 1
    }

    func dismiss() {
        word = nil
        selectedKey = nil
        translation = nil
    }

    func isSelected(_ raw: String) -> Bool {
        guard let word else { return false }
        return raw.replacingOccurrences(of: "**", with: "")
            .trimmingCharacters(in: .punctuationCharacters.union(.symbols).union(.whitespaces)) == word
    }
}

/// Англійське речення, де кожне слово можна натиснути
struct TappableSentence: View {
    let text: String
    var font: Font = AppFont.body(16)
    var color: Color = AppColor.ink
    private let translator = WordTranslator.shared

    var body: some View {
        FlowLayout(spacing: 4) {
            ForEach(Array(words.enumerated()), id: \.offset) { _, word in
                TappableWord(word: word, font: font, color: color)
            }
        }
    }

    private var words: [String] {
        text.replacingOccurrences(of: "**", with: "").split(separator: " ").map(String.init)
    }
}

/// Одне слово, яке можна натиснути
struct TappableWord: View {
    let word: String
    var font: Font = AppFont.body(16)
    var color: Color = AppColor.ink
    private let translator = WordTranslator.shared

    var body: some View {
        Text(word)
            .font(font)
            .foregroundStyle(color)
            .background(translator.isSelected(word) ? AppColor.accent.opacity(0.2) : .clear,
                        in: .rect(cornerRadius: 4))
            .contentShape(.rect)
            .onTapGesture { translator.lookup(word) }
    }
}

// MARK: - Плашка з перекладом угорі екрана

struct WordTranslationModifier: ViewModifier {
    private let translator = WordTranslator.shared
    @State private var showSystemSheet = false

    func body(content: Content) -> some View {
        if #available(iOS 18.0, *) {
            content
                .overlay(alignment: .top) { bubble }
                .animation(.spring(duration: 0.3), value: translator.word)
                .modifier(SessionTranslator())
                .onDisappear { translator.dismiss() }
        } else {
            // iOS 17: системне вікно перекладу
            content
                .translationPresentation(isPresented: $showSystemSheet, text: translator.word ?? "")
                .onChange(of: translator.requestID) { showSystemSheet = true }
        }
    }

    @ViewBuilder
    private var bubble: some View {
        if let word = translator.word {
            HStack(spacing: 10) {
                Text(word)
                    .font(AppFont.body(16, weight: .semibold))
                    .foregroundStyle(AppColor.ink)
                Text("—").foregroundStyle(AppColor.muted)
                if let translation = translator.translation {
                    Text(translation)
                        .font(AppFont.body(16))
                        .foregroundStyle(AppColor.accentDeep)
                } else {
                    ProgressView().tint(AppColor.accent)
                }
                Spacer(minLength: 0)
                Button { translator.dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(AppColor.muted)
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel("Закрити переклад")
            }
            .padding(.leading, 16)
            .padding(.trailing, 6)
            .padding(.vertical, 6)
            .background(AppColor.card, in: .capsule)
            .overlay { Capsule().stroke(AppColor.accent.opacity(0.4), lineWidth: 1) }
            .shadow(color: AppColor.ink.opacity(0.15), radius: 10, y: 4)
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .transition(.move(edge: .top).combined(with: .opacity))
            // сама ховається через 5 секунд
            .task(id: translator.requestID) {
                try? await Task.sleep(for: .seconds(5))
                if !Task.isCancelled { translator.dismiss() }
            }
            .accessibilityElement(children: .combine)
        }
    }
}

@available(iOS 18.0, *)
private struct SessionTranslator: ViewModifier {
    private let translator = WordTranslator.shared
    @State private var configuration: TranslationSession.Configuration?

    func body(content: Content) -> some View {
        content
            .onChange(of: translator.requestID) {
                if configuration == nil {
                    configuration = .init(source: Locale.Language(identifier: "en"),
                                          target: Locale.Language(identifier: "uk"))
                } else {
                    configuration?.invalidate()
                }
            }
            .translationTask(configuration) { session in
                guard let word = await MainActor.run(body: { translator.word }) else { return }
                let result: String
                do {
                    result = try await session.translate(word).targetText
                } catch {
                    result = "переклад недоступний"
                }
                await MainActor.run { translator.translation = result }
            }
    }
}

extension View {
    /// Додає переклад слів по натисканню (плашка вгорі)
    func wordTranslation() -> some View {
        modifier(WordTranslationModifier())
    }
}

// MARK: - Переклад у звичайному тексті з **жирним** (правила, пояснення)

/// Як Text(markdown:), але кожне англійське слово можна натиснути:
/// воно підсвічується, а вгорі з'являється переклад.
/// Працює разом із .translatableLinks() на батьківському view.
struct TranslatableText: View {
    let markdown: String
    @State private var viewID = UUID().uuidString
    private let translator = WordTranslator.shared

    var body: some View {
        Text(Self.attributed(markdown, viewID: viewID, selectedKey: translator.selectedKey))
    }

    static func attributed(_ markdown: String, viewID: String, selectedKey: String?) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        var text = (try? AttributedString(markdown: markdown, options: options)) ?? AttributedString(markdown)
        let isLatin: (Character) -> Bool = { $0.isASCII && $0.isLetter }
        var i = text.characters.startIndex
        var number = 0
        while i < text.characters.endIndex {
            guard isLatin(text.characters[i]) else {
                i = text.characters.index(after: i)
                continue
            }
            var j = i
            while j < text.characters.endIndex,
                  isLatin(text.characters[j]) || text.characters[j] == "'" || text.characters[j] == "’" {
                j = text.characters.index(after: j)
            }
            let word = String(text.characters[i..<j])
            let key = "\(viewID)-\(number)"
            number += 1
            if let encoded = word.addingPercentEncoding(withAllowedCharacters: .alphanumerics),
               let url = URL(string: "lgword://t?w=\(encoded)&k=\(key)") {
                text[i..<j].link = url
            }
            if key == selectedKey {
                text[i..<j].backgroundColor = AppColor.accent.opacity(0.25)
            }
            i = j
        }
        return text
    }
}

extension View {
    /// Натискання на англійські слова з Text(translatable:) → плашка з перекладом
    func translatableLinks() -> some View {
        self
            .tint(AppColor.ink)   // слова-посилання виглядають як звичайний текст
            .environment(\.openURL, OpenURLAction { url in
                let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
                guard url.scheme == "lgword",
                      let word = items.first(where: { $0.name == "w" })?.value else {
                    return .systemAction
                }
                WordTranslator.shared.lookup(word, key: items.first(where: { $0.name == "k" })?.value)
                return .handled
            })
            .wordTranslation()
    }
}
