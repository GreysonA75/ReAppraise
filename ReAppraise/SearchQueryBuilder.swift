import Foundation

enum SearchQueryBuilder {
    static func build(userText: String, category: Category) -> String {
        let cleaned = userText.trimmingCharacters(in: .whitespacesAndNewlines)

        if !cleaned.isEmpty, category != .dontKnow {
            return "\(cleaned) \(category.displayName)"
        } else if !cleaned.isEmpty {
            return cleaned
        } else if category != .dontKnow {
            return category.displayName
        } else {
            return "Unknown item"
        }
    }
}
