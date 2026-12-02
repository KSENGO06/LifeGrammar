import SwiftUI

// MARK: - «Практика рівня»: 5 розділів → список вправ → вправа

/// Картка-вхід над списком тем рівня
struct PracticeEntryCard: View {
    let level: Level

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "dumbbell.fill")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(AppColor.accent, in: .circle)
            VStack(alignment: .leading, spacing: 3) {
                Text("Практика рівня \(level.code)")
                    .font(AppFont.body(17, weight: .bold))
                    .foregroundStyle(AppColor.ink)
                Text("Тести, тексти й переклад на всю граматику рівня")
                    .font(AppFont.body(13))
                    .foregroundStyle(AppColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").foregroundStyle(AppColor.muted)
        }
        .padding(16)
        .background(AppColor.card, in: .rect(cornerRadius: 20))
        .overlay { RoundedRectangle(cornerRadius: 20).stroke(AppColor.accent, lineWidth: 1.5) }
        .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
        .contentShape(.rect)
    }
}

/// Екран рівня практики: п'ять розділів за типом вправи
struct LevelPracticeView: View {
    let level: Level
    @State private var practice: LevelPractice?
    @State private var failed = false
    private let store = PracticeStore.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Уся граматика \(level.code) — у різних вправах. Обери, що хочеш потренувати.")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
                if let practice {
                    ForEach(PracticeKind.allCases) { kind in
                        let sets = practice.sets(for: kind)
                        if sets.isEmpty {
                            kindCard(kind, sets: sets).opacity(0.55)
                        } else {
                            NavigationLink {
                                PracticeSetListView(kind: kind, sets: sets)
                            } label: {
                                kindCard(kind, sets: sets)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(20)
        }
        .appBackground()
        .navigationTitle("Практика \(level.code)")
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if failed {
                ContentUnavailableView("Не вдалося завантажити вправи", systemImage: "exclamationmark.triangle")
            }
        }
        .task {
            guard practice == nil else { return }
            practice = PracticeRepository.load(level)
            failed = practice == nil
        }
    }

    private func kindCard(_ kind: PracticeKind, sets: [PracticeSet]) -> some View {
        let done = sets.filter { store.score($0.id) != nil }.count
        return HStack(spacing: 14) {
            Image(systemName: kind.icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(AppColor.accentDeep)
                .frame(width: 44, height: 44)
                .background(AppColor.wordTint, in: .rect(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 3) {
                Text(kind.title)
                    .font(AppFont.body(16, weight: .semibold))
                    .foregroundStyle(AppColor.ink)
                Text(sets.isEmpty ? "Скоро з'являться" : kind.subtitle)
                    .font(AppFont.body(13))
                    .foregroundStyle(AppColor.muted)
            }
            Spacer(minLength: 0)
            if !sets.isEmpty {
                Text("\(done)/\(sets.count)")
                    .font(AppFont.body(13, weight: .bold))
                    .foregroundStyle(done == sets.count ? .white : AppColor.accentDeep)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(done == sets.count ? AppColor.correct : AppColor.wordTint, in: .capsule)
                Image(systemName: "chevron.right").foregroundStyle(AppColor.muted)
            }
        }
        .cardStyle()
        .contentShape(.rect)
    }
}

/// Список вправ одного розділу (Тест 1, Тест 2…)
struct PracticeSetListView: View {
    let kind: PracticeKind
    let sets: [PracticeSet]
    @State private var showPaywall = false
    private let store = PracticeStore.shared
    private let subscriptions = SubscriptionStore.shared

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                ForEach(Array(sets.enumerated()), id: \.element.id) { index, set in
                    // перша вправа кожного розділу — безкоштовно, решта — з Plus
                    if index > 0 && !subscriptions.hasFullAccess {
                        Button { showPaywall = true } label: { row(set, locked: true) }
                            .buttonStyle(.plain)
                    } else {
                        NavigationLink { PracticeSetView(set: set) } label: { row(set, locked: false) }
                            .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
        }
        .appBackground()
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .navigationTitle(kind.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ set: PracticeSet, locked: Bool) -> some View {
        HStack(spacing: 12) {
            if let cover = set.cover {
                Image(cover)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 64, height: 84)
                    .clipShape(.rect(cornerRadius: 10))
            }
            VStack(alignment: .leading, spacing: 3) {
                Text(set.title)
                    .font(AppFont.body(16, weight: .semibold))
                    .foregroundStyle(AppColor.ink)
                Text(set.subtitle)
                    .font(AppFont.body(13))
                    .foregroundStyle(AppColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            if locked {
                Label("Plus", systemImage: "lock.fill")
                    .font(AppFont.body(12, weight: .bold))
                    .foregroundStyle(AppColor.accentDeep)
            } else if let score = store.score(set.id) {
                Text("✓ \(score)%")
                    .font(AppFont.body(13, weight: .bold))
                    .foregroundStyle(score == 100 ? .white : AppColor.correct)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(score == 100 ? AppColor.correct : AppColor.correct.opacity(0.12), in: .capsule)
            }
            Image(systemName: "chevron.right").foregroundStyle(AppColor.muted)
        }
        .cardStyle()
        .contentShape(.rect)
    }
}

/// Сама вправа: використовує ті самі екрани, що й у темах (Вибір, Впиши),
/// плюс Переклад та Історія з вибором.
struct PracticeSetView: View {
    let set: PracticeSet
    @AppStorage("settings.haptics") private var hapticsOn = true

    var body: some View {
        ScrollView {
            Group {
                switch set.content {
                case .choose(let exercise):
                    ChooseLevelView(exercise: exercise, title: set.title)
                case .type(let exercise):
                    TypeLevelView(exercise: exercise, title: set.title, lenient: true)
                case .translate(let exercise):
                    TranslateExerciseView(exercise: exercise, title: set.title)
                case .menu(let exercise):
                    MenuTextView(exercise: exercise, title: set.title)
                }
            }
            .padding(20)
            .environment(\.exerciseChecked, { [id = set.id, haptics = hapticsOn] _, correct, total in
                PracticeStore.shared.record(id, correct: correct, total: total)
                if haptics {
                    UINotificationFeedbackGenerator()
                        .notificationOccurred(correct == total ? .success : .warning)
                }
            })
        }
        .scrollDismissesKeyboard(.interactively)
        .translatableLinks()
        .appBackground()
        .navigationTitle(set.title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Переклад

struct TranslateExerciseView: View {
    @Environment(\.exerciseChecked) private var exerciseChecked
    let exercise: TranslationExercise
    var title: String? = nil
    @State private var inputs: [Int: String] = [:]
    @State private var isChecked = false

    private func given(_ number: Int) -> String {
        (inputs[number] ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
    private func isExact(_ item: TranslationItem) -> Bool {
        TranslationChecker.isCorrect(given(item.number), accepted: [item.answer] + item.alsoAccepted,
                                     strictArticles: item.strictArticles, dialogue: item.isDialogue)
    }
    /// Слово з одруківкою (якщо вся решта правильна)
    private func typoWord(_ item: TranslationItem) -> String? {
        isExact(item) ? nil
            : TranslationChecker.typoMatch(given(item.number), accepted: [item.answer] + item.alsoAccepted)
    }
    private func isCorrect(_ item: TranslationItem) -> Bool {
        isExact(item) || typoWord(item) != nil
    }
    private var answeredCount: Int { exercise.items.filter { !given($0.number).isEmpty }.count }
    private var correctCount: Int { exercise.items.filter { isCorrect($0) }.count }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            LevelHeader(level: 4, name: "Переклад", instruction: exercise.instruction, title: title)
            ForEach(exercise.items) { item in
                card(item)
            }
            CheckBar(answered: answeredCount, total: exercise.items.count,
                     correct: correctCount, isChecked: isChecked,
                     onCheck: {
                         isChecked = true
                         exerciseChecked(4, correctCount, exercise.items.count)
                     },
                     onReset: { inputs = [:]; isChecked = false })
        }
    }

    private func card(_ item: TranslationItem) -> some View {
        let text = Binding(get: { inputs[item.number] ?? "" }, set: { inputs[item.number] = $0 })
        return VStack(alignment: .leading, spacing: 10) {
            Text("\(item.number)")
                .font(AppFont.body(12, weight: .bold))
                .foregroundStyle(AppColor.accent)
            Text(item.ukrainian)
                .font(AppFont.body(16, weight: .semibold))
                .foregroundStyle(AppColor.ink)
                .fixedSize(horizontal: false, vertical: true)
            TextField("In English…", text: text, axis: .vertical)
                .font(AppFont.body(16))
                .textInputAutocapitalization(.sentences)
                .autocorrectionDisabled()
                .disabled(isChecked)
                .padding(10)
                .background(fieldColor(item), in: .rect(cornerRadius: 10))
                .overlay { RoundedRectangle(cornerRadius: 10).stroke(AppColor.line, lineWidth: 1) }
            if isChecked {
                FeedbackView(isCorrect: isCorrect(item),
                             correctAnswer: item.answer,
                             explanation: isCorrect(item) ? "" : item.hint,
                             note: typoWord(item).map { "Майже ідеально! Перевір написання: **\($0)**" },
                             topicID: item.topic)
            }
        }
        .cardStyle()
    }

    private func fieldColor(_ item: TranslationItem) -> Color {
        guard isChecked else { return AppColor.card }
        return isCorrect(item) ? AppColor.correct.opacity(0.18) : AppColor.wrong.opacity(0.15)
    }
}

// MARK: - Історія з вибором
// Текст із пропусками: натиснула на пропуск → меню з варіантами → вибраний варіант
// стає в текст. Після «Перевірити» — зелене / червоне і пояснення під рядком.

struct MenuTextView: View {
    @Environment(\.exerciseChecked) private var exerciseChecked
    let exercise: MenuTextExercise
    var title: String? = nil
    @State private var picked: [Int: String] = [:]
    @State private var isChecked = false

    private var correctCount: Int {
        exercise.gaps.filter { picked[$0.number] == $0.answer }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            LevelHeader(level: 5, name: "Історія", instruction: exercise.instruction, title: title)

            VStack(alignment: .leading, spacing: 14) {
                if let context = exercise.context {
                    Text(context)
                        .font(AppFont.body(14))
                        .italic()
                        .foregroundStyle(AppColor.muted)
                }
                ForEach(Array(exercise.lines.enumerated()), id: \.offset) { _, line in
                    lineView(line)
                    if isChecked {
                        ForEach(gapNumbers(in: line.text), id: \.self) { number in
                            feedback(number)
                        }
                    }
                }
            }
            .cardStyle()

            CheckBar(answered: picked.count, total: exercise.gaps.count,
                     correct: correctCount, isChecked: isChecked,
                     onCheck: {
                         isChecked = true
                         exerciseChecked(5, correctCount, exercise.gaps.count)
                     },
                     onReset: { picked = [:]; isChecked = false })
        }
    }

    private func lineView(_ line: DialogueLine) -> some View {
        FlowLayout(spacing: 5) {
            if let speaker = line.speaker {
                Text("\(speaker):")
                    .font(AppFont.body(16, weight: .bold))
                    .foregroundStyle(AppColor.ink)
            }
            ForEach(Array(gapPieces(from: line.text).enumerated()), id: \.offset) { _, piece in
                switch piece {
                case .word(let word):
                    // підказки в дужках, як «(be)», — сірим
                    TappableWord(word: word, font: AppFont.body(16),
                                 color: word.hasPrefix("(") ? AppColor.muted : AppColor.ink)
                case .gap(let number, _):
                    gapMenu(number)
                }
            }
        }
    }

    /// Пропуск: до вибору — «1 ▾», після — вибране слово
    @ViewBuilder
    private func gapMenu(_ number: Int) -> some View {
        if let gap = exercise.gaps.first(where: { $0.number == number }) {
            Menu {
                ForEach(gap.options, id: \.self) { option in
                    Button(option) { picked[number] = option }
                }
            } label: {
                HStack(spacing: 4) {
                    if let choice = picked[number] {
                        Text(choice)
                            .font(AppFont.body(16, weight: .semibold))
                            .foregroundStyle(AppColor.ink)
                    } else {
                        Text("\(number)")
                            .font(AppFont.body(12, weight: .bold))
                            .foregroundStyle(AppColor.accent)
                        Text("     ")
                    }
                    if !isChecked {
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(AppColor.accent)
                    }
                }
                .padding(.vertical, 4)
                .padding(.horizontal, 8)
                .background(fill(gap), in: .rect(cornerRadius: 8))
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(picked[number] == nil ? AppColor.accent : AppColor.line, lineWidth: 1)
                }
            }
            .disabled(isChecked)
            .accessibilityLabel("Пропуск \(number)")
        }
    }

    @ViewBuilder
    private func feedback(_ number: Int) -> some View {
        if let gap = exercise.gaps.first(where: { $0.number == number }) {
            FeedbackView(isCorrect: picked[number] == gap.answer,
                         correctAnswer: "\(number) → \(gap.answer)",
                         explanation: gap.explanation,
                         topicID: gap.topic)
        }
    }

    private func fill(_ gap: MenuGap) -> Color {
        guard isChecked else { return picked[gap.number] == nil ? AppColor.wordTint : AppColor.card }
        return picked[gap.number] == gap.answer ? AppColor.correct.opacity(0.18) : AppColor.wrong.opacity(0.15)
    }
}

