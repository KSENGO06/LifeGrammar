import CoreText
import Foundation

/// Підключає шрифти з Resources/Fonts при запуску додатка.
/// Зазвичай для цього в Info.plist пишуть список UIAppFonts,
/// але кодом простіше: беремо ВСІ .ttf із бандла і реєструємо їх.
enum FontRegistrar {
    static func registerAll() {
        let urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? []
        for url in urls {
            var error: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                print("⚠️ Font not registered:", url.lastPathComponent)
            }
        }
    }
}
