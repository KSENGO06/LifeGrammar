import SwiftUI

/// Вкладка «Повторення»: помилки з вправ повертаються через 1, 3 і 7 днів.
struct ReviewView: View {
    private let review = ReviewStore.shared
    @State private var session: [QuizQuestion]?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    todayCard
                    stats
                    howItWorks
                }
                .padding(20)
            }
            .appBackground()
        }
        .fullScreenCover(isPresented: Binding(get: { session != nil }, set: { if !$0 { session = nil } })) {
            QuizSessionView(title: "Повторення", questions: session ?? [],
                            onAnswer: { question, correct in
                                review.record(question.id, correct: correct)
                            },
                            onFinish: { _ in
                                ProgressStore.shared.recordPractice()
                                session = nil
                            })
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Повторення")
                    .font(AppFont.title(32))
                    .foregroundStyle(AppColor.ink)
                Text("Мої помилки — щоб вони більше не повторювались")
                    .font(AppFont.body(15))
                    .foregroundStyle(AppColor.muted)
            }
            Spacer(minLength: 0)
            Image("mascot").resizable().scaledToFit().frame(height: 96).accessibilityHidden(true)
        }
    }

    private var todayCard: some View {
        let due = review.dueCount
        return VStack(alignment: .leading, spacing: 12) {
            if due > 0 {
                Text("Сьогодні на повторення")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColor.muted)
                Text("\(due) \(Self.word(due))")
                    .font(AppFont.title(30))
                    .foregroundStyle(AppColor.accentDeep)
                Button {
                    session = Array(review.dueEntries.map(\.question).shuffled().prefix(15))
                } label: {
                    Text("Почати повторення")
                        .font(AppFont.body(16, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(AppColor.accent, in: .rect(cornerRadius: 16))
                }
                .buttonStyle(.plain)
            } else {
                Text(review.totalCount == 0 ? "Помилок поки немає" : "На сьогодні все! ✓")
                    .font(AppFont.title(22))
                    .foregroundStyle(AppColor.ink)
                Text(review.totalCount == 0
                     ? "Коли помилишся у вправі, завдання з'явиться тут, і ми повторимо його згодом."
                     : nextText)
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColor.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .reviewCard()
    }

    private var nextText: String {
        guard let next = review.nextDue else { return "" }
        let days = Calendar.current.dateComponents([.day], from: Calendar.current.startOfDay(for: .now), to: next).day ?? 1
        return days <= 1 ? "Наступне повторення — завтра." : "Наступне повторення — через \(days) дн."
    }

    private var stats: some View {
        HStack(spacing: 10) {
            statTile("\(review.totalCount)", "у списку")
            statTile("\(review.masteredCount)", "вивчено")
        }
    }

    private func statTile(_ value: String, _ title: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(AppFont.title(26)).foregroundStyle(AppColor.accent)
            Text(title).font(AppFont.body(12)).foregroundStyle(AppColor.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .reviewCard()
    }

    private var howItWorks: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Як це працює")
                .font(AppFont.title(18))
                .foregroundStyle(AppColor.ink)
            Text("Кожна помилка з вправ, розминки чи повторення потрапляє сюди. Ми повертаємо її через 1, 3 і 7 днів. Три правильні відповіді поспіль — і завдання вивчене.")
                .font(AppFont.body(14))
                .foregroundStyle(AppColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .reviewCard()
    }

    private static func word(_ n: Int) -> String {
        let lastTwo = n % 100, last = n % 10
        if (11...14).contains(lastTwo) { return "завдань" }
        if last == 1 { return "завдання" }
        if (2...4).contains(last) { return "завдання" }
        return "завдань"
    }
}

private extension View {
    func reviewCard() -> some View {
        background(AppColor.card, in: .rect(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).stroke(AppColor.line, lineWidth: 1) }
            .shadow(color: AppColor.ink.opacity(0.06), radius: 10, y: 4)
    }
}

#Preview { ReviewView() }
