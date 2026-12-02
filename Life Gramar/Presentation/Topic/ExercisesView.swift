import Foundation
import SwiftUI

// Вкладка «Exercises»: вгорі кнопки 1 · 2 · 3, під ними — лише вибраний рівень.
// Логіка кожного рівня однакова:
//   1) користувач відповідає на ВСІ 10 завдань — без підказок;
//   2) кнопка Check стає активною, коли відповіді є всюди;
//   3) після Check: підсумок «правильно / помилки» і під кожним завданням —
//      зелене «Правильно!» або червоне пояснення, чому ні і як має бути.

struct ExercisesView: View {
    let exercises: Exercises
    /// id теми — щоб записати прогрес (a1-01, b1-13…)
    var topicID: String = ""
    @State private var level = 1     // який рівень зараз відкритий
    private let progress = ProgressStore.shared
    @AppStorage("settings.haptics") private var hapticsOn = true

    private var exerciseCount: Int { exercises.transform == nil ? 3 : 4 }

    var body: some View {
        VStack(spacing: 0) {
            levelPicker
            Text("💡 Натисни на англійське слово — угорі з'явиться переклад. Варіант чи плитку — затисни.")
                .font(AppFont.body(12))
                .foregroundStyle(AppColor.muted)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.bottom, 4)
            ScrollView {
                Group {
                    switch level {
                    case 1: ChooseLevelView(exercise: exercises.choose)
                    case 2: TypeLevelView(exercise: exercises.type)
                    case 3: BuildLevelView(exercise: exercises.build)
                    default:
                        if let transform = exercises.transform {
                            TransformLevelView(exercise: transform)
                        }
                    }
                }
                .padding(20)
                .id(level)   // новий рівень = нова вправа, скрол на початок
                // кожна вправа після Check повідомляє результат → записуємо прогрес
                // помилки → у «Повторення»
                .environment(\.mistakesFound, { [id = topicID] questions in
                    ReviewStore.shared.add(questions.map { $0.withTopic(id) })
                })
                .environment(\.exerciseChecked, { [id = topicID, count = exerciseCount, haptics = hapticsOn] number, correct, total in
                    ProgressStore.shared.recordExercise(topicID: id, exercise: number,
                                                        exerciseCount: count,
                                                        correct: correct, total: total)
                    if haptics {
                        // усе правильно — «успіх», є помилки — легке «попередження»
                        UINotificationFeedbackGenerator()
                            .notificationOccurred(correct == total ? .success : .warning)
                    }
                })
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .translatableLinks()   // переклад слів: у реченнях, поясненнях, правильних відповідях
    }

    /// Назви вправ замість цифр 1 · 2 · 3 · 4
    private static let levelNames = ["Вибір", "Впиши", "Збери", "Перефразуй"]

    /// Перемикач вправ: «Вибір · Впиши · Збери · Перефразуй»
    private var levelPicker: some View {
        HStack(spacing: 8) {
            ForEach(1...(exercises.transform == nil ? 3 : 4), id: \.self) { number in
                let isOn = level == number
                Button {
                    level = number
                } label: {
                    let done = progress.isExerciseDone(topicID: topicID, exercise: number)
                    Text((done ? "✓ " : "") + Self.levelNames[number - 1])
                        .font(AppFont.body(14, weight: .semibold))
                        .foregroundStyle(isOn ? .white : AppColor.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(isOn ? AppColor.accent : AppColor.card, in: .capsule)
                        .overlay {
                            Capsule().stroke(AppColor.line, lineWidth: isOn ? 0 : 1)
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }
}

// MARK: - Спільні шматочки для всіх рівнів

struct LevelHeader: View {
    let level: Int
    let name: String
    let instruction: String
    /// Свій заголовок замість «Вправа N · …» (для «Практики рівня»)
    var title: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title ?? "Вправа \(level) · \(name)")
                .font(AppFont.title(22))
                .foregroundStyle(AppColor.ink)
            Text(instruction)
                .font(AppFont.body(14))
                .italic()
                .foregroundStyle(AppColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Зелене «Правильно!» або червоне «чому ні + як правильно» під завданням.
struct FeedbackView: View {
    let isCorrect: Bool
    let correctAnswer: String
    let explanation: String
    /// Примітка під «Правильно!» — напр. «Перевір написання: people»
    var note: String? = nil
    /// Тема, до якої належить завдання: при помилці — посилання «Повторити тему»
    var topicID: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if isCorrect {
                Label("Правильно!", systemImage: "checkmark.circle.fill")
                    .font(AppFont.body(14, weight: .semibold))
                    .foregroundStyle(AppColor.correct)
                if let note {
                    TranslatableText(markdown: note)
                        .font(AppFont.body(14))
                        .foregroundStyle(AppColor.ink)
                        .tint(AppColor.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Label("Неправильно", systemImage: "xmark.circle.fill")
                    .font(AppFont.body(14, weight: .semibold))
                TranslatableText(markdown: "Правильно: " + (correctAnswer.contains("**") ? correctAnswer : "**\(correctAnswer)**"))
                    .font(AppFont.body(14))
                if !explanation.isEmpty {
                    // правило — окремим рядком, іншим кольором, щоб не зливалося з відповіддю
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Image(systemName: "lightbulb.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(AppColor.accent)
                        TranslatableText(markdown: explanation)
                            .font(AppFont.body(14))
                            .foregroundStyle(AppColor.ink)
                            .tint(AppColor.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, 4)
                }
                if let topicID, let topic = TopicIndex.topic(topicID) {
                    NavigationLink { TopicDetailView(topic: topic) } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "book.fill")
                                .font(.system(size: 12))
                            Text("Повторити тему: \(topic.title)")
                                .font(AppFont.body(13, weight: .semibold))
                                .multilineTextAlignment(.leading)
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .bold))
                        }
                        .foregroundStyle(AppColor.accentDeep)
                        .padding(.vertical, 7)
                        .padding(.horizontal, 10)
                        .background(AppColor.card, in: .capsule)
                        .overlay { Capsule().stroke(AppColor.line, lineWidth: 1) }
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }
            }
        }
        .foregroundStyle(AppColor.wrong)
        .tint(AppColor.wrong)   // слова-посилання того ж кольору, що й текст
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background((isCorrect ? AppColor.correct : AppColor.wrong).opacity(0.08),
                    in: .rect(cornerRadius: 10))
    }
}

/// Кнопка Check / Try again + лічильник «відповіли 7 з 10» + підсумок.
struct CheckBar: View {
    let answered: Int
    let total: Int
    let correct: Int
    let isChecked: Bool
    let onCheck: () -> Void
    let onReset: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if isChecked {
                // Підсумок
                HStack(spacing: 16) {
                    Label("\(correct) правильно", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(AppColor.correct)
                    Label("\(total - correct) помилок", systemImage: "xmark.circle.fill")
                        .foregroundStyle(AppColor.wrong)
                }
                .font(AppFont.body(16, weight: .bold))
                Text(correct == total ? "Без жодної помилки! 🎉" : "Прогорни вгору: під кожним завданням пояснення.")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColor.muted)

                Button("Ще раз", action: onReset)
                    .buttonStyle(.bordered)
                    .tint(AppColor.accent)
            } else {
                Text("Відповіли: \(answered) з \(total)")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColor.muted)
                Button("Перевірити", action: onCheck)
                    .buttonStyle(.borderedProminent)
                    .tint(AppColor.accent)
                    .disabled(answered < total)   // поки не всі відповіді — кнопка сіра
            }
        }
        .cardStyle()
    }
}

// MARK: - Кнопки з варіантами для «Швидкої перевірки» в Rules
// (там відповідь видно одразу — це міні-перевірка, не вправа)

struct OptionButtons: View {
    let options: [String]
    let answer: String
    @Binding var picked: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(options, id: \.self) { option in
                Button {
                    if picked == nil { picked = option }
                } label: {
                    OptionLabel(text: option, fill: fill(for: option), isSelected: false)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func fill(for option: String) -> Color {
        guard let picked else { return AppColor.card }
        if option == answer { return AppColor.correct.opacity(0.18) }
        if option == picked { return AppColor.wrong.opacity(0.15) }
        return AppColor.card
    }
}

/// Як виглядає один варіант відповіді.
struct OptionLabel: View {
    let text: String
    let fill: Color
    let isSelected: Bool

    var body: some View {
        Text(markdown: text)
            .font(AppFont.body(15, weight: .medium))
            // довге натискання на варіант — переклад
            .simultaneousGesture(LongPressGesture(minimumDuration: 0.4).onEnded { _ in
                WordTranslator.shared.lookup(text)
            })
            .foregroundStyle(AppColor.ink)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .background(fill, in: .rect(cornerRadius: 10))
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .stroke(isSelected ? AppColor.accent : AppColor.line,
                            lineWidth: isSelected ? 2 : 1)
            }
    }
}

// MARK: - Level 1 · Choose

struct ChooseLevelView: View {
    @Environment(\.exerciseChecked) private var exerciseChecked
    @Environment(\.mistakesFound) private var mistakesFound
    let exercise: ChooseExercise
    var title: String? = nil
    // номер завдання → вибраний варіант
    @State private var picked: [Int: String] = [:]
    @State private var isChecked = false

