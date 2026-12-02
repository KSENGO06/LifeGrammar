import SwiftUI

// Вкладка «Rules»: шпаргалка → головна ідея → розділи з правилами.
// Дизайн поки простий — погодимо в кінці.

struct RulesView: View {
    let lesson: Lesson
    let cheatSheetName: String
    var topicID: String = ""
    @State private var isZoomed = false
    private let favorites = FavoritesStore.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text(lesson.title)
                    .font(AppFont.title(26))
                    .foregroundStyle(AppColor.ink)
                    .fixedSize(horizontal: false, vertical: true)

                cheatSheet

                // Головна ідея
                VStack(alignment: .leading, spacing: 8) {
                    Text("Головна ідея")
                        .font(AppFont.body(13, weight: .bold))
                        .foregroundStyle(AppColor.accent)
                    TranslatableText(markdown: lesson.rules.intro)
                        .font(AppFont.body(16))
                        .foregroundStyle(AppColor.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    BlocksView(blocks: lesson.rules.introBlocks)
                }
                .cardStyle()

                ForEach(Array(lesson.rules.sections.enumerated()), id: \.offset) { _, section in
                    RuleSectionView(section: section)
                }
            }
            .padding(20)
        }
        .translatableLinks()   // натисни англійське слово — переклад угорі
        .fullScreenCover(isPresented: $isZoomed) {
            if let image = UIImage(named: cheatSheetName) {
                ZoomableImageView(image: image) { isZoomed = false }
            }
        }
    }

    @ViewBuilder
    private var cheatSheet: some View {
        if let image = UIImage(named: cheatSheetName) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                // рамки не треба: у шпаргалки вже є своя картка з заокругленими кутами
                .onTapGesture { isZoomed = true }
                // ⭐ на самій шпаргалці — зберегти картинку в «Збережені шпаргалки»
                .overlay(alignment: .topTrailing) {
                    if !topicID.isEmpty {
                        let saved = favorites.contains(topicID)
                        Button {
                            favorites.toggle(topicID)
                        } label: {
                            Image(systemName: saved ? "star.fill" : "star")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(AppColor.accent)
                                .frame(width: 40, height: 40)
                                .background(AppColor.card.opacity(0.95), in: .circle)
                                .shadow(color: AppColor.ink.opacity(0.12), radius: 4, y: 2)
                        }
                        .sensoryFeedback(.selection, trigger: saved)
                        .accessibilityLabel(saved ? "Прибрати шпаргалку зі збережених" : "Зберегти шпаргалку")
                        .padding(10)
                    }
                }
        }
    }
}

// MARK: - Один розділ (Правило 1, Як не треба, Діалог, Слова)

struct RuleSectionView: View {
    let section: RuleSection

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(section.title)
                    .font(AppFont.title(20))
                    .foregroundStyle(AppColor.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle = section.subtitle {
                    Text(subtitle)
                        .font(AppFont.body(14))
                        .foregroundStyle(AppColor.muted)
                }
            }

            if let words = section.words {
                Text(words.joined(separator: " · "))
                    .font(AppFont.body(16, weight: .medium))
                    .foregroundStyle(AppColor.ink)
            }

            BlocksView(blocks: section.blocks)
        }
        .cardStyle()
    }
}

// MARK: - Список блоків: кожен тип малюємо по-своєму

struct BlocksView: View {
    let blocks: [LessonBlock]

    var body: some View {
        ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
            BlockView(block: block)
        }
    }
}

struct BlockView: View {
    let block: LessonBlock

    var body: some View {
        switch block.type {
        case "text":
            TranslatableText(markdown: block.text ?? "")
                .font(AppFont.body(15))
                .foregroundStyle(AppColor.ink)
                .fixedSize(horizontal: false, vertical: true)

        case "bullets", "numbered":
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array((block.items ?? []).enumerated()), id: \.offset) { index, item in
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text(block.type == "numbered" ? "\(index + 1)." : "•")
                            .foregroundStyle(AppColor.accent)
                        TranslatableText(markdown: item)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .font(AppFont.body(15))
                    .foregroundStyle(AppColor.ink)
                }
            }

        case "table":
            TableBlockView(columns: block.columns ?? [], rows: block.rows ?? [])

        case "check":
            QuickCheckView(question: block.question ?? "",
                           options: block.options ?? [],
                           answer: block.answer ?? "")

        case "dialogue":
            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array((block.lines ?? []).enumerated()), id: \.offset) { _, line in
                    TranslatableText(markdown: (line.speaker.map { "**\($0):** " } ?? "") + line.text)
                        .font(AppFont.body(15))
                        .foregroundStyle(AppColor.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

        default:
            EmptyView()
        }
    }
}

// MARK: - Таблиця

struct TableBlockView: View {
    let columns: [String]
    let rows: [[String]]

    var body: some View {
        // Grid (iOS 16+) вирівнює клітинки у стовпчики, як справжня таблиця
        Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 8) {
            if !columns.allSatisfy(\.isEmpty) {
                GridRow {
                    ForEach(Array(columns.enumerated()), id: \.offset) { _, title in
                        TranslatableText(markdown: title)
                            .font(AppFont.body(13, weight: .bold))
                            .foregroundStyle(AppColor.muted)
                    }
                }
                Divider()
            }
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                GridRow {
                    ForEach(Array(row.enumerated()), id: \.offset) { _, cell in
                        TranslatableText(markdown: cell)
                            .font(AppFont.body(14))
                            .foregroundStyle(AppColor.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(12)
        .background(AppColor.cream, in: .rect(cornerRadius: 12))
    }
}

// MARK: - «Швидка перевірка» під кожним правилом

struct QuickCheckView: View {
    let question: String
    let options: [String]
    let answer: String
    @State private var picked: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Швидка перевірка")
                .font(AppFont.body(12, weight: .bold))
                .foregroundStyle(AppColor.accent)
            TranslatableText(markdown: question)
                .font(AppFont.body(15))
                .fixedSize(horizontal: false, vertical: true)
            OptionButtons(options: options, answer: answer, picked: $picked)
        }
        .padding(12)
        .background(AppColor.cream, in: .rect(cornerRadius: 12))
    }
}

// MARK: - Спільний стиль картки

extension View {
    func cardStyle() -> some View {
        self
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(AppColor.card, in: .rect(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).stroke(AppColor.line, lineWidth: 1) }
    }
}
