import SwiftUI

struct LevelSelectionView: View {
    @State private var viewModel = LevelSelectionViewModel()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    // Заголовок + герой у вишиванці праворуч
                    HStack(alignment: .center, spacing: 8) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Обери свій рівень")
                                .font(AppFont.title(32))
                                .foregroundStyle(AppColor.ink)
                            Text("Граматика крок за кроком — з усмішкою")
                                .font(AppFont.body(16))
                                .foregroundStyle(AppColor.muted)
                        }
                        Spacer(minLength: 0)
                        Image("mascot")
                            .resizable()
                            .scaledToFit()
                            .frame(height: 104)
                            .accessibilityHidden(true)
                    }
                    .padding(.bottom, 8)

                    // Кожен рівень відкривається — людина обирає той, що їй підходить
                    ForEach(Level.allCases) { level in
                        NavigationLink(value: level) {
                            LevelCard(level: level, topicCount: viewModel.count(for: level))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(20)
            }
            .appBackground()
            .navigationDestination(for: Level.self) { level in
                TopicListView(level: level)
            }
            .navigationDestination(for: Topic.self) { topic in
                TopicDetailView(topic: topic)
            }
        }
        .task { viewModel.load() }
    }
}

#Preview { LevelSelectionView() }
