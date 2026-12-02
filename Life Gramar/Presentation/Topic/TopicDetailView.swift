import SwiftUI

struct TopicDetailView: View {
    @State private var viewModel: TopicDetailViewModel

    init(topic: Topic) {
        _viewModel = State(initialValue: TopicDetailViewModel(topic: topic))
    }

    var body: some View {
        VStack(spacing: 0) {
            // Перемикач «Rules / Exercises» — завжди вгорі, не скролиться
            Picker("Section", selection: $viewModel.selectedTab) {
                ForEach(TopicDetailViewModel.Tab.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)

            content
        }
        .appBackground()
        .navigationTitle("\(viewModel.topic.id.prefix(2).uppercased()) · \(viewModel.topic.number)")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            viewModel.load()
            ProgressStore.shared.markOpened(viewModel.topic.id)   // для профілю
        }
    }

    @State private var isCheatSheetZoomed = false

    private func comingSoonWithCheatSheet(_ image: UIImage) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                Label("Вправи для цієї теми скоро з'являться", systemImage: "hourglass")
                    .font(AppFont.body(14, weight: .semibold))
                    .foregroundStyle(AppColor.muted)
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .onTapGesture { isCheatSheetZoomed = true }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 24)
        }
        .fullScreenCover(isPresented: $isCheatSheetZoomed) {
            ZoomableImageView(image: image) { isCheatSheetZoomed = false }
        }
    }

    @ViewBuilder
    private var content: some View {
        if let lesson = viewModel.lesson {
            // switch всередині ViewBuilder: показуємо одну з двох вкладок
            switch viewModel.selectedTab {
            case .rules:
                RulesView(lesson: lesson, cheatSheetName: viewModel.cheatSheetName, topicID: viewModel.topic.id)
            case .exercises:
                ExercisesView(exercises: lesson.exercises, topicID: viewModel.topic.id)
            }
        } else if viewModel.errorMessage != nil, let image = UIImage(named: viewModel.cheatSheetName) {
            // Тема ще без уроку (C1), але шпаргалка вже є
            comingSoonWithCheatSheet(image)
        } else if viewModel.errorMessage != nil, viewModel.topic.id.hasPrefix("c1") {
            ContentUnavailableView("Тема готується", systemImage: "hourglass",
                                   description: Text("Правила й вправи для цієї теми C1 з'являться в наступних оновленнях."))
        } else if let error = viewModel.errorMessage {
            ContentUnavailableView(error, systemImage: "exclamationmark.triangle")
        } else {
            ProgressView().frame(maxHeight: .infinity)
        }
    }
}
