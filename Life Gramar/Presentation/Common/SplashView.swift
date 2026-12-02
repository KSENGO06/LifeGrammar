import SwiftUI

/// Заставка при запуску: герой у вишиванці з темами навколо
/// (картинка grammar-app-icon-ae-topics-large-final-v2) і назва додатка.
/// Фон — той самий теплий перелив, що й у картинки, тож краї зливаються.
struct SplashView: View {
    @State private var appeared = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0xFDF4EB), Color(hex: 0xF5E0CE)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()

            VStack(spacing: 8) {
                Image("grammar-app-icon-ae-topics-large-final-v2")
                    .resizable()
                    .scaledToFit()
                    // м'яко розчиняємо краї квадратної картинки у фоні
                    .mask(
                        RadialGradient(colors: [.black, .black, .clear],
                                       center: .center, startRadius: 0, endRadius: 210)
                    )
                    .frame(maxWidth: 420)
                    .scaleEffect(appeared ? 1 : 0.92)

                (Text("Life") + Text("Grammar").foregroundColor(AppColor.accent))
                    .font(AppFont.title(36, bold: true))
                    .foregroundStyle(AppColor.ink)
                Text("Граматика крок за кроком — з усмішкою")
                    .font(AppFont.body(15))
                    .foregroundStyle(AppColor.muted)
            }
            .padding(.horizontal, 12)
            .opacity(appeared ? 1 : 0)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.6)) { appeared = true }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("LifeGrammar")
    }
}

#Preview { SplashView() }
