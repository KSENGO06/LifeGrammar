import Foundation

/// Збирає питання з уроків: для «Моїх помилок», розминки і тесту на рівень.
enum QuizFactory {

    // MARK: - Питання з окремих завдань

    static func choice(_ item: ChooseItem, topicID: String) -> QuizQuestion {
        QuizQuestion(id: "\(topicID)|1|\(item.number)", topicID: topicID, kind: .choice,
                     prompt: item.sentence ?? "Обери правильний варіант",
                     subtitle: item.hint, options: item.options,
                     accepted: [item.answer], explanation: item.explanation)
    }

    /// Пропуск із «Впиши»: інші пропуски в рядку заповнюємо правильними відповідями
    static func typed(from exercise: TypeExercise, number: Int, topicID: String) -> QuizQuestion? {
        guard let answer = exercise.answers.first(where: { $0.number == number }) else { return nil }
        let accepted = [answer.answer] + answer.alsoAccepted
        let hasGaps = exercise.lines.contains { $0.text.contains("___") }

        if !hasGaps {
            // тема, де переписуємо ціле речення
            let text = exercise.lines.indices.contains(number - 1) ? exercise.lines[number - 1].text : ""
            return QuizQuestion(id: "\(topicID)|2|\(number)", topicID: topicID, kind: .typed,
                                prompt: text, subtitle: "Напиши речення правильно",
                                options: [], accepted: accepted, explanation: answer.hint)
        }

        guard let line = exercise.lines.first(where: { $0.text.contains("(\(number))") }) else { return nil }
        let regex = try! Regex(#"\((\d+)\)\s*_{3,}"#)
        let prompt = line.text.replacing(regex) { (match: Regex<AnyRegexOutput>.Match) -> String in
            let n = match.output[1].substring.flatMap { Int($0) } ?? 0
            if n == number { return "___" }
            return exercise.answers.first { $0.number == n }?.answer ?? "___"
        }
        .replacingOccurrences(of: "**", with: "")

        return QuizQuestion(id: "\(topicID)|2|\(number)", topicID: topicID, kind: .typed,
                            prompt: prompt, subtitle: "Впиши пропущене",
                            options: [], accepted: accepted, explanation: answer.hint)
    }

    static func build(_ item: BuildItem, topicID: String) -> QuizQuestion {
        QuizQuestion(id: "\(topicID)|3|\(item.number)", topicID: topicID, kind: .typed,
                     prompt: item.ukrainian, subtitle: "Переклади англійською",
                     options: [], accepted: [item.answer], explanation: "")
    }

    static func transform(_ item: TransformItem, topicID: String) -> QuizQuestion {
        QuizQuestion(id: "\(topicID)|4|\(item.number)", topicID: topicID, kind: .typed,
                     prompt: "\(item.before) ___ \(item.after)",
                     subtitle: "\(item.original)  ·  слово \(item.keyWord)",
                     options: [],
                     // перша — сам пропуск; далі й ціле речення теж зараховується
                     accepted: ([item.answer] + item.alsoAccepted)
                        + ([item.answer] + item.alsoAccepted).map { "\(item.before) \($0) \(item.after)" },
                     explanation: item.explanation)
    }

    // MARK: - Тест на рівень

    /// По 4 питання з кожного рівня — з банку зі святами, містами і нашими героями
    static func placementQuestions() -> [QuizQuestion] {
        PlacementBank.questions(perLevel: 4)
    }

    /// Рівень рахуємо «з одним промахом»: один невдалий рівень посеред тесту — це випадковість
    /// (неуважність, вгадали не те), а не межа знань.
    /// • рівень зараховано, якщо правильних ≥ 3 із 4;
    /// • два невдалі рівні ПІДРЯД → рекомендуємо перший із них (там і є межа);
    /// • два невдалі рівні з успішним між ними → рекомендуємо другий (перший був випадковістю);
    /// • лише один невдалий рівень або жодного → рекомендуємо найвищий рівень тесту.
    /// Приклад: A1 4/4, A2 4/4, B1 2/4, B1+ 3/4, B2 2/4, C1 3/4 → B2.
    static func placementLevel(answers: [String: Bool], questions: [QuizQuestion]) -> Level {
        var firstFail: Level?
        var previousFailed = false
        var lastTested: Level = .a1
        for level in Level.allCases {
            let levelQuestions = questions.filter { ProgressStore.level(forTopicID: $0.topicID) == level }
            guard !levelQuestions.isEmpty else { continue }
            lastTested = level
            let correct = levelQuestions.filter { answers[$0.id] == true }.count
            let passed = correct * 4 >= levelQuestions.count * 3   // ≥ 75%
            if passed {
                previousFailed = false
                continue
            }
            if let firstFail {
                return previousFailed ? firstFail : level
            }
            firstFail = level
            previousFailed = true
        }
        return lastTested
    }

    // MARK: - Розминка дня

    /// 5 питань із тем, які людина вже відкривала. Протягом дня — ті самі.
    static func warmUpQuestions(count: Int = 5) -> [QuizQuestion] {
        var ids = Array(ProgressStore.shared.openedTopics).sorted()
        if ids.isEmpty {
            let start = Level(rawValue: UserDefaults.standard.string(forKey: "placement.level") ?? "") ?? .a1
            ids = topics(start).prefix(3).map(\.id)
        }
        let day = Calendar.current.ordinality(of: .day, in: .era, for: .now) ?? 0
        var generator = SeededGenerator(seed: UInt64(day))
        ids.shuffle(using: &generator)

        var pool: [QuizQuestion] = []
        for id in ids.prefix(8) {
            guard let level = ProgressStore.level(forTopicID: id),
                  let topic = topics(level).first(where: { $0.id == id }),
                  let lesson = lesson(topic) else { continue }
            pool += lesson.exercises.choose.items
                .filter { $0.sentence != nil }
                .map { choice($0, topicID: id) }
        }
        pool.shuffle(using: &generator)
        return Array(pool.prefix(count))
    }

    // MARK: - Завантаження

    private static func topics(_ level: Level) -> [Topic] {
        (try? BundleTopicRepository().topics(for: level)) ?? []
    }

    private static func lesson(_ topic: Topic) -> Lesson? {
        try? BundleLessonRepository().lesson(for: topic)
    }
}

/// Генератор з «зерном»: та сама дата → ті самі питання
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed &+ 0x9E37_79B9_7F4A_7C15 }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
