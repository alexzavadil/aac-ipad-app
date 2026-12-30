import Foundation

/// Optional Australian English verb tense inflector for green Fitzgerald action words.
/// Used only when `AppSettings.verbTensesEnabled` is on (off by default).
enum VerbInflector {
    /// Curated Australian English verb forms (irregulars + all bundled core and fringe verbs).
    /// Forms are ordered for beginning communicators: base, 3rd-person singular, -ing, past.
    private static let table: [String: [String]] = [
        // Core board verbs
        "want": ["want", "wants", "wanting", "wanted"],
        "stop": ["stop", "stops", "stopping", "stopped"],
        "go": ["go", "goes", "going", "went"],
        "do": ["do", "does", "doing", "did"],
        "like": ["like", "likes", "liking", "liked"],
        "look": ["look", "looks", "looking", "looked"],
        "help": ["help", "helps", "helping", "helped"],
        "finished": ["finished", "finish", "finishes", "finishing"],
        "get": ["get", "gets", "getting", "got"],
        "put": ["put", "puts", "putting"],
        "can": ["can", "could"],
        "make": ["make", "makes", "making", "made"],
        "turn": ["turn", "turns", "turning", "turned"],
        "come": ["come", "comes", "coming", "came"],
        "need": ["need", "needs", "needing", "needed"],
        "is": ["is", "am", "are", "was", "were"],
        "see": ["see", "sees", "seeing", "saw"],
        "play": ["play", "plays", "playing", "played"],
        "have": ["have", "has", "having", "had"],
        "open": ["open", "opens", "opening", "opened"],

        // Fringe verbs (food, feelings, activities, body, church)
        "eat": ["eat", "eats", "eating", "ate"],
        "drink": ["drink", "drinks", "drinking", "drank"],
        "love": ["love", "loves", "loving", "loved"],
        "hurts": ["hurts", "hurt", "hurting"],
        "hurt": ["hurt", "hurts", "hurting"],
        "wait": ["wait", "waits", "waiting", "waited"],
        "read": ["read", "reads", "reading"],
        "swim": ["swim", "swims", "swimming", "swam"],
        "run": ["run", "runs", "running", "ran"],
        "walk": ["walk", "walks", "walking", "walked"],
        "jump": ["jump", "jumps", "jumping", "jumped"],
        "dance": ["dance", "dances", "dancing", "danced"],
        "sing": ["sing", "sings", "singing", "sang"],
        "singing": ["singing", "sing", "sings", "sang"],
        "draw": ["draw", "draws", "drawing", "drew"],
        "colour": ["colour", "colours", "colouring", "coloured"],
        "paint": ["paint", "paints", "painting", "painted"],
        "cut": ["cut", "cuts", "cutting"],
        "build": ["build", "builds", "building", "built"],
        "listen": ["listen", "listens", "listening", "listened"],
        "watch": ["watch", "watches", "watching", "watched"],
        "wash": ["wash", "washes", "washing", "washed"],
        "sleep": ["sleep", "sleeps", "sleeping", "slept"],
        "sit": ["sit", "sits", "sitting", "sat"],
        "stand": ["stand", "stands", "standing", "stood"],
        "pray": ["pray", "prays", "praying", "prayed"],
        "worship": ["worship", "worships", "worshipping", "worshipped"],
        "praise": ["praise", "praises", "praising", "praised"],
        "bless": ["bless", "blesses", "blessing", "blessed"],

        // Common additional irregulars for personal fringe verbs
        "give": ["give", "gives", "giving", "gave"],
        "take": ["take", "takes", "taking", "took"],
        "feel": ["feel", "feels", "feeling", "felt"],
        "think": ["think", "thinks", "thinking", "thought"],
        "tell": ["tell", "tells", "telling", "told"],
        "write": ["write", "writes", "writing", "wrote"],
        "say": ["say", "says", "saying", "said"],
        "find": ["find", "finds", "finding", "found"],
        "buy": ["buy", "buys", "buying", "bought"],
        "bring": ["bring", "brings", "bringing", "brought"],
        "catch": ["catch", "catches", "catching", "caught"],
        "throw": ["throw", "throws", "throwing", "threw"],
        "ride": ["ride", "rides", "riding", "rode"],
        "drive": ["drive", "drives", "driving", "drove"],
        "fly": ["fly", "flies", "flying", "flew"],
        "fall": ["fall", "falls", "falling", "fell"],
        "break": ["break", "breaks", "breaking", "broke"],
        "hold": ["hold", "holds", "holding", "held"],
        "hear": ["hear", "hears", "hearing", "heard"],
        "know": ["know", "knows", "knowing", "knew"],
        "leave": ["leave", "leaves", "leaving", "left"],
        "lose": ["lose", "loses", "losing", "lost"],
        "meet": ["meet", "meets", "meeting", "met"],
        "send": ["send", "sends", "sending", "sent"],
        "speak": ["speak", "speaks", "speaking", "spoke"],
        "wake": ["wake", "wakes", "waking", "woke"],
        "wear": ["wear", "wears", "wearing", "wore"],
        "win": ["win", "wins", "winning", "won"],
        "travel": ["travel", "travels", "travelling", "travelled"],
        "cancel": ["cancel", "cancels", "cancelling", "cancelled"],
        "label": ["label", "labels", "labelling", "labelled"],
    ]

