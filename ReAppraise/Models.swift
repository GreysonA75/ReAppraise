import Foundation

struct CompItem: Identifiable {
    let id = UUID()
    let title: String
    let price: Double
    let url: URL
    let source: String
}

struct BasicEstimate {
    let estimate: Double
    let low: Double
    let high: Double

    func applying(multiplier: Double) -> BasicEstimate {
        let adjustedEstimate = roundToNearestDollar(estimate * multiplier)
        let adjustedLow = roundToNearestDollar(low * multiplier)
        let adjustedHigh = roundToNearestDollar(high * multiplier)

        return BasicEstimate(
            estimate: adjustedEstimate,
            low: adjustedLow,
            high: adjustedHigh
        )
    }

    private func roundToNearestDollar(_ value: Double) -> Double {
        value.rounded()
    }
}

struct EstimateResult {
    let raw: BasicEstimate
    let adjusted: BasicEstimate
    let query: String
    let sampleCount: Int
}

enum Category: String, CaseIterable, Identifiable {
    case dontKnow, furniture, electronics, tools, kitchen, decor, clothing, toys, sports, other
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .dontKnow: return "Don’t know"
        case .furniture: return "Furniture"
        case .electronics: return "Electronics"
        case .tools: return "Tools"
        case .kitchen: return "Kitchen"
        case .decor: return "Decor"
        case .clothing: return "Clothing"
        case .toys: return "Toys"
        case .sports: return "Sports"
        case .other: return "Other"
        }
    }
}

enum ItemCondition: String, CaseIterable, Identifiable {
    case poor, fair, good, great, likeNew
    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .poor: return "Poor"
        case .fair: return "Fair"
        case .good: return "Good"
        case .great: return "Great"
        case .likeNew: return "Like New"
        }
    }

    var description: String {
        switch self {
        case .poor: return "Heavily used, damaged, or missing parts."
        case .fair: return "Works, but shows a lot of wear."
        case .good: return "Normal wear, fully usable."
        case .great: return "Light wear, looks nice."
        case .likeNew: return "Barely used, close to new."
        }
    }

    /// Pricing multipliers favor quick resale while preserving condition differences.
    var multiplier: Double {
        switch self {
        case .likeNew: return 0.50
        case .great:   return 0.40
        case .good:    return 0.30
        case .fair:    return 0.20
        case .poor:    return 0.10
        }
    }
}
