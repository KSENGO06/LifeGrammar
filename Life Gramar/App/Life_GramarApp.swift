import SwiftUI
#if canImport(GoogleSignIn)
import GoogleSignIn
#endif

@main
struct LifeGrammarApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    /// Чи людина вже пройшла екран входу. Щоб побачити його знову — видали додаток із симулятора.
    @AppStorage("didFinishAuth") private var didFinishAuth = false
    /// Заставка показується при кожному запуску ~2 секунди
    @State private var showSplash = true
    /// Яка вкладка відкрита в нижньому меню
    @State private var selectedTab: AppTab = .home
    @Environment(\.scenePhase) private var scenePhase
    /// Тест на рівень пропонуємо один раз після входу
    @AppStorage("placement.offered") private var placementOffered = false
    @AppStorage("placement.level") private var recommendedLevel = ""

    // init() викликається один раз при запуску — ідеальне місце, щоб підключити шрифти
    init() {
        FontRegistrar.registerAll()
        AuthManager.configure()   // Firebase + Google (якщо файл GoogleService-Info.plist є)
    }

    var body: some Scene {
        WindowGroup {
            ZStack {
                if didFinishAuth {
                    // Нижнє меню: Головна · Рівні · Книжки · Повторення · Профіль
                    TabView(selection: $selectedTab) {
                        HomeView(selectedTab: $selectedTab)
                            .tabItem { Label("Головна", systemImage: "house") }
                            .tag(AppTab.home)
                        LevelSelectionView()
                            .tabItem { Label("Рівні", systemImage: "books.vertical") }
                            .tag(AppTab.levels)
                        LibraryView()
                            .tabItem { Label("Книжки", systemImage: "book") }
                            .tag(AppTab.books)
                        ReviewView()
                            .tabItem { Label("Повторення", systemImage: "arrow.triangle.2.circlepath") }
                            .badge(ReviewStore.shared.dueCount)
                            .tag(AppTab.review)
                        ProfileView()
                            .tabItem { Label("Профіль", systemImage: "person.crop.circle") }
                            .tag(AppTab.profile)
                    }
                    .tint(AppColor.accent)
                    .fullScreenCover(isPresented: Binding(
                        get: { !placementOffered && !showSplash },
                        set: { if !$0 { placementOffered = true } })) {
                        PlacementTestView { level in
                            placementOffered = true
                            if let level {
                                recommendedLevel = level.rawValue
                                selectedTab = .levels
                            }
                        }
                    }
                } else {
                    AuthView { withAnimation { didFinishAuth = true } }
                }

                if showSplash {
                    SplashView()
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            // повернення з вікна входу Google
            .onOpenURL { url in
                #if canImport(GoogleSignIn)
                GIDSignIn.sharedInstance.handle(url)
                #endif
            }
            // натиснули на сповіщення → Головна з «Продовжити»
            .onReceive(NotificationCenter.default.publisher(for: .openHomeFromNotification)) { _ in
                selectedTab = .home
            }
            // щоразу, як додаток відкривається, оновлюємо «рятівник серії»
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { ReminderManager.shared.refreshStreakSaver() }
            }
            .preferredColorScheme(.light)   // дизайн лише світлий
            .task {
                // чи є підписка Plus (і ціни для екрана оплати)
                await SubscriptionStore.shared.loadProducts()
            }
            .task {
                try? await Task.sleep(for: .seconds(2))
                withAnimation(.easeOut(duration: 0.45)) { showSplash = false }
            }
        }
    }
}
