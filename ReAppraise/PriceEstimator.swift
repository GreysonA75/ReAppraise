import Foundation

enum PriceEstimator {
    static func generateMockComps(query: String, count: Int) -> [CompItem] {
        let base = Double.random(in: 8...120)

        return (1...count).map { i in
            var price = base * Double.random(in: 0.6...1.5)
            if i == 3 { price = base * 0.2 }
            if i == 7 { price = base * 3.8 }
            if i == 15 { price = base * 2.6 }
            price = (price * 100).rounded() / 100

            return CompItem(
                title: "\(query) - Listing \(i)",
                price: max(price, 1.0),
                url: URL(string: "https://example.com/item/\(i)")!,
                source: "eBay"
            )
        }
    }

    static func estimate(prices: [Double]) -> BasicEstimate? {
        let cleaned = prices.filter { $0.isFinite && $0 > 0 }.sorted()
        guard cleaned.count >= 5 else { return nil }

        let median = percentile(cleaned, p: 0.5)
        let low = percentile(cleaned, p: 0.25)
        let high = percentile(cleaned, p: 0.75)

        return BasicEstimate(estimate: median, low: low, high: high)
    }

    private static func percentile(_ sorted: [Double], p: Double) -> Double {
        let n = sorted.count
        if n == 1 { return sorted[0] }

        let idx = Double(n - 1) * p
        let lower = Int(floor(idx))
        let upper = Int(ceil(idx))
        if lower == upper { return sorted[lower] }

        let weight = idx - Double(lower)
        return sorted[lower] * (1 - weight) + sorted[upper] * weight
    }
}
