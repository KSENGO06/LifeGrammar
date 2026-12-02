import SwiftUI

struct LevelCard: View {
    let level: Level
    let topicCount: Int
    @AppStorage("placement.level") private var recommendedLevel = ""

    var body: some View {
        HStack(spacing: 16) {
            Text(level.code)
                .font(AppFont.title(24))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(AppColor.accent, in: .circle)   // усі рівні однаково активні

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(level.title)
                        .font(AppFont.body(18, weight: .semibold))
                        .foregroundStyle(AppColor.ink)
                    if recommendedLevel == level.rawValue {
                        Text("Твій рівень")
                            .font(AppFont.body(11, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(AppColor.accent, in: .capsule)
                    }
                }
                // Підпис лише інформує, але нічого не блокує
                let done = ProgressStore.shared.completedCount(in: level)
                Text(topicCount > 0 ? "\(topicCount) \(Self.topicsWord(topicCount)) · \(done) пройдено" : "Теми скоро з'являться")
                    .font(AppFont.body(14))
                    .foregroundStyle(AppColor.muted)
                if topicCount > 0 {
                    ProgressView(value: Double(done), total: Double(topicCount))
                        .tint(AppColor.accent)
                        .frame(maxWidth: 150)
                        .padding(.top, 2)
                }
            }
            Spacer()

            Image(systemName: "chevron.right")
                .foregroundStyle(AppColor.muted)
        }
        .padding(16)
        .background(AppColor.card, in: .rect(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(AppColor.line, lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.06), radius: 10, y: 4)
    }

    /// 1 тема, 2–4 теми, 5+ тем
    static func topicsWord(_ n: Int) -> String {
        let lastTwo = n % 100, last = n % 10
        if (11...14).contains(lastTwo) { return "тем" }
        if last == 1 { return "тема" }
        if (2...4).contains(last) { return "теми" }
        return "тем"
    }
}
