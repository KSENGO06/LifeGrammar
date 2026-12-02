import SwiftUI

/// Спільний екран «одне питання за раз» для повторення, розминки і тесту на рівень.
struct QuizSessionView: View {
    let title: String
    let questions: [QuizQuestion]
    /// false — без показу правильної відповіді (тест на рівень)
    var showsFeedback = true
    /// false — після останнього питання одразу onFinish (свій екран результату)
    var showsResult = true
    var onAnswer: (QuizQuestion, Bool) -> Void = { _, _ in }
    let onFinish: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @State private var correctCount = 0
    @State private var selected: String?
    @State private var typed = ""
    @State private var checked = false
    @State private var lastCorrect = false
    @State private var finished = false
    @FocusState private var fieldFocused: Bool

    private var question: QuizQuestion? {
        questions.indices.contains(index) ? questions[index] : nil
    }

    var body: some View {
        VStack(spacing: 0) {
            topBar
            if questions.isEmpty {
                emptyView
            } else if finished {
                resultView
            } else if let question {
                ScrollView {
                    content(question)
                        .padding(20)
                }
                .scrollDismissesKeyboard(.interactively)
                bottomButton(question)
            }
        }
        .appBackground()
        .translatableLinks()
    }

    // MARK: - Верхня панель

    private var topBar: some View {
        HStack(spacing: 12) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(AppColor.muted)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel("Закрити")
            ProgressView(value: Double(finished ? questions.count : index),
                         total: Double(max(questions.count, 1)))
                .tint(AppColor.accent)
            Text("\(min(index + 1, questions.count))/\(questions.count)")
                .font(AppFont.body(13))
                .foregroundStyle(AppColor.muted)
                .monospacedDigit()
        }
        .padding(.horizontal, 12)
        .padding(.top, 8)
    }

    // MARK: - Питання

    private func content(_ q: QuizQuestion) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(AppFont.title(22))
                .foregroundStyle(AppColor.ink)
            if let subtitle = q.subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColor.muted)
            }
            if q.prompt.range(of: "[А-Яа-яІіЇїЄєҐґ]", options: .regularExpression) != nil {
                // українське речення (переклад) — звичайний текст
                Text(markdown: q.prompt)
                    .font(AppFont.body(19, weight: .semibold))
                    .foregroundStyle(AppColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                TappableSentence(text: q.prompt, font: AppFont.body(19, weight: .semibold))
            }

            switch q.kind {
            case .choice:
                VStack(spacing: 8) {
                    ForEach(q.options, id: \.self) { option in
                        Button {
                            if !checked { selected = option }
                        } label: {
                            OptionLabel(text: option, fill: fill(option, q),
                                        isSelected: selected == option)
                        }
                        .buttonStyle(.plain)
                    }
                }
            case .typed:
                TextField("Твоя відповідь", text: $typed)
                    .font(AppFont.body(17))
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .focused($fieldFocused)
                    .disabled(checked)
                    .onSubmit { if !typed.isEmpty { check() } }
                    .padding(14)
                    .background(checked ? (lastCorrect ? AppColor.correct.opacity(0.15) : AppColor.wrong.opacity(0.12)) : AppColor.card,
                                in: .rect(cornerRadius: 14))
                    .overlay {
                        RoundedRectangle(cornerRadius: 14).stroke(AppColor.line, lineWidth: 1)
                    }
            }

            if checked && showsFeedback {
                FeedbackView(isCorrect: lastCorrect,
                             correctAnswer: q.correctAnswer,
                             explanation: q.explanation)
            }
        }
        .onAppear { if q.kind == .typed { fieldFocused = true } }
    }

    private func fill(_ option: String, _ q: QuizQuestion) -> Color {
        guard checked else { return AppColor.card }
        if option == q.correctAnswer { return AppColor.correct.opacity(0.18) }
        if option == selected { return AppColor.wrong.opacity(0.15) }
        return AppColor.card
    }

    // MARK: - Кнопка внизу

    private func bottomButton(_ q: QuizQuestion) -> some View {
        let canCheck = q.kind == .choice ? selected != nil : !typed.trimmingCharacters(in: .whitespaces).isEmpty
        let isLast = index + 1 >= questions.count
        let title = checked ? (isLast ? "Завершити" : "Далі") : "Перевірити"
        return Button {
            if checked { next() } else { check() }
        } label: {
            Text(title)
                .font(AppFont.body(17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background((checked || canCheck) ? AppColor.accent : AppColor.line,
                            in: .rect(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .disabled(!checked && !canCheck)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private func check() {
        guard let q = question else { return }
        let answer = q.kind == .choice ? (selected ?? "") : typed
        let ok = q.isCorrect(answer)
        lastCorrect = ok
        if ok { correctCount += 1 }
        onAnswer(q, ok)
        fieldFocused = false
        if showsFeedback {
            withAnimation(.easeOut(duration: 0.2)) { checked = true }
        } else {
            next()
        }
    }

    private func next() {
        if index + 1 < questions.count {
            index += 1
            selected = nil
            typed = ""
            checked = false
        } else if showsResult {
            withAnimation { finished = true }
        } else {
            onFinish(correctCount)
        }
    }

    // MARK: - Результат і порожній стан

    private var resultView: some View {
        VStack(spacing: 14) {
            Spacer()
            Image("mascot")
                .resizable()
                .scaledToFit()
                .frame(height: 170)
                .accessibilityHidden(true)
            Text("\(correctCount) з \(questions.count)")
                .font(AppFont.title(36))
                .foregroundStyle(AppColor.accentDeep)
            Text(correctCount == questions.count ? "Без жодної помилки! 🎉" : "Помилки ми запам'ятали — повторимо їх згодом.")
                .font(AppFont.body(15))
                .foregroundStyle(AppColor.muted)
                .multilineTextAlignment(.center)
            Spacer()
            Button {
                onFinish(correctCount)
            } label: {
                Text("Готово")
                    .font(AppFont.body(17, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(AppColor.accent, in: .rect(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
        .padding(20)
    }

    private var emptyView: some View {
        VStack(spacing: 12) {
            Spacer()
            Image("mascot").resizable().scaledToFit().frame(height: 140).accessibilityHidden(true)
            Text("Тут поки порожньо")
                .font(AppFont.title(24))
                .foregroundStyle(AppColor.ink)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
}