    private var correctCount: Int {
        exercise.items.filter { picked[$0.number] == $0.answer }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            LevelHeader(level: 1, name: "Вибір", instruction: exercise.instruction, title: title)

            ForEach(exercise.items) { item in
                itemCard(item)
            }

            CheckBar(answered: picked.count, total: exercise.items.count,
                     correct: correctCount, isChecked: isChecked,
                     onCheck: {
                         isChecked = true
                         exerciseChecked(1, correctCount, exercise.items.count)
                         mistakesFound(exercise.items.filter { picked[$0.number] != $0.answer }
                             .map { QuizFactory.choice($0, topicID: "") })
                     },
                     onReset: { picked = [:]; isChecked = false })
        }
    }

    private func itemCard(_ item: ChooseItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("\(item.number) · \(item.hint)")
                .font(AppFont.body(12, weight: .bold))
                .foregroundStyle(AppColor.accent)
            if let sentence = item.sentence {
                // натисни слово — побачиш переклад
                TappableSentence(text: sentence, font: AppFont.body(16, weight: .semibold))
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(item.options, id: \.self) { option in
                    Button {
                        // до перевірки вибір можна змінювати скільки завгодно
                        if !isChecked { picked[item.number] = option }
                    } label: {
                        OptionLabel(text: option,
                                    fill: fill(option, in: item),
                                    isSelected: picked[item.number] == option)
                    }
                    .buttonStyle(.plain)
                }
            }

            if isChecked {
                FeedbackView(isCorrect: picked[item.number] == item.answer,
                             correctAnswer: item.answer,
                             explanation: item.explanation,
                             topicID: item.topic)
            }
        }
        .cardStyle()
    }

