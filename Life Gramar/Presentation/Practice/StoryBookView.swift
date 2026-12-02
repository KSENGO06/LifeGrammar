import SwiftUI
import WebKit

// MARK: - Казки = справжні книжки
// Кожна книжка — готовий HTML (book1_christmas.html…) у бандлі: обкладинка, гортання
// сторінок свайпом / тапом, помаранчеві слова з граматикою, смужка прогресу.
// Натиснула на звичайне слово → переклад угорі; на помаранчеве → граматика.
// Книжка сама пам'ятає сторінку (localStorage) і повідомляє додатку прогрес → «Прочитано 40%».

struct StoryBookView: View {
    let book: StoryBook
    @State private var isLoading = true
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        BookWebView(fileName: book.html, isLoading: $isLoading) { page, total in
            // остання сторінка = «The End» → книжка прочитана на 100%
            PracticeStore.shared.record(book.id, correct: min(page + 1, total), total: total)
        }
        .ignoresSafeArea(edges: .bottom)
        .background(Color(hex: 0xFBF6EC))
        .overlay {
            if isLoading {
                ProgressView().tint(AppColor.accent)
            }
        }
        // натиснула на звичайне слово в книжці → плашка з перекладом угорі (як у вправах)
        .wordTranslation()
        .navigationTitle(book.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { dismiss() } label: { Image(systemName: "xmark") }
                    .accessibilityLabel("Закрити книжку")
            }
        }
    }
}

/// WKWebView з книжкою. Коордінатор приймає повідомлення «reader» з книжки.
struct BookWebView: UIViewRepresentable {
    let fileName: String
    @Binding var isLoading: Bool
    let onProgress: (Int, Int) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.userContentController.add(context.coordinator, name: "reader")
        config.userContentController.add(context.coordinator, name: "word")
        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.984, green: 0.965, blue: 0.925, alpha: 1)
        // гортаємо сторінки, а не прокручуємо
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        if let url = Bundle.main.url(forResource: fileName, withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "reader")
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "word")
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        let parent: BookWebView
        init(_ parent: BookWebView) { self.parent = parent }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            // слово для перекладу
            if message.name == "word" {
                if let body = message.body as? [String: Any], let word = body["word"] as? String {
                    WordTranslator.shared.lookup(word)
                }
                return
            }
            guard let body = message.body as? [String: Any],
                  let page = body["page"] as? Int,
                  let total = body["total"] as? Int, total > 0 else { return }
            parent.onProgress(page, total)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            parent.isLoading = false
        }

        /// Посилання назовні (якщо колись будуть) — у Safari, а не всередині книжки
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let url = action.request.url, url.scheme == "http" || url.scheme == "https" {
                UIApplication.shared.open(url)
                decisionHandler(.cancel)
            } else {
                decisionHandler(.allow)
            }
        }
    }
}
