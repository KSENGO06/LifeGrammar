import UIKit
import UserNotifications

/// Потрібен лише для сповіщень:
/// • показувати банер навіть тоді, коли додаток відкритий;
/// • після натискання на сповіщення відкривати Головну.
final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    /// Сповіщення прийшло, коли додаток на екрані — все одно показуємо банер
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound, .list]
    }

    /// Людина натиснула на сповіщення
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse) async {
        await MainActor.run {
            NotificationCenter.default.post(name: .openHomeFromNotification, object: nil)
        }
    }
}

extension Notification.Name {
    static let openHomeFromNotification = Notification.Name("openHomeFromNotification")
}
