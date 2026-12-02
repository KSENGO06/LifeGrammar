import SwiftUI

/// Спільні шматочки для екранів «Нагадування» і «Налаштування»:
/// заголовок секції та кремова картка з рамкою, як усюди в додатку.
struct SettingsSection<Content: View>: View {
    let title: String
    var footer: String? = nil
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(AppFont.body(12, weight: .semibold))
                .foregroundStyle(AppColor.muted)
                .padding(.leading, 4)
            VStack(spacing: 0) { content }
                .background(AppColor.card, in: .rect(cornerRadius: 20))
                .overlay { RoundedRectangle(cornerRadius: 20).stroke(AppColor.line, lineWidth: 1) }
            if let footer {
                Text(footer)
                    .font(AppFont.body(12))
                    .foregroundStyle(AppColor.muted)
                    .padding(.horizontal, 4)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Рядок налаштувань: іконка, назва, праворуч — будь-що
struct SettingsRow<Trailing: View>: View {
    let icon: String
    let title: String
    var tint: Color = AppColor.accent
    @ViewBuilder let trailing: Trailing

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundStyle(tint)
                .frame(width: 24)
            Text(title)
                .font(AppFont.body(15))
                .foregroundStyle(tint == AppColor.wrong ? AppColor.wrong : AppColor.ink)
            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 52)
        .contentShape(.rect)
    }
}

struct SettingsDivider: View {
    var body: some View {
        Rectangle().fill(AppColor.line).frame(height: 1).padding(.leading, 52)
    }
}
