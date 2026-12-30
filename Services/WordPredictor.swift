import Foundation

/// 100% offline word prediction engine for SC Talk's typing keyboard.
/// Combines the user's own core, fringe, and personal vocabulary with a curated
/// list of common Australian English words (e.g. colour, favourite, mum, neighbour, petrol, biscuit).
struct WordPredictor {
    /// Curated everyday Australian English vocabulary (offline, bundled in code).
    static let australianEnglishCommonWords: [String] = [
        // Australian English spellings & everyday terms
        "colour", "coloured", "colouring", "favourite", "mum", "dad", "neighbour",
        "petrol", "biscuit", "lollies", "jumper", "thongs", "brekkie", "arvo",
        "trolley", "rubbish", "footpath", "nappy", "dummy", "pram", "kindy",
        "prep", "mate", "cheers", "organise", "practise", "realise", "recognise",
        "centre", "theatre", "litre", "metre", "kilometre", "pyjamas", "tyre",
        "travelling", "travelled", "cancelled", "labelled", "programme", "catalogue",
        "behaviour", "flavour", "harbour", "honour", "humour", "labour", "odour",
        "parlour", "rumour", "savoury", "splendour", "valour", "vapour", "vigour",
        // High-frequency everyday communication words
        "about", "after", "afternoon", "again", "always", "am", "and", "angry",
        "another", "answer", "any", "anything", "apple", "are", "around", "ask",
        "away", "baby", "back", "bad", "ball", "banana", "bath", "bathroom",
        "beach", "because", "bed", "bedroom", "been", "before", "being", "best",
        "better", "big", "bike", "bird", "birthday", "black", "blue", "book",
        "bored", "both", "box", "boy", "bread", "break", "breakfast", "bring",
        "brother", "brown", "bus", "but", "buy", "bye", "cake", "call", "came",
        "can", "car", "careful", "cat", "catch", "chair", "change", "cheese",
        "chicken", "child", "children", "chocolate", "church", "class", "clean",
        "close", "clothes", "cold", "come", "coming", "computer", "confused",
        "cook", "cool", "could", "cup", "cut", "dance", "day", "dentist",
        "different", "dinner", "do", "doctor", "dog", "doing", "done", "door",
        "down", "draw", "drawing", "drink", "drinking", "drive", "eat", "eating",
        "egg", "else", "end", "enough", "every", "everyone", "everything",
        "excited", "excuse", "eye", "face", "fall", "family", "far", "fast",
        "feel", "feeling", "find", "fine", "finish", "finished", "first", "fish",
        "five", "floor", "flower", "fly", "food", "foot", "for", "four",
        "friend", "friends", "from", "front", "fruit", "full", "fun", "funny",
        "game", "garden", "get", "getting", "girl", "give", "giving", "glass",
        "go", "going", "good", "goodbye", "grandma", "grandpa", "grass", "great",
        "green", "grey", "hair", "hand", "happy", "hard", "hat", "have", "having",
        "he", "head", "hear", "hello", "help", "helping", "her", "here", "hi",
        "hide", "high", "him", "his", "hold", "holiday", "home", "horse",
        "hospital", "hot", "house", "how", "hug", "hungry", "hurt", "hurts",
        "ice", "idea", "if", "important", "in", "inside", "into", "ipad", "is",
        "it", "jacket", "juice", "jump", "just", "keep", "key", "kid", "kids",
        "kind", "kitchen", "know", "last", "late", "laugh", "learn", "leave",
        "left", "leg", "let", "library", "light", "like", "liking", "listen",
        "little", "live", "long", "look", "looking", "lose", "loud", "love",
        "lunch", "made", "make", "making", "man", "many", "maybe", "me",
        "medicine", "meet", "milk", "mine", "minute", "miss", "money", "more",
        "morning", "most", "mouth", "move", "movie", "much", "music", "must",
        "my", "name", "near", "need", "needing", "never", "new", "next", "nice",
        "night", "no", "noise", "none", "noodle", "nose", "not", "nothing",
        "now", "number", "off", "often", "okay", "old", "on", "once", "one",
        "only", "open", "orange", "other", "our", "out", "outside", "over",
        "own", "page", "pain", "paint", "paper", "park", "party", "pasta",
        "pastor", "pencil", "people", "person", "phone", "photo", "piano",
        "pick", "picture", "pink", "pizza", "place", "play", "playing",
        "playground", "please", "pool", "pop", "potato", "pray", "prayer",
        "present", "pretty", "proud", "pull", "purple", "push", "put",
        "question", "quick", "quiet", "rain", "read", "reading", "ready",
        "really", "red", "remember", "rest", "rice", "ride", "right", "room",
        "run", "running", "sad", "safe", "said", "same", "sandwich", "sat",
        "saw", "say", "scared", "school", "see", "seeing", "send", "share",
        "she", "shoe", "shoes", "shop", "shopping", "shops", "short", "should",
        "show", "shower", "shut", "sick", "sing", "singing", "sister", "sit",
        "sitting", "six", "sleep", "sleeping", "slow", "small", "smell",
        "smile", "snack", "so", "soap", "sock", "socks", "sofa", "soft", "some",
        "someone", "something", "sometimes", "song", "soon", "sorry", "sound",
        "soup", "speak", "spoon", "stand", "standing", "star", "start", "stay",
        "still", "stomach", "stop", "story", "strong", "sun", "sunday", "sunny",
        "sure", "sweet", "swim", "swimming", "swing", "table", "take", "taking",
        "talk", "talking", "tall", "taste", "tea", "teacher", "teeth", "tell",
        "telling", "ten", "thank", "thanks", "that", "the", "their", "them",
        "then", "there", "these", "they", "thing", "things", "think", "thinking",
        "thirsty", "this", "those", "three", "throw", "time", "tired", "to",
        "toast", "today", "together", "toilet", "told", "tomorrow", "tonight",
        "too", "took", "tooth", "top", "touch", "towel", "toy", "toys", "train",
        "tree", "truck", "true", "try", "turn", "tv", "two", "uncle", "under",
        "up", "us", "use", "very", "visit", "voice", "wait", "waiting", "wake",
        "walk", "walking", "want", "wanting", "warm", "was", "wash", "watch",
        "watching", "water", "way", "we", "wear", "weather", "week", "weekend",
        "welcome", "well", "went", "were", "wet", "what", "when", "where",
        "which", "while", "white", "who", "whose", "why", "will", "win", "wind",
        "window", "with", "without", "woman", "word", "words", "work", "world",
        "worried", "worship", "would", "write", "writing", "wrong", "year",
        "yellow", "yes", "yesterday", "yet", "yoghurt", "you", "your",
    ]

