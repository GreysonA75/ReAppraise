import Foundation

enum SearchQueryCleaner {

    // Common Vision/OCR terms that do not improve resale-comparison searches.
    private static let stopWords: Set<String> = [
        "a", "an", "the", "and", "or", "of", "for", "to", "with", "in", "on", "at", "by",
        "this", "that", "these", "those", "it", "its", "is", "are", "was", "were",
        "photo", "image", "picture", "closeup", "label", "text",
        "indoor", "outdoor", "room", "floor", "wall", "table", "desk", "shelf",
        "wood", "metal", "plastic", "white", "black", "blue", "red", "green", "gray",
        "new", "used", "old", "vintage"
    ]

    private static func categoryHint(_ category: Category) -> [String] {
        switch category {
        case .dontKnow: return []
        case .furniture: return ["furniture"]
        case .electronics: return ["electronics"]
        case .tools: return ["tool"]
        case .kitchen: return ["kitchen"]
        case .decor: return ["decor"]
        case .clothing: return ["clothing"]
        case .toys: return ["toy"]
        case .sports: return ["sports"]
        case .other: return []
        }
    }

    static func makeQuery(
        userText: String,
        category: Category,
        ocrLines: [String],
        labels: [String],
        maxTokens: Int = 10
    ) -> String {
        let typed = tokenize(userText)

        // User-entered text is the strongest signal, so it takes priority over Vision hints.
        if !typed.isEmpty {
            let tokens = unique(typed + categoryHint(category), max: maxTokens)
            return tokens.joined(separator: " ")
        }

        let ocrTokens = tokenize(ocrLines.joined(separator: " "))
        let (modelLike, normalOCR) = splitModelLike(ocrTokens)
        let labelTokens = tokenize(labels.joined(separator: " "))

        var combined: [String] = []
        combined += modelLike
        combined += normalOCR
        combined += categoryHint(category)
        combined += labelTokens

        let finalTokens = unique(combined, max: maxTokens)
        return finalTokens.joined(separator: " ")
    }

    // MARK: - Token helpers

    private static func tokenize(_ text: String) -> [String] {
        let lowered = text.lowercased()

        let cleaned = lowered.map { ch -> Character in
            if ch.isLetter || ch.isNumber { return ch }
            return " "
        }

        return String(cleaned)
            .split(whereSeparator: { $0 == " " })
            .map(String.init)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .filter { $0.count >= 2 }
            .filter { !stopWords.contains($0) }
    }

    private static func splitModelLike(_ tokens: [String]) -> (modelLike: [String], normal: [String]) {
        var modelLike: [String] = []
        var normal: [String] = []

        for t in tokens {
            if t.rangeOfCharacter(from: .decimalDigits) != nil {
                modelLike.append(t)
            } else {
                normal.append(t)
            }
        }

        modelLike = Array(modelLike.prefix(4))
        normal = Array(normal.prefix(6))
        return (modelLike, normal)
    }

    private static func unique(_ tokens: [String], max: Int) -> [String] {
        var seen = Set<String>()
        var out: [String] = []
        out.reserveCapacity(max)

        for t in tokens {
            if seen.contains(t) { continue }
            seen.insert(t)
            out.append(t)
            if out.count >= max { break }
        }
        return out
    }
}