    /// Кольори з'являються лише після Check
    private func fill(_ option: String, in item: ChooseItem) -> Color {
        guard isChecked else { return AppColor.card }
        if option == item.answer { return AppColor.correct.opacity(0.18) }
        if option == picked[item.number] { return AppColor.wrong.opacity(0.15) }
        return AppColor.card
    }
}

// MARK: - Level 2 · Type
// Пропуски прямо в тексті: вписуєш слово у віконце, в кінці тиснеш Check.

/// Шматочок рядка: або звичайне слово, або віконце для відповіді.
/// part — для пропусків із двох частин, як «(9) ___ he ___ (catch)» → Does … catch
enum GapPiece {
    case word(String)
    case gap(number: Int, part: Int)
}

/// Розбирає рядок «I love (1) ___ (їх)!» на слова і пропуски.
func gapPieces(from text: String) -> [GapPiece] {
    var pieces: [GapPiece] = []
    var lastNumber = 0
    var part = 0
    // шукаємо або «(1) ___», або просто «___» (друга частина того ж пропуску)
    // Regex(...) замість /.../, бо «голі» регулярки в Swift 5-режимі вимкнені
    let regex = try! Regex(#"\((\d+)\)\s*_{3,}|_{3,}"#)
    var rest = Substring(text.replacingOccurrences(of: "**", with: ""))

    while let match = rest.firstMatch(of: regex) {
        let before = rest[..<match.range.lowerBound]
        pieces += before.split(separator: " ").map { GapPiece.word(String($0)) }
        if let number = match.output[1].substring, let n = Int(number) {
            lastNumber = n; part = 0
        } else {
            part += 1
        }
        pieces.append(.gap(number: lastNumber, part: part))
        rest = rest[match.range.upperBound...]
    }
    pieces += rest.split(separator: " ").map { GapPiece.word(String($0)) }
    return pieces
}

/// Номери пропусків, які є в рядку (щоб показати пояснення саме під ним).
func gapNumbers(in text: String) -> [Int] {
    gapPieces(from: text).compactMap {
        if case .gap(let number, 0) = $0 { return number }
        return nil
    }
}

struct TypeLevelView: View {
    @Environment(\.exerciseChecked) private var exerciseChecked
    @Environment(\.mistakesFound) private var mistakesFound
    let exercise: TypeExercise
    var title: String? = nil
    /// Практика рівня: скорочення й повні форми однаково правильні (don't = do not),
    /// великі літери й розділові знаки не важливі
    var lenient = false
    // Ключ "9-0", "9-1": номер пропуску і частина
    @State private var inputs: [String: String] = [:]
    @State private var isChecked = false

    /// Чи є в тексті пропуски «___». У темі 33 їх немає — там переписуємо речення цілком.
    private var hasInlineGaps: Bool {
        exercise.lines.contains { $0.text.contains("___") }
    }

    private var answeredCount: Int {
        exercise.answers.filter { !userAnswer($0.number).isEmpty }.count
    }
    private var correctCount: Int {
        exercise.answers.filter { isCorrect($0.number) }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            LevelHeader(level: 2, name: "Впиши", instruction: exercise.instruction, title: title)

            VStack(alignment: .leading, spacing: 14) {
                if let context = exercise.context {
                    Text(context)
                        .font(AppFont.body(14))
                        .italic()
                        .foregroundStyle(AppColor.muted)
                }
                ForEach(Array(exercise.lines.enumerated()), id: \.offset) { index, line in
                    if hasInlineGaps {
                        inlineLine(line)
                        // пояснення під рядком — для кожного пропуску в ньому
                        if isChecked {
                            ForEach(gapNumbers(in: line.text), id: \.self) { number in
                                feedback(for: number)
                            }
                        }
                    } else {
                        rewriteRow(number: index + 1, text: line.text)
                    }
                }
            }
            .cardStyle()

            if let note = exercise.note {
                Text(markdown: note)
                    .font(AppFont.body(13))
                    .foregroundStyle(AppColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            CheckBar(answered: answeredCount, total: exercise.answers.count,
                     correct: correctCount, isChecked: isChecked,
                     onCheck: {
                         isChecked = true
                         exerciseChecked(2, correctCount, exercise.answers.count)
                         mistakesFound(exercise.answers.filter { !isCorrect($0.number) }
                             .compactMap { QuizFactory.typed(from: exercise, number: $0.number, topicID: "") })
                     },
                     onReset: { inputs = [:]; isChecked = false })
        }
    }

    // MARK: Рядок тексту з віконцями всередині

    private func inlineLine(_ line: DialogueLine) -> some View {
        // FlowLayout переносить слова й віконця на новий рядок, як звичайний текст
        FlowLayout(spacing: 5) {
            if let speaker = line.speaker {
                Text("\(speaker):")
                    .font(AppFont.body(15, weight: .bold))
                    .foregroundStyle(AppColor.ink)
            }
            ForEach(Array(gapPieces(from: line.text).enumerated()), id: \.offset) { _, piece in
                switch piece {
                case .word(let word):
                    // підказки в дужках, як «(їх)», — сірим; кожне слово можна натиснути для перекладу
                    TappableWord(word: word, font: AppFont.body(15),
                                 color: word.hasPrefix("(") ? AppColor.muted : AppColor.ink)
                case .gap(let number, let part):
                    gapField(number: number, part: part)
                }
            }
        }
    }

    private func gapField(number: Int, part: Int) -> some View {
        let key = "\(number)-\(part)"
        let text = Binding(get: { inputs[key] ?? "" }, set: { inputs[key] = $0 })

        return HStack(spacing: 2) {
            if part == 0 {
                Text("\(number)")
                    .font(AppFont.body(11, weight: .bold))
                    .foregroundStyle(AppColor.accent)
            }
            TextField("", text: text)
                .font(AppFont.body(15, weight: .semibold))
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .disabled(isChecked)
                .frame(width: 90)
                .padding(.vertical, 4)
                .padding(.horizontal, 6)
                .background(fieldColor(number), in: .rect(cornerRadius: 6))
                .overlay {
                    RoundedRectangle(cornerRadius: 6).stroke(AppColor.line, lineWidth: 1)
                }
        }
    }

    // MARK: Тема 33: переписати ціле речення

    private func rewriteRow(number: Int, text: String) -> some View {
        let key = "\(number)-0"
        let binding = Binding(get: { inputs[key] ?? "" }, set: { inputs[key] = $0 })
        return VStack(alignment: .leading, spacing: 6) {
            TappableSentence(text: "\(number). \(text)", font: AppFont.body(15))
            TextField("Correct sentence", text: binding)
                .textInputAutocapitalization(.sentences)
                .autocorrectionDisabled()
                .disabled(isChecked)
                .padding(8)
                .background(fieldColor(number), in: .rect(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).stroke(AppColor.line, lineWidth: 1) }
            if isChecked { feedback(for: number) }
        }
    }

    // MARK: Пояснення під пропуском

    @ViewBuilder
    private func feedback(for number: Int) -> some View {
        if let answer = exercise.answers.first(where: { $0.number == number }) {
            let given = userAnswer(number)
            FeedbackView(
                isCorrect: isCorrect(number),
                correctAnswer: "\(number) → \(answer.answer)",
                explanation: "Твоя відповідь: \(given.isEmpty ? "—" : given). \(answer.hint)",
                topicID: answer.topic
            )
        }
    }

    // MARK: Перевірка

    /// Збирає відповідь на пропуск: усі частини через пробіл («Does» + «catch»)
    private func userAnswer(_ number: Int) -> String {
        inputs.filter { $0.key.hasPrefix("\(number)-") }
            .sorted { $0.key < $1.key }
            .map(\.value)
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
    }

    private func isCorrect(_ number: Int) -> Bool {
        guard let answer = exercise.answers.first(where: { $0.number == number }) else { return false }
        if lenient {
            return TranslationChecker.isCorrect(userAnswer(number),
                                                accepted: [answer.answer] + answer.alsoAccepted)
        }
        return AnswerChecker.isCorrect(userAnswer(number),
                                       accepted: [answer.answer] + answer.alsoAccepted)
    }

    private func fieldColor(_ number: Int) -> Color {
        guard isChecked else { return AppColor.card }
        return isCorrect(number) ? AppColor.correct.opacity(0.18) : AppColor.wrong.opacity(0.15)
    }
}

// MARK: - Level 3 · Build

struct BuildLevelView: View {
    @Environment(\.exerciseChecked) private var exerciseChecked
    @Environment(\.mistakesFound) private var mistakesFound
    let exercise: BuildExercise
    // номер речення → індекси вибраних слів (індекси, бо слово може повторюватись)
    @State private var chosen: [Int: [Int]] = [:]
    @State private var isChecked = false

    private func sentence(_ item: BuildItem) -> String {
        (chosen[item.number] ?? []).map { item.words[$0] }.joined(separator: " ")
    }
    private func isCorrect(_ item: BuildItem) -> Bool {
        AnswerChecker.isCorrect(sentence(item), accepted: [item.answer])
    }
    private var answeredCount: Int {
        exercise.items.filter { !(chosen[$0.number] ?? []).isEmpty }.count
    }
    private var correctCount: Int {
        exercise.items.filter(isCorrect).count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            LevelHeader(level: 3, name: "Збери", instruction: exercise.instruction)

            ForEach(exercise.items) { item in
                itemCard(item)
            }

            CheckBar(answered: answeredCount, total: exercise.items.count,
                     correct: correctCount, isChecked: isChecked,
                     onCheck: {
                         isChecked = true
                         exerciseChecked(3, correctCount, exercise.items.count)
                         mistakesFound(exercise.items.filter { !isCorrect($0) }
                             .map { QuizFactory.build($0, topicID: "") })
                     },
                     onReset: { chosen = [:]; isChecked = false })
        }
    }

    private func itemCard(_ item: BuildItem) -> some View {
        let picked = chosen[item.number] ?? []

        return VStack(alignment: .leading, spacing: 12) {
            Text("\(item.number) · \(item.ukrainian)")
                .font(AppFont.body(16, weight: .semibold))
                .foregroundStyle(AppColor.ink)
                .fixedSize(horizontal: false, vertical: true)

            // Зібране речення: тап по слову повертає його назад
            FlowLayout(spacing: 6) {
                ForEach(picked, id: \.self) { index in
                    tile(item.words[index], filled: true) {
                        chosen[item.number]?.removeAll { $0 == index }
                    }
                }
            }
            .frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
            .padding(8)
            .background(sentenceBackground(item), in: .rect(cornerRadius: 10))

            // Слова, які ще можна взяти
            if !isChecked {
                FlowLayout(spacing: 6) {
                    ForEach(item.words.indices, id: \.self) { index in
                        if !picked.contains(index) {
                            tile(item.words[index], filled: false) {
                                chosen[item.number, default: []].append(index)
                            }
                        }
                    }
                }
            }

            if isChecked {
                FeedbackView(isCorrect: isCorrect(item),
                             correctAnswer: item.answer,
                             explanation: item.extra.contains(",")
                                ? "Зайві слова: «\(item.extra)»."
                                : "Зайве слово: «\(item.extra)».")
            }
        }
        .cardStyle()
    }

    private func sentenceBackground(_ item: BuildItem) -> Color {
        guard isChecked else { return AppColor.cream }
        return isCorrect(item) ? AppColor.correct.opacity(0.18) : AppColor.wrong.opacity(0.15)
    }

    private func tile(_ word: String, filled: Bool, action: @escaping () -> Void) -> some View {
        Button {
            if !isChecked { action() }
        } label: {
            Text(word)
                .font(AppFont.body(15, weight: .medium))
                .foregroundStyle(filled ? .white : AppColor.ink)
                // довге натискання на плитку — переклад слова
                .simultaneousGesture(LongPressGesture(minimumDuration: 0.4).onEnded { _ in
                    WordTranslator.shared.lookup(word)
                })
                .padding(.vertical, 6)
                .padding(.horizontal, 10)
                .background(filled ? AppColor.accent : AppColor.card, in: .rect(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).stroke(AppColor.line, lineWidth: filled ? 0 : 1) }
        }
        .buttonStyle(.plain)
    }
}
