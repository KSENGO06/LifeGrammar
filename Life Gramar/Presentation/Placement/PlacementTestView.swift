import SwiftUI

/// Тест на рівень: 24 питання (по 4 на рівень, A1–C1) → рекомендований рівень.
struct PlacementTestView: View {
    /// nil — людина пропустила тест
    let onDone: (Level?) -> Void

    private enum Stage { case intro, test, result(Level) }

    @State private var stage: Stage = .intro
    @State private var questions: [QuizQuestion] = []
    @State private var answers: [String: Bool] = [:]

    var body: some View {
        switch stage {
        case .intro: intro
        case .test:
            QuizSessionView(title: "Тест на рівень", questions: questions,
                            showsFeedback: false, showsResult: false,
                            onAnswer: { question, correct in answers[question.id] = correct },
                            onFinish: { _ in
                                stage = .result(QuizFactory.placementLevel(answers: answers, questions: questions))
                            })
        case .result(let level): result(level)
        }
    }

    // MARK: - Початок

    private var intro: some View {
        VStack(spacing: 14) {
            Spacer()
            Image("mascot").resizable().scaledToFit().frame(height: 190).accessibilityHidden(true)
            Text("Визначимо твій рівень")
                .font(AppFont.title(30))
                .foregroundStyle(AppColor.ink)
                .multilineTextAlignment(.center)
            Text("24 коротких питання від A1 до C1 · близько 5 хвилин.\nНе знаєш відповіді — обирай навмання, це нормально.")
                .font(AppFont.body(15))
                .foregroundStyle(AppColor.muted)
                .multilineTextAlignment(.center)
            Spacer()
            primaryButton("Почати тест") {
                questions = QuizFactory.placementQuestions()
                answers = [:]
                stage = .test
            }
            Button("Пропустити — почну з A1") { onDone(nil) }
                .font(AppFont.body(15, weight: .medium))
                .foregroundStyle(AppColor.muted)
                .frame(minHeight: 44)
        }
        .padding(24)
        .appBackground()
    }

    // MARK: - Результат

    private func result(_ level: Level) -> some View {
        VStack(spacing: 16) {
            Spacer()
            Image("mascot").resizable().scaledToFit().frame(height: 160).accessibilityHidden(true)
            Text("Тобі підходить")
                .font(AppFont.body(16))
                .foregroundStyle(AppColor.muted)
            Text(level.code)
                .font(AppFont.title(56, bold: true))
                .foregroundStyle(AppColor.accentDeep)
            Text(level.title)
                .font(AppFont.body(17, weight: .semibold))
                .foregroundStyle(AppColor.ink)

            VStack(spacing: 8) {
                // Рівні без питань у тесті (C1) не показуємо
                ForEach(Level.allCases.filter { lvl in questions.contains { ProgressStore.level(forTopicID: $0.topicID) == lvl } }) { lvl in
                    let levelQuestions = questions.filter { ProgressStore.level(forTopicID: $0.topicID) == lvl }
                    let correct = levelQuestions.filter { answers[$0.id] == true }.count
                    HStack {
                        Text(lvl.code)
                            .font(AppFont.body(14, weight: .semibold))
                            .foregroundStyle(AppColor.ink)
                            .frame(width: 56, alignment: .leading)
                        ProgressView(value: Double(correct), total: Double(max(levelQuestions.count, 1)))
                            .tint(AppColor.accent)
                        Text("\(correct)/\(levelQuestions.count)")
                            .font(AppFont.body(13))
                            .foregroundStyle(AppColor.muted)
                            .monospacedDigit()
                    }
                }
            }
            .padding(16)
            .background(AppColor.card, in: .rect(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).stroke(AppColor.line, lineWidth: 1) }

            Spacer()
            primaryButton("Почати з \(level.code)") { onDone(level) }
        }
        .padding(24)
        .appBackground()
    }

    private func primaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(AppFont.body(17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(AppColor.accent, in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

#Preview { PlacementTestView { _ in } }