    /// Personal & board vocabulary words (prioritised ahead of general dictionary words).
    private let priorityWords: [String]
    private let fallbackWords: [String]

    init(boardWords: [String] = [], personalWords: [String] = []) {
        var seen = Set<String>()
        var priority: [String] = []
        for word in (personalWords + boardWords) {
            let trimmed = word.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, !trimmed.contains(where: { $0.isWhitespace }) else { continue }
            let key = trimmed.lowercased()
            if seen.insert(key).inserted {
                priority.append(trimmed)
            }
        }
        var fallback: [String] = []
        for word in Self.australianEnglishCommonWords {
            let key = word.lowercased()
            if seen.insert(key).inserted {
                fallback.append(word)
            }
        }
        self.priorityWords = priority
        self.fallbackWords = fallback
    }

    /// Returns up to `limit` offline word completions for the current word being typed at the end of `draftText`.
    func suggestions(for draftText: String, limit: Int = 6) -> [String] {
        guard limit > 0 else { return [] }
        let fragment = Self.currentWordFragment(in: draftText)
        guard !fragment.isEmpty else { return [] }
        let lower = fragment.lowercased()

        let priorityMatches = priorityWords
            .filter { $0.lowercased().hasPrefix(lower) }
            .sorted { Self.rankOrder($0, $1, query: lower) }

        let fallbackMatches = fallbackWords
            .filter { $0.lowercased().hasPrefix(lower) }
            .sorted { Self.rankOrder($0, $1, query: lower) }

        return Array((priorityMatches + fallbackMatches).prefix(limit))
    }

    /// Replaces the current word fragment at the end of `draftText` with `suggestion` followed by a space.
    static func applyingSuggestion(_ suggestion: String, to draftText: String) -> String {
        let trimmedSuggestion = suggestion.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedSuggestion.isEmpty else { return draftText }
        if let lastSpace = draftText.lastIndex(where: { $0.isWhitespace }) {
            let prefix = draftText[...lastSpace]
            return String(prefix) + trimmedSuggestion + " "
        }
        return trimmedSuggestion + " "
    }

    static func currentWordFragment(in draftText: String) -> String {
        guard !draftText.isEmpty, let last = draftText.last, !last.isWhitespace else {
            return ""
        }
        if let lastSpace = draftText.lastIndex(where: { $0.isWhitespace }) {
            return String(draftText[draftText.index(after: lastSpace)...])
        }
        return draftText
    }

    private static func rankOrder(_ lhs: String, _ rhs: String, query: String) -> Bool {
        let lExact = lhs.lowercased() == query
        let rExact = rhs.lowercased() == query
        if lExact != rExact { return lExact }
        if lhs.count != rhs.count { return lhs.count < rhs.count }
        return lhs.localizedCaseInsensitiveCompare(rhs) == .orderedAscending
    }
}
