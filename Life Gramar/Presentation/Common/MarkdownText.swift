import Foundation
import SwiftUI

// У JSON є **жирний** і ~~закреслений~~ текст у форматі Markdown.
// AttributedString(markdown:) перетворює його на стилізований текст.
// inlineOnlyPreservingWhitespace — розбираємо лише «всередині рядка»
// (жирний, курсив, закреслення) і не чіпаємо пробіли.

extension Text {
    init(markdown: String) {
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .inlineOnlyPreservingWhitespace
        )
        if let attributed = try? AttributedString(markdown: markdown, options: options) {
            self.init(attributed)
        } else {
            self.init(verbatim: markdown)   // якщо щось пішло не так — просто текст
        }
    }
}
