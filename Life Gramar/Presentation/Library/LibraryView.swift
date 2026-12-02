import SwiftUI

// MARK: - Вкладка «Книжки»: усі книжки Life Grammar Stories в одному місці
// Кожна книжка показує свій рівень; угорі — фільтр за рівнем.
// Безкоштовно: перша книжка кожного рівня (Книжка 1 для A1–A2, Книжка 4 для B1…), решта — з Plus.

struct LibraryView: View {
    @State private var books: [StoryBook] = []
    @State private var filter: String? = nil        // nil = усі рівні, інакше "a1", "b1"…
    @State private var openBook: StoryBook?
    @State private var showPaywall = false
    private let store = PracticeStore.shared
    private let subscriptions = SubscriptionStore.shared

    /// Рівні, для яких є хоча б одна книжка — у порядку A1…C1
    private var levels: [Level] {
        Level.allCases.filter { level in books.contains { $0.levels.contains(level.rawValue) } }
    }

    private var shown: [StoryBook] {
        guard let filter else { return books }
        return books.filter { $0.levels.contains(filter) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if levels.count > 1 { levelFilter }
                    ForEach(shown) { book in
                        let locked = !isFree(book) && !subscriptions.hasFullAccess
                        Button {
                            if locked { showPaywall = true } else { openBook = book }
                        } label: {
                            BookCard(book: book, locked: locked, score: store.score(book.id))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .appBackground()
        }
        .task { if books.isEmpty { books = StoryRepository.all() } }
        .sheet(isPresented: $showPaywall) { PaywallView() }
        // книжка на весь екран: свайп гортає сторінки, а не закриває книжку
        .fullScreenCover(item: $openBook) { book in
            NavigationStack { StoryBookView(book: book) }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Книжки")
                .font(AppFont.title(32))
                .foregroundStyle(AppColor.ink)
            Text("Історії про одну українську родину. Читай, натискай на слова й помічай граматику")
                .font(AppFont.body(15))
                .foregroundStyle(AppColor.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var levelFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("Усі", selected: filter == nil) { filter = nil }
                ForEach(levels, id: \.self) { level in
                    chip(level.code, selected: filter == level.rawValue) { filter = level.rawValue }
                }
            }
        }
    }

    private func chip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: { withAnimation(.easeOut(duration: 0.2)) { action() } }) {
            Text(title)
                .font(AppFont.body(14, weight: .semibold))
                .foregroundStyle(selected ? .white : AppColor.accentDeep)
                .padding(.horizontal, 16)
                .frame(minHeight: 36)
                .background(selected ? AppColor.accent : AppColor.card, in: .capsule)
                .overlay { Capsule().stroke(selected ? .clear : AppColor.line, lineWidth: 1) }
        }
        .buttonStyle(.plain)
    }

    /// Перша книжка кожного рівня — безкоштовна
    private func isFree(_ book: StoryBook) -> Bool {
        book.levels.contains { level in
            books.first { $0.levels.contains(level) }?.id == book.id
        }
    }
}

/// Картка книжки: обкладинка, рівень, назва, опис, граматика і прогрес читання
private struct BookCard: View {
    let book: StoryBook
    let locked: Bool
    let score: Int?

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(book.cover)
                .resizable()
                .scaledToFill()
                .frame(width: 96, height: 128)
                .clipShape(.rect(cornerRadius: 12))
                .shadow(color: .black.opacity(0.15), radius: 6, y: 3)

            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Text(book.level)
                        .font(AppFont.body(12, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(AppColor.accent, in: .capsule)
                    Text("Книжка \(book.number)")
                        .font(AppFont.body(12, weight: .medium))
                        .foregroundStyle(AppColor.muted)
                    Spacer(minLength: 0)
                    status
                }
                Text(book.title)
                    .font(AppFont.title(19))
                    .foregroundStyle(AppColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(book.subtitle)
                    .font(AppFont.body(13))
                    .foregroundStyle(AppColor.muted)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(book.chapterCount) розділів · \(book.practise.joined(separator: " · "))")
                    .font(AppFont.body(12))
                    .foregroundStyle(AppColor.accentDeep)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .cardStyle()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var status: some View {
        if locked {
            Label("Plus", systemImage: "lock.fill")
                .font(AppFont.body(12, weight: .bold))
                .foregroundStyle(AppColor.accentDeep)
        } else if let score {
            Text(score >= 100 ? "✓ Прочитано" : "📖 \(score)%")
                .font(AppFont.body(12, weight: .bold))
                .foregroundStyle(score >= 100 ? AppColor.correct : AppColor.accentDeep)
        }
    }
}
