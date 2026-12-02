import Foundation

/// Усі зовнішні посилання в одному місці.
/// Сторінки лежать у репозиторії WordLife- (папка docs/lifegrammar) і публікуються через GitHub Pages.
enum AppLinks {
    private static let base = "https://ksengo06.github.io/WordLife-/docs/lifegrammar"

    static let privacy = URL(string: "\(base)/privacy-policy.html")!
    static let terms = URL(string: "\(base)/terms-of-use.html")!
    static let support = URL(string: "\(base)/support.html")!
    static let feedback = URL(string: "mailto:grigorivoksana@gmail.com?subject=LifeGrammar")!
}
