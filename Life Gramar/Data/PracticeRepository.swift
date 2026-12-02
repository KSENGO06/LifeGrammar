import Foundation
import Observation

/// Читає Resources/{level}_practice.json
enum PracticeRepository {
    private static func url(_ level: Level) -> URL? {
        Bundle.main.url(forResource: "\(level.rawValue)_practice", withExtension: "json")
    }

    /// Чи є практика для рівня (поки A1 і A2)
    static func exists(_ level: Level) -> Bool { url(level) != nil }

    static func load(_ level: Level) -> LevelPractice? {
        guard let url = url(level), let data = try? Data(contentsOf: url) else { return nil }
        do {
            return try JSONDecoder().decode(LevelPractice.self, from: data)
        } catch {
            print("❌ \(level.code) practice:", error)   // у консолі видно, де помилка в JSON
            return nil
        }
    }
}

/// Книжки: усі файли story_*.json у бандлі (вкладка «Книжки»)
enum StoryRepository {
    static func all() -> [StoryBook] {
        let urls = Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? []
        return urls
            .filter { $0.lastPathComponent.hasPrefix("story_") }
            .compactMap { url -> StoryBook? in
                guard let data = try? Data(contentsOf: url) else { return nil }
                do { return try JSONDecoder().decode(StoryBook.self, from: data) }
                catch { print("❌ \(url.lastPathComponent):", error); return nil }
            }
            .sorted { $0.number < $1.number }
    }
}

/// Найкращий результат кожної вправи практики (у відсотках), зберігається в UserDefaults
@Observable
final class PracticeStore {
    static let shared = PracticeStore()
    private let key = "practice.bestScores"
    private(set) var best: [String: Int] = [:]

    init() {
        best = (UserDefaults.standard.dictionary(forKey: key) as? [String: Int]) ?? [:]
    }

    func record(_ id: String, correct: Int, total: Int) {
        guard total > 0 else { return }
        let percent = correct * 100 / total
        if percent > (best[id] ?? -1) {
            best[id] = percent
            UserDefaults.standard.set(best, forKey: key)
        }
    }

    func score(_ id: String) -> Int? { best[id] }
}

