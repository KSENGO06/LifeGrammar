import Foundation

/// Порівнює відповідь користувача з правильною — «по-людськи»:
/// не зважає на великі/малі літери, зайві пробіли, різні апострофи
/// і крапку чи знак оклику в кінці.
enum AnswerChecker {

    static func normalize(_ text: String) -> String {
        var s = text.lowercased()
            .replacingOccurrences(of: "’", with: "'")
            .replacingOccurrences(of: "…", with: " ")
            .replacingOccurrences(of: "...", with: " ")
        // пробіл перед розділовим знаком: "tired ," → "tired,"
        s = s.replacingOccurrences(of: #"\s+([,.!?])"#, with: "$1", options: .regularExpression)
        // кілька пробілів → один
        s = s.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        s = s.trimmingCharacters(in: .whitespaces)
        // крапка / ! / ? у самому кінці не важливі
        while let last = s.last, ".!?".contains(last) { s.removeLast() }
        return s.trimmingCharacters(in: .whitespaces)
    }

    /// М'якша перевірка: великі/малі літери й розділові знаки не важливі.
    /// "when taras got to the station the train had already left" = "When Taras got to the station, the train had already left."
    static func normalizeIgnoringPunctuation(_ text: String) -> String {
        var s = normalize(text)
        // лапки, коми, крапки, тире, двокрапки тощо → пробіл (апостроф у словах лишаємо: Taras's, don't)
        s = s.replacingOccurrences(of: #"[,.!?;:"«»“”„()\[\]…–—-]"#, with: " ", options: .regularExpression)
        s = s.replacingOccurrences(of: #"\s'|'\s|^'|'$"#, with: " ", options: .regularExpression)
        s = s.replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        return s.trimmingCharacters(in: .whitespaces)
    }

    static func isCorrectIgnoringPunctuation(_ input: String, accepted: [String]) -> Bool {
        let given = normalizeIgnoringPunctuation(input)
        guard !given.isEmpty else { return false }
        return accepted.contains { normalizeIgnoringPunctuation($0) == given }
    }

    static func isCorrect(_ input: String, accepted: [String]) -> Bool {
        let given = normalize(input)
        guard !given.isEmpty else { return false }
        return accepted.contains { normalize($0) == given }
    }
}
