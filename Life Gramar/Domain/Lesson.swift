import Foundation

// MARK: - Урок = вміст однієї теми: правила + вправи
// Структура повторює JSON-файли a1_01.json … a1_34.json.
// Decodable — бо ми тільки ЧИТАЄМО ці файли, нічого назад не зберігаємо.

struct Lesson: Decodable {
    let id: String
    let number: Int
    let title: String
    let rules: Rules
    let exercises: Exercises
}

// MARK: - Правила

struct Rules: Decodable {
    let intro: String                 // «Головна ідея»
    let introBlocks: [LessonBlock]    // таблиця під головною ідеєю (якщо є)
    let sections: [RuleSection]       // Правило 1, 2…, помилки, діалог, слова
}

struct RuleSection: Decodable {
    let kind: String        // "rule" | "mistakes" | "dialogue" | "words" | "note"
    let title: String
    let subtitle: String?
    let blocks: [LessonBlock]
    let words: [String]?    // тільки для kind == "words"
}

/// Один «шматочок» тексту всередині розділу.
/// Замість п'яти різних типів — одна структура з опційними полями:
/// для кожного `type` заповнені лише потрібні поля. Так простіше декодувати.
struct LessonBlock: Decodable {
    let type: String        // "text" | "bullets" | "numbered" | "table" | "check" | "dialogue"
    let text: String?
    let items: [String]?
    let columns: [String]?
    let rows: [[String]]?
    let question: String?
    let options: [String]?
    let answer: String?
    let lines: [DialogueLine]?
}

struct DialogueLine: Decodable {
    let speaker: String?
    let text: String
}

// MARK: - Вправи (три рівні)

struct Exercises: Decodable {
    let choose: ChooseExercise   // Level 1
    let type: TypeExercise       // Level 2
    let build: BuildExercise     // Level 3
    let transform: TransformExercise?   // Level 4 — тільки з B1 (в A1/A2 його немає → nil)
}

struct ChooseExercise: Decodable {
    let instruction: String
    let items: [ChooseItem]
}

struct ChooseItem: Decodable, Identifiable {
    let number: Int
    let hint: String
    let sentence: String?        // nil, коли вибираємо ціле речення (тема 33)
    let options: [String]
    let answer: String
    let explanation: String
    /// id теми для посилання «Повторити тему» (є лише в практиці рівня)
    let topic: String?
    var id: Int { number }
}

struct TypeExercise: Decodable {
    let instruction: String
    let context: String?
    let lines: [DialogueLine]
    let answers: [TypeAnswer]
    let note: String?
}

struct TypeAnswer: Decodable, Identifiable {
    let number: Int
    let answer: String
    let alsoAccepted: [String]
    let hint: String
    /// id теми для посилання «Повторити тему» (є лише в практиці рівня)
    let topic: String?
    var id: Int { number }
}

struct BuildExercise: Decodable {
    let instruction: String
    let items: [BuildItem]
}

struct BuildItem: Decodable, Identifiable {
    let number: Int
    let ukrainian: String
    let words: [String]
    let extra: String
    let answer: String
    var id: Int { number }
}

// MARK: - Level 4 · Rephrase (з B1)

struct TransformExercise: Decodable {
    let instruction: String
    let items: [TransformItem]
}

struct TransformItem: Decodable, Identifiable {
    let number: Int
    let original: String      // вихідне речення
    let keyWord: String       // слово, яке треба використати (НЕ змінювати)
    let before: String        // початок нового речення
    let after: String         // кінець нового речення
    let answer: String        // що вписати в пропуск
    let alsoAccepted: [String]
    let explanation: String
    var id: Int { number }
}
