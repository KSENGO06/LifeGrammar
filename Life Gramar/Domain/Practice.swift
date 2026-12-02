import Foundation

// MARK: - «Практика рівня»: вправи на всю граматику рівня
// Файли Resources/a1_practice.json, a2_practice.json…
// Розділи: тест, історія з вибором, текст з пропусками, речення, переклад.
// Книжки — окремо, у вкладці «Книжки» (LibraryView).

struct LevelPractice: Decodable {
    let level: String
    let tests: [PracticeEntry<ChooseExercise>]
    let texts: [PracticeEntry<TypeExercise>]
    let sentences: [PracticeEntry<TypeExercise>]
    let translations: [PracticeEntry<TranslationExercise>]
    /// Великі історії: натискаєш на пропуск → меню з варіантами
    let choiceStories: [PracticeEntry<MenuTextExercise>]

    private enum CodingKeys: String, CodingKey {
        case level, tests, texts, sentences, translations, choiceStories
    }

    func sets(for kind: PracticeKind) -> [PracticeSet] {
        switch kind {
        case .test:
            return tests.map { PracticeSet(id: $0.id, title: $0.title, subtitle: $0.subtitle, content: .choose($0.exercise)) }
        case .choiceStory:
            return choiceStories.map { PracticeSet(id: $0.id, title: $0.title, subtitle: $0.subtitle, content: .menu($0.exercise)) }
        case .text:
            return texts.map { PracticeSet(id: $0.id, title: $0.title, subtitle: $0.subtitle, content: .type($0.exercise)) }
        case .sentences:
            return sentences.map { PracticeSet(id: $0.id, title: $0.title, subtitle: $0.subtitle, content: .type($0.exercise)) }
        case .translation:
            return translations.map { PracticeSet(id: $0.id, title: $0.title, subtitle: $0.subtitle, content: .translate($0.exercise)) }
        }
    }
}

/// Одна вправа розділу: назва, підзаголовок і сам вміст
struct PracticeEntry<Content: Decodable>: Decodable {
    let id: String
    let title: String
    let subtitle: String
    let exercise: Content
}

// MARK: Переклад: українське речення → англійською (кілька правильних варіантів)

struct TranslationExercise: Decodable {
    let instruction: String
    let items: [TranslationItem]
}

struct TranslationItem: Decodable, Identifiable {
    let number: Int
    let ukrainian: String
    let answer: String
    let alsoAccepted: [String]
    let hint: String
    /// id теми, до якої належить речення → посилання «Повторити тему»
    let topic: String?
    var id: Int { number }

    /// Діалог «— Я голодний. — Я теж!»: відповідати можна лише репліку або обидві
    var isDialogue: Bool { ukrainian.components(separatedBy: "—").count > 2 }
    /// Якщо в підказці йдеться про артиклі — a / the перевіряємо суворо
    var strictArticles: Bool {
        let h = hint.lowercased()
        return h.contains("артикл") || h.range(of: #"\*\*(a|an|the)\b"#, options: .regularExpression) != nil
    }
}

// MARK: Книжки Life Grammar Stories (story_book1.json…) — вкладка «Книжки»
// Сама книжка — HTML-файл `html` у бандлі (гортання, граматика, прогрес).

struct StoryBook: Decodable, Identifiable {
    let id: String
    let number: Int
    let title: String
    let subtitle: String
    let level: String          // «A1–A2» — для показу
    let levels: [String]       // ["a1", "a2"] — для фільтра за рівнем
    let cover: String          // обкладинка в Assets
    let html: String           // book2_varenyky → book2_varenyky.html
    let chapterCount: Int
    let practise: [String]     // яку граматику тренує
}

// MARK: Історія з вибором: текст із пропусками, у кожному пропуску — меню варіантів

struct MenuTextExercise: Decodable {
    let instruction: String
    let context: String?
    let lines: [DialogueLine]   // «Today (1) ___ a very important day…»
    let gaps: [MenuGap]
}

struct MenuGap: Decodable, Identifiable {
    let number: Int
    let options: [String]
    let answer: String
    let explanation: String
    let topic: String?
    var id: Int { number }
}

// MARK: Для екранів

enum PracticeKind: String, CaseIterable, Identifiable {
    case test, choiceStory, text, sentences, translation
    var id: String { rawValue }

    var title: String {
        switch self {
        case .test: return "Тест"
        case .choiceStory: return "Історія з вибором"
        case .text: return "Текст з пропусками"
        case .sentences: return "Речення"
        case .translation: return "Переклад"
        }
    }

    var subtitle: String {
        switch self {
        case .test: return "Обери правильну відповідь"
        case .choiceStory: return "Натискай на пропуск і обирай варіант"
        case .text: return "Постав слова в правильну форму"
        case .sentences: return "Впиши правильну граматичну форму"
        case .translation: return "Переклади речення англійською"
        }
    }

    var icon: String {
        switch self {
        case .test: return "checklist"
        case .choiceStory: return "list.bullet.rectangle.portrait"
        case .text: return "doc.text"
        case .sentences: return "text.cursor"
        case .translation: return "character.bubble"
        }
    }
}

struct PracticeSet: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let content: Content
    var cover: String? = nil

    enum Content {
        case choose(ChooseExercise)
        case type(TypeExercise)
        case translate(TranslationExercise)
        case menu(MenuTextExercise)
    }
}
