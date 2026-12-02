import SwiftUI

struct TopicCard: View {
    let topic: Topic
    var isLocked: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Картинка на всю ширину картки, висота — за її пропорціями (нічого не обрізається)
            cover
                .frame(maxWidth: .infinity)
                .overlay(alignment: .topTrailing) {
                    if isLocked {
                        Label("Plus", systemImage: "lock.fill")
                            .font(AppFont.body(12, weight: .bold))
                            .foregroundStyle(AppColor.accentDeep)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(AppColor.card, in: .capsule)
                            .padding(12)
                    } else if ProgressStore.shared.isCompleted(topic.id) {
                        Label("Пройдено", systemImage: "checkmark")
                            .font(AppFont.body(12, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(AppColor.accent, in: .capsule)
                            .padding(12)
                    }
                }

            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text("\(topic.number)")
                    .font(AppFont.body(13, weight: .bold))
                    .foregroundStyle(AppColor.accent)
                Text(topic.title)
                    .font(AppFont.body(16, weight: .semibold))
                    .foregroundStyle(AppColor.ink)
                    .multilineTextAlignment(.leading)
                    // Без обмеження кількості рядків
                    .lineLimit(nil)
                    // Скільки треба рядків — стільки й займає, без "…"
                    .fixedSize(horizontal: false, vertical: true)
                    // Займає всю ширину, що лишилась, текст притиснутий вліво
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14)
        }
        .background(AppColor.card)
        .clipShape(.rect(cornerRadius: 20))
        // Тонка рамка по заокругленому краю
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(AppColor.line, lineWidth: 1)
        }
        // М'яка тінь — картка «лежить» над фоном (після clipShape, щоб не обрізалась)
        .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
    }

    @ViewBuilder
    private var cover: some View {
        if UIImage(named: topic.coverImage) != nil {
            Image(topic.coverImage)
                .resizable()
                .scaledToFit()
        } else {
            // Заглушка, поки обкладинки нема в Assets
            ZStack {
                AppColor.line
                Text("\(topic.number)")
                    .font(AppFont.title(56))
                    .foregroundStyle(AppColor.muted)
            }
            .aspectRatio(3/2, contentMode: .fit)
        }
    }
}
