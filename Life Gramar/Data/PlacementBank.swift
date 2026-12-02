import Foundation

/// Питання для тесту на рівень: українські свята, міста і наші герої.
/// По 6 на рівень — у тест щоразу потрапляють 4 випадкові, тож повторний тест інший.
/// Відповіді — повні форми, без скорочень (A1–A2). Рівні A1–C1.
enum PlacementBank {
    private typealias Raw = (prompt: String, options: [String], answer: String, explanation: String)

    private static let bank: [(topicID: String, items: [Raw])] = [
        ("a1-pt", [
            ("Grandma ___ varenyky for Sviat Vechir every year.",
             ["make", "makes", "is make", "making"], "makes", "Щороку, вона → present simple + -s."),
            ("There ___ twelve dishes on the table on Christmas Eve.",
             ["is", "are", "am", "be"], "are", "Дванадцять страв — множина → there are."),
            ("Taras ___ late for the Easter service again!",
             ["is", "are", "am", "be"], "is", "Taras = he → is."),
            ("Oksana ___ coffee in a café in Lviv yesterday.",
             ["drink", "drinks", "drank", "drinked"], "drank", "Yesterday → past simple, drink → drank."),
            ("Kyiv is ___ than Poltava.",
             ["big", "bigger", "biggest", "more big"], "bigger", "Порівняння двох → bigger than."),
            ("___ you like kutia? — Yes, I do.",
             ["Are", "Do", "Does", "Is"], "Do", "Питання в present simple з you → Do."),
        ]),
        ("a2-pt", [
            ("We ___ to Odesa for Independence Day last August.",
             ["have gone", "went", "go", "were go"], "went", "Last August → past simple."),
            ("Have you ever ___ the Christmas market in Lviv?",
             ["see", "saw", "seen", "seeing"], "seen", "Have + V3 → seen."),
            ("If it ___ on Ivana Kupala night, we will jump over the fire anyway.",
             ["rains", "will rain", "rained", "is rain"], "rains", "First conditional: if + present simple."),
            ("For me, Lviv has ___ coffee in Ukraine!",
             ["the best", "the better", "best", "the most good"], "the best", "Найкраща → the best."),
            ("When Grandma was young, she ___ go carolling every Christmas.",
             ["used to", "uses to", "was used to", "use to"], "used to", "Звичка в минулому → used to + дієслово."),
            ("You ___ eat meat on Sviat Vechir — that is the tradition.",
             ["must not", "do not have to", "have not", "not must"], "must not", "Заборона → must not."),
        ]),
        ("b1-pt", [
            ("By the time we got to Kamianets-Podilskyi, the festival ___.",
             ["already finished", "had already finished", "has already finished", "was already finishing"],
             "had already finished", "Скінчився раніше за інший момент у минулому → past perfect."),
            ("If I ___ in Odesa, I would swim in the sea every day.",
             ["live", "lived", "will live", "would live"], "lived", "Second conditional: if + past simple."),
            ("The korovai ___ by the oldest women of the family for every wedding.",
             ["bakes", "is baked", "baked", "is baking"], "is baked", "Коровай печуть → passive: is baked."),
            ("Ivan from Zakarpattia asked me where I ___ for St Nicholas Day.",
             ["will go", "was going", "am going", "go"], "was going", "Непряма мова: час зсувається назад."),
            ("We have been ___ for the Easter fair since early morning.",
             ["prepare", "prepared", "preparing", "to prepare"], "preparing", "Have been + -ing → present perfect continuous."),
            ("Taras is not used to ___ up so early for the Christmas service.",
             ["get", "getting", "got", "have got"], "getting", "Be used to + -ing."),
        ]),
        ("b1p-pt", [
            ("If Taras had left earlier, he ___ the New Year fireworks in Kyiv.",
             ["would not miss", "would not have missed", "will not miss", "had not missed"],
             "would not have missed", "Third conditional: would have + V3."),
            ("I wish I ___ to Lviv for Christmas last year — everyone says the market was magical.",
             ["went", "had gone", "would go", "have gone"], "had gone", "Жаль про минуле → wish + past perfect."),
            ("Kum Petro ___ the paska by the time the guests arrive.",
             ["will bake", "will have baked", "bakes", "has baked"], "will have baked", "До певного моменту в майбутньому → future perfect."),
            ("People say that Aunt Sonya sells the best fish in Odesa. → Aunt Sonya ___ to sell the best fish in Odesa.",
             ["says", "is said", "said", "is saying"], "is said", "«Кажуть, що вона…» → she is said to…"),
            ("Aunt Sonya had her stall at Pryvoz ___ before Independence Day.",
             ["paint", "painted", "painting", "to paint"], "painted", "Have something done → had it painted."),
            ("You ___ bought so much kutia — nobody eats it after midnight!",
             ["need not have", "must not have", "should", "cannot have"], "need not have", "Не було потреби, але зробили → need not have + V3."),
        ]),
        ("b2-pt", [
            ("Never ___ such beautiful pysanky as Grandma's.",
             ["I have seen", "have I seen", "I saw", "did I saw"], "have I seen", "Never на початку → інверсія: have I seen."),
            ("___ you need a place to stay in Lviv for Christmas, call Ivan.",
             ["Should", "Would", "Had", "Were"], "Should", "Should you need = якщо раптом знадобиться."),
            ("Had we booked the train earlier, we ___ in Uzhhorod now.",
             ["would be", "would have been", "will be", "had been"], "would be", "Mixed conditional: минуле → результат зараз."),
            ("It was Grandma ___ taught the whole village Petrykivka painting.",
             ["who", "which", "what", "whom"], "who", "Cleft sentence про людину → it was … who."),
            ("Kum Petro is said ___ the best uzvar in Poltava for twenty years.",
             ["to make", "to have been making", "making", "having made"], "to have been making", "Триває вже 20 років → to have been + -ing."),
            ("On Independence Day, not only ___ the parade in Kyiv, but she also sang on Khreshchatyk.",
             ["Oksana watched", "did Oksana watch", "watched Oksana", "Oksana did watch"], "did Oksana watch", "Not only на початку → інверсія."),
        ]),
        ("c1-pt", [
            ("Aunt Sonya was seen ___ every single fish before the market opened.",
             ["to sniff", "sniff", "sniffed", "sniffing to"], "to sniff", "Пасив дієслова сприйняття → was seen + to V."),
            ("The parcel is reported ___ somewhere between Lviv and Odesa.",
             ["to have been lost", "to be losing", "to have lost", "having lost"], "to have been lost", "Пасив про минуле → to have been + V3."),
            ("By nine o'clock, we ___ for the marshrutka for over an hour.",
             ["will have been waiting", "will wait", "are waiting", "will be waited"], "will have been waiting", "Тривалість до моменту в майбутньому → will have been + -ing."),
            ("Look at its whiskers! The cat is bound ___ the salo.",
             ["to have eaten", "to eat", "having eaten", "that it ate"], "to have eaten", "be bound to have + V3 = точно зробив."),
            ("I would rather you ___ a shopping list before you went to the shop.",
             ["had made", "made", "make", "would make"], "had made", "would rather + інша людина + минуле → Past Perfect."),
            ("All Kum Petro did ___ dip one toe into the ice hole.",
             ["was", "were", "did", "had"], "was", "All … did was + V (cleft)."),
            ("___ I brought straw this morning, I would not be lying on the ice now.",
             ["Had", "Should", "Were", "If had"], "Had", "Мішаний умовний з інверсією: Had + підмет + V3."),
            ("It is essential that every guest ___ on time for the wedding.",
             ["be", "is", "will be", "being"], "be", "It is essential that + subjunctive → be."),
        ]),
    ]

    /// 4 випадкові питання з кожного рівня, варіанти теж перемішані
    static func questions(perLevel: Int = 4) -> [QuizQuestion] {
        bank.flatMap { group in
            group.items.enumerated().shuffled().prefix(perLevel).map { index, raw in
                QuizQuestion(id: "\(group.topicID)|\(index)", topicID: group.topicID, kind: .choice,
                             prompt: raw.prompt, subtitle: nil, options: raw.options.shuffled(),
                             accepted: [raw.answer], explanation: raw.explanation)
            }
        }
    }
}
