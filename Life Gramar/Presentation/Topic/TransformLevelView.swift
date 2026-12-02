import Foundation
import SwiftUI

// MARK: - Level 4 · Rephrase (з B1)
// Як у Cambridge: є речення і КЛЮЧОВЕ СЛОВО. Треба переписати так,
// щоб зміст не змінився, використавши це слово (2–5 слів у пропуску).

struct TransformLevelView: View {
    @Environment(\.exerciseChecked) private var exerciseChecked
    @Environment(\.mistakesFound) private var mistakesFound
    let exercise: TransformExercise
    @State private var inputs: [Int: String] = [:]
    @State private var isChecked = false

    private var answeredCount: Int {
        exercise.items.filter { !(inputs[$0.number] ?? "").trimmingCharacters(in: .whitespaces).isEmpty }.count
    }
    private var correctCount: Int {
        exercise.items.filter(isCorrect).count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            LevelHeader(level: 4, name: "Перефразуй", instruction: exercise.instruction)

            ForEach(exercise.items) { item in
                itemCard(item)
            }

            CheckBar(answered: answeredCount, total: exercise.items.count,
                     correct: correctCount, isChecked: isChecked,
                     onCheck: {
                         isChecked = true
                         exerciseChecked(4, correctCount, exercise.items.count)
                         mistakesFound(exercise.items.filter { !isCorrect($0) }
                             .map { QuizFactory.transform($0, topicID: "") })
                     },
                     onReset: { inputs = [:]; isChecked = false })
        }
    }

    private func itemCard(_ item: TransformItem) -> some View {
        let binding = Binding(get: { inputs[item.number] ?? "" },
                              set: { inputs[item.number] = $0 })

        return VStack(alignment: .leading, spacing: 10) {
            Text("\(item.number)")
                .font(AppFont.body(12, weight: .bold))
                .foregroundStyle(AppColor.accent)

            // Оригінальне речення
            TappableSentence(text: item.original, font: AppFont.body(16, weight: .semibold))

            // Ключове слово
            Text(item.keyWord)
                .font(AppFont.body(13, weight: .bold))
                .tracking(1.2)
                .foregroundStyle(.white)
                .padding(.vertical, 4)
                .padding(.horizontal, 10)
                .background(AppColor.accent, in: .rect(cornerRadius: 6))

            // Нове речення: віконце прямо в реченні — пишемо ЛИШЕ пропущені слова
            FlowLayout(spacing: 5) {
                ForEach(Array(words(item.before).enumerated()), id: \.offset) { _, word in
                    TappableWord(word: word)
                }
                TextField(wordHint(item), text: binding)
                    .font(AppFont.body(16, weight: .semibold))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .disabled(isChecked)
                    .padding(.vertical, 6)
                    .padding(.horizontal, 8)
                    .frame(minWidth: 210, alignment: .leading)
                    .fixedSize(horizontal: true, vertical: false)
                    .background(fieldColor(item), in: .rect(cornerRadius: 8))
                    .overlay {
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(AppColor.accent.opacity(isChecked ? 0 : 0.6), lineWidth: 1.5)
                    }
                ForEach(Array(words(item.after).enumerated()), id: \.offset) { _, word in
                    TappableWord(word: word)
                }
            }

            if isChecked {
                FeedbackView(isCorrect: isCorrect(item),
                             correctAnswer: "\(item.before) **\(item.answer)** \(item.after)",
                             explanation: item.explanation)
            }
        }
        .cardStyle()
    }

    /// Слова речення для FlowLayout (без зірочок markdown)
    private func words(_ text: String) -> [String] {
        text.replacingOccurrences(of: "**", with: "").split(separator: " ").map(String.init)
    }

    /// Підказка у віконці: «3 слова», «2–4 слова»
    private func wordHint(_ item: TransformItem) -> String {
        let counts = ([item.answer] + item.alsoAccepted).map { $0.split(separator: " ").count }
        let low = counts.min() ?? 1, high = counts.max() ?? 1
        let word = Self.wordsWord(high)
        return low == high ? "\(high) \(word)" : "\(low)–\(high) \(word)"
    }

    private static func wordsWord(_ n: Int) -> String {
        let lastTwo = n % 100, last = n % 10
        if (11...14).contains(lastTwo) { return "слів" }
        if last == 1 { return "слово" }
        if (2...4).contains(last) { return "слова" }
        return "слів"
    }

    /// Зараховуємо:
    /// • лише пропущені слова («have been building the bridge»);
    /// • ціле речення або його половинки;
    /// • пропуск з додатковими словами з оригіналу («many cups OF COFFEE have you drunk»).
    /// Регістр і розділові знаки не рахуються за помилку.
    private func isCorrect(_ item: TransformItem) -> Bool {
        let input = inputs[item.number] ?? ""
        let gaps = [item.answer] + item.alsoAccepted
        let accepted = gaps.flatMap { gap in
            [gap, "\(item.before) \(gap)", "\(gap) \(item.after)", "\(item.before) \(gap) \(item.after)"]
        }
        if AnswerChecker.isCorrectIgnoringPunctuation(input, accepted: accepted) { return true }

        // Додаткові слова, взяті з оригінального речення, — не помилка
        let tokens = { (text: String) in
            AnswerChecker.normalizeIgnoringPunctuation(text).split(separator: " ").map(String.init)
        }
        let given = tokens(input)
        let original = Set(tokens(item.original))
        let frame = Set(tokens(item.before) + tokens(item.after))
        return gaps.contains { gap in
            let needed = tokens(gap)
            guard !needed.isEmpty, given.count > needed.count, given.count - needed.count <= 3 else { return false }
            var extras: [String] = []
            var k = 0
            for word in given {
                if k < needed.count && word == needed[k] { k += 1 } else { extras.append(word) }
            }
            return k == needed.count && extras.allSatisfy { original.contains($0) && !frame.contains($0) }
        }
    }

    private func fieldColor(_ item: TransformItem) -> Color {
        guard isChecked else { return AppColor.card }
        return isCorrect(item) ? AppColor.correct.opacity(0.18) : AppColor.wrong.opacity(0.15)
    }
}
