import SwiftUI

/// «Збережені шпаргалки»: лише картинки шпаргалок, без уроку.
/// Натиснув — відкривається на весь екран з масштабуванням.
struct FavoritesView: View {
    private let favorites = FavoritesStore.shared
    @State private var sheets: [Sheet] = []
    @State private var opened: Sheet?

    struct Sheet: Identifiable, Hashable {
        let topicID: String
        let imageName: String
        let caption: String
        var id: String { topicID }
    }

    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            if sheets.isEmpty {
                emptyState
            } else {
                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(sheets) { sheet in
                        Button { opened = sheet } label: { tile(sheet) }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button("Прибрати зі збережених", systemImage: "star.slash") {
                                    favorites.toggle(sheet.topicID)
                                }
                            }
                    }
                }
                .padding(20)
            }
        }
        .appBackground()
        .navigationTitle("Збережені шпаргалки")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear(perform: load)
        .onChange(of: favorites.topicIDs) { load() }
        .fullScreenCover(item: $opened) { sheet in
            if let image = UIImage(named: sheet.imageName) {
                ZoomableImageView(image: image) { opened = nil }
                    .overlay(alignment: .topLeading) {
                        ShareLink(item: Image(uiImage: image),
                                  preview: SharePreview(sheet.caption, image: Image(uiImage: image))) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(AppColor.ink)
                                .frame(width: 44, height: 44)
                                .background(AppColor.card, in: .circle)
                        }
                        .accessibilityLabel("Поділитися або зберегти у Фото")
                        .padding(.leading, 16)
                        .padding(.top, 8)
                    }
            }
        }
    }

    /// id тем → назви картинок шпаргалок (cover_b1_13 → cheatsheet_b1_13)
    private func load() {
        let repository = BundleTopicRepository()
        var all: [String: Topic] = [:]
        for level in Level.allCases {
            for topic in (try? repository.topics(for: level)) ?? [] { all[topic.id] = topic }
        }
        sheets = favorites.topicIDs.compactMap { id in
            guard let topic = all[id] else { return nil }
            let level = ProgressStore.level(forTopicID: id)?.code ?? ""
            return Sheet(topicID: id,
                         imageName: topic.coverImage.replacingOccurrences(of: "cover_", with: "cheatsheet_"),
                         caption: "\(level) · \(topic.number) · \(topic.title)")
        }
    }

    private func tile(_ sheet: Sheet) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let image = UIImage(named: sheet.imageName) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(.rect(cornerRadius: 14))
                    .shadow(color: AppColor.ink.opacity(0.08), radius: 6, y: 3)
            }
            Text(sheet.caption)
                .font(AppFont.body(12, weight: .medium))
                .foregroundStyle(AppColor.muted)
                .lineLimit(2)
                .multilineTextAlignment(.leading)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image("mascot").resizable().scaledToFit().frame(height: 130).accessibilityHidden(true)
            Text("Тут поки порожньо")
                .font(AppFont.title(22))
                .foregroundStyle(AppColor.ink)
            Text("Відкрий тему і натисни ☆ у кутку шпаргалки — вона збережеться тут.")
                .font(AppFont.body(14))
                .foregroundStyle(AppColor.muted)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 60)
        .padding(.horizontal, 20)
    }
}
