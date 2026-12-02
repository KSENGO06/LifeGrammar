import SwiftUI

struct TopicListView: View {
    @State private var viewModel: TopicListViewModel
    @State private var showPaywall = false
    private let subscriptions = SubscriptionStore.shared

    init(level: Level) {
        _viewModel = State(initialValue: TopicListViewModel(level: level))
    }

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                // «Практика рівня» — вправи на всю граматику рівня (поки A1, A2)
                if PracticeRepository.exists(viewModel.level) {
                    NavigationLink {
                        LevelPracticeView(level: viewModel.level)
                    } label: {
                        PracticeEntryCard(level: viewModel.level)
                    }
                    .buttonStyle(.plain)
                }
                if !subscriptions.hasFullAccess && viewModel.topics.count > SubscriptionStore.freeTopicsPerLevel {
                    freeBanner
                }
                ForEach(viewModel.topics) { topic in
                    if subscriptions.isLocked(topic) {
                        // теми після 10-ї — лише з Plus
                        Button { showPaywall = true } label: {
                            TopicCard(topic: topic, isLocked: true)
                        }
                        .buttonStyle(.plain)
                    } else {
                        NavigationLink(value: topic) {
                            TopicCard(topic: topic)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
        }
        .appBackground()
        .sheet(isPresented: $showPaywall) { PaywallView() }
        .navigationTitle("\(viewModel.level.code) · \(viewModel.level.title)")
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if let error = viewModel.errorMessage {
                ContentUnavailableView(error, systemImage: "exclamationmark.triangle")
            } else if viewModel.isLoaded && viewModel.topics.isEmpty {
                // Рівень відкритий, але тем ще немає
                ContentUnavailableView(
                    "Теми скоро з'являться",
                    systemImage: "book.closed",
                    description: Text("Ми вже готуємо теми для цього рівня.")
                )
            }
        }
        .task { viewModel.load() }
    }

    /// «Перші 10 тем — безкоштовно» над списком тем
    private var freeBanner: some View {
        Button { showPaywall = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "lock.open.fill")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(AppColor.accent, in: .circle)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Перші \(SubscriptionStore.freeTopicsPerLevel) тем — безкоштовно")
                        .font(AppFont.body(15, weight: .semibold))
                        .foregroundStyle(AppColor.ink)
                    Text("Решта \(viewModel.topics.count - SubscriptionStore.freeTopicsPerLevel) — з LifeGrammar Plus")
                        .font(AppFont.body(13))
                        .foregroundStyle(AppColor.muted)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").foregroundStyle(AppColor.muted)
            }
            .padding(14)
            .background(AppColor.card, in: .rect(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).stroke(AppColor.accent, lineWidth: 1.5) }
        }
        .buttonStyle(.plain)
    }
}