    /// Returns tense options for a single-word green (verb) button, or nil for non-verbs / multi-word phrases.
    static func forms(for label: String, colourKey: String) -> [String]? {
        guard colourKey == "green" else { return nil }
        let trimmed = label.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              !trimmed.contains(where: { $0.isWhitespace }) else {
            return nil
        }
        let lower = trimmed.lowercased()
        if let known = table[lower] {
            return known
        }
        return regularAustralianForms(for: lower)
    }

    /// Sensible Australian English regular verb inflection for custom/personal verbs.
    static func regularAustralianForms(for base: String) -> [String] {
        guard base.count >= 2 else { return [base] }
        let third = thirdPersonSingular(base)
        let progressive = presentParticiple(base)
        let past = pastTense(base)
        var seen = Set<String>()
        return [base, third, progressive, past].filter { seen.insert($0).inserted }
    }

    private static let vowels: Set<Character> = ["a", "e", "i", "o", "u"]

    private static func isVowel(_ c: Character) -> Bool { vowels.contains(c) }

    private static func endsWithConsonantY(_ word: String) -> Bool {
        guard word.count >= 2, word.last == "y" else { return false }
        let prev = word[word.index(word.endIndex, offsetBy: -2)]
        return !isVowel(prev)
    }

    /// Australian English doubles a final single 'l' after a single vowel (e.g. travel -> travelling).
    private static func shouldDoubleFinalConsonant(_ word: String) -> Bool {
        guard word.count >= 3 else { return false }
        let chars = Array(word)
        let last = chars[chars.count - 1]
        let secondLast = chars[chars.count - 2]
        let thirdLast = chars[chars.count - 3]
        guard !isVowel(last), isVowel(secondLast), !isVowel(thirdLast) else { return false }
        if last == "w" || last == "x" || last == "y" { return false }
        if last == "l" { return true }
        // Short single-syllable CVC verbs (3–4 letters, e.g. hop, hug, clap, skip, drop, plan).
        return word.count <= 4
    }

    private static func thirdPersonSingular(_ base: String) -> String {
        if endsWithConsonantY(base) {
            return String(base.dropLast()) + "ies"
        }
        if base.hasSuffix("s") || base.hasSuffix("x") || base.hasSuffix("z") ||
           base.hasSuffix("ch") || base.hasSuffix("sh") || base.hasSuffix("o") {
            return base + "es"
        }
        return base + "s"
    }

    private static func presentParticiple(_ base: String) -> String {
        if base.hasSuffix("ie") {
            return String(base.dropLast(2)) + "ying"
        }
        if base.hasSuffix("e") && !base.hasSuffix("ee") && !base.hasSuffix("ye") && !base.hasSuffix("oe") {
            return String(base.dropLast()) + "ing"
        }
        if shouldDoubleFinalConsonant(base), let last = base.last {
            return base + String(last) + "ing"
        }
        return base + "ing"
    }

    private static func pastTense(_ base: String) -> String {
        if base.hasSuffix("e") {
            return base + "d"
        }
        if endsWithConsonantY(base) {
            return String(base.dropLast()) + "ied"
        }
        if shouldDoubleFinalConsonant(base), let last = base.last {
            return base + String(last) + "ed"
        }
        return base + "ed"
    }
}