/// Перевірка перекладу: регістр, розділові знаки і скорочення не важливі.
/// «I'm tired» = «I am tired», «didn't» = «did not», «Odessa» = «Odesa».
enum TranslationChecker {
    /// Обидві відповіді зводимо до однієї форми — зі скороченнями.
    private static let rules: [(String, String)] = [
        (#"\bodessa\b"#, "odesa"),
        (#"\b(\w+)'s (got|been)\b"#, "$1 has $2"),   // Grandma's got = Grandma has got
        (#"\bcan not\b|\bcannot\b"#, "can't"),
        (#"\bwill not\b"#, "won't"),
        (#"\bshall not\b"#, "shan't"),
        (#"\b(do|does|did|is|are|was|were|have|has|had|could|would|should|must|need|might) not\b"#, "$1n't"),
        (#"\bi am\b"#, "i'm"),
        (#"\b(you|we|they) are\b"#, "$1're"),
        (#"\b(he|she|it|that|there|what|where|who|here) (is|has)\b"#, "$1's"),
        (#"\b(i|you|we|they) have\b"#, "$1've"),
        (#"\b(i|you|he|she|it|we|they|that|there) will\b"#, "$1'll"),
        (#"\b(i|you|he|she|it|we|they) (would|had)\b"#, "$1'd"),
        // «he's not» = «he isn't», «you're not» = «you aren't», «I've not» = «I haven't»
        (#"\b(\w+)'s not\b"#, "$1 isn't"),
        (#"\b(\w+)'re not\b"#, "$1 aren't"),
        (#"\b(\w+)'ve not\b"#, "$1 haven't"),
    ]

    /// Слова, які в перекладі рівноцінні (зводимо до одного)
    private static let synonyms: [(String, String)] = [
        (#"\b(performance|show)\b"#, "play"),
        (#"\bperformances\b"#, "plays"),
        (#"\bmovies?\b"#, "film"),
        (#"\b(mom|mommy|mummy|mother)\b"#, "mum"),
        (#"\b(dad|daddy)\b"#, "father"),
        (#"\b(grandmother|granny|grandma)\b"#, "grandma"),
        (#"\b(grandfather|grandad|granddad)\b"#, "grandpa"),
        (#"\bapartment\b"#, "flat"),
        (#"\bstore\b"#, "shop"),
        (#"\bvacation\b"#, "holiday"),
        (#"\b(pictures?)\b"#, "photo"),
        (#"\bphotos\b"#, "photo"),
        (#"\bbake\b"#, "make"), (#"\bbakes\b"#, "makes"), (#"\bbaked\b"#, "made"), (#"\bbaking\b"#, "making"),
        (#"\bpie\b"#, "cake"),
        (#"\btelephone\b"#, "phone"),
        (#"\b(ok|okay)\b"#, "all right"),
        (#"\bcannot\b"#, "can't"),
    ]

    /// «said that he» = «said he»: that після дієслів мовлення й думки — необов'язкове
    private static let optionalThat =
        #"\b(said|says|say|told \w+|tell \w+|tells \w+|thought|think|thinks|knew|know|knows|believe|believed|hope|hoped|promised|explained|realised|realized|felt|feel|admitted|agreed|decided|suppose|supposed|sure|afraid|glad|clear|true|seems|seemed|noticed|heard|wish|claimed|announced|mentioned|warned \w+|reminded \w+) that\b"#

    static func canonical(_ text: String, strictArticles: Bool = true) -> String {
        var s = AnswerChecker.normalizeIgnoringPunctuation(text)
        for (pattern, template) in rules {
            s = s.replacingOccurrences(of: pattern, with: template, options: .regularExpression)
        }
        for (pattern, word) in synonyms {
            s = s.replacingOccurrences(of: pattern, with: word, options: .regularExpression)
        }
        s = s.replacingOccurrences(of: optionalThat, with: "$1", options: .regularExpression)
        if !strictArticles {
            // a / an / the у перекладі не робимо помилкою (якщо тема — не артиклі)
            s = s.replacingOccurrences(of: #"\b(a|an|the)\b"#, with: "·", options: .regularExpression)
        }
        return s
    }

    /// Підрядне речення може стояти і на початку, і в кінці:
    /// «If it is sunny, we will go…» = «We will go… if it is sunny»
    private static let conjunctions = "if|when|unless|before|after|as soon as|although|though|even though|because|while|whereas|once|until|even if|provided that|providing that|as long as|in case|since"

    static func orderVariants(_ answer: String) -> [String] {
        var out = [answer]
        let s = answer.trimmingCharacters(in: .whitespaces)
        // «Conj A, B.» → «B conj A.»
        if let r = s.range(of: #"^(\#(conjunctions))\s+([^,]+),\s*(.+?)[.!?]*$"#,
                           options: [.regularExpression, .caseInsensitive]) {
            let m = String(s[r])
            let parts = m.components(separatedBy: ",")
            if parts.count >= 2 {
                let first = parts[0]
                let rest = parts.dropFirst().joined(separator: ",")
                out.append(rest + " " + first)
            }
        }
        // «B conj A.» → «Conj A, B.»
        if let r = s.range(of: #"\s(\#(conjunctions))\s"#, options: [.regularExpression, .caseInsensitive]),
           r.lowerBound > s.startIndex {
            let main = s[..<r.lowerBound]
            let sub = s[r.lowerBound...].trimmingCharacters(in: .whitespaces)
            out.append(sub + ", " + String(main))
        }
        return out
    }

    static func isCorrect(_ input: String, accepted: [String],
                          strictArticles: Bool = true, dialogue: Bool = false) -> Bool {
        let given = canonical(input, strictArticles: strictArticles)
        guard !given.isEmpty else { return false }
        let variants = accepted.flatMap(orderVariants).map { canonical($0, strictArticles: strictArticles) }
        if variants.contains(given) { return true }
        // діалог: людина могла написати обидві репліки — достатньо, щоб відповідь закінчувалась правильною реплікою
        if dialogue {
            return variants.contains { !$0.isEmpty && (given.hasSuffix(" " + $0) || given == $0) }
        }
        return false
    }

    /// Одна дрібна одруківка в одному слові («peope» замість «people») — рахуємо правильно,
    /// але повертаємо слово, щоб показати «Перевір написання».
    /// Граматичні зміни (work → works, then → than, were → where) одруківкою НЕ вважаються.
    static func typoMatch(_ input: String, accepted: [String]) -> String? {
        let given = canonical(input).split(separator: " ").map(String.init)
        for answer in accepted {
            let words = canonical(answer).split(separator: " ").map(String.init)
            guard given.count == words.count else { continue }
            let diffs = zip(given, words).filter { $0.0 != $0.1 }
            guard diffs.count == 1, let pair = diffs.first,
                  isTypo(pair.0, pair.1) else { continue }
            // слово у правильному написанні — з оригінальної відповіді
            return answer.split(separator: " ")
                .map { String($0).trimmingCharacters(in: .punctuationCharacters) }
                .first { $0.lowercased() == pair.1 } ?? pair.1
        }
        return nil
    }

    private static let confusable: Set<[String]> = [
        ["were", "where"], ["of", "off"], ["lose", "loose"], ["quite", "quiet"],
        ["though", "through"], ["form", "from"], ["than", "then"], ["whose", "who's"],
    ]

    private static func isTypo(_ a: String, _ b: String) -> Bool {
        let x = Array(a), y = Array(b)
        guard min(x.count, y.count) >= 4 else { return false }
        if confusable.contains([a, b].sorted()) { return false }
        for suffix in ["s", "es", "ed", "d", "ing", "er", "est", "ly", "n't"] {
            if a == b + suffix || b == a + suffix { return false }
        }
        if x.count == y.count {
            // дві сусідні літери переставлені місцями: «freind» → «friend»
            let idx = x.indices.filter { x[$0] != y[$0] }
            return idx.count == 2 && idx[1] == idx[0] + 1
                && x[idx[0]] == y[idx[1]] && x[idx[1]] == y[idx[0]]
        }
        // одна зайва або пропущена літера: «peope» → «people»
        let (long, short) = x.count > y.count ? (x, y) : (y, x)
        guard long.count == short.count + 1 else { return false }
        var i = 0, j = 0, skipped = false
        while i < long.count && j < short.count {
            if long[i] == short[j] { i += 1; j += 1 }
            else if !skipped { skipped = true; i += 1 }
            else { return false }
        }
        return true
    }
}
