import SwiftUI
import UIKit
import FirebaseFunctions

struct ContentView: View {
    private let useLiveEbay = true

    @State private var detectedLabels: [String] = []
    @State private var detectedText: [String] = []
    @State private var suggestedQuery: String = ""
    @State private var isAnalyzing = false

    @State private var image: UIImage? = nil
    @State private var showCamera = false
    @State private var showLibrary = false

    @State private var whatIsIt: String = ""
    @State private var category: Category = .dontKnow
    @State private var condition: ItemCondition = .good

    // Store the market estimate separately so condition changes can be applied instantly.
    @State private var lastRawEstimate: BasicEstimate? = nil
    @State private var lastQueryUsed: String = ""

    @State private var estimateResult: EstimateResult? = nil
    @State private var comps: [CompItem] = []
    @State private var errorMessage: String? = nil

    // Tracks the latest image-analysis request and ignores stale async responses.
    @State private var autoRunToken = UUID()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {

                    VStack(spacing: 10) {
                        Image("image")
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 280)
                            .padding(.top, 8)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 6)

                    VStack(alignment: .leading, spacing: 12) {
                        Group {
                            if let image {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(maxWidth: .infinity)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                            } else {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(style: StrokeStyle(lineWidth: 2, dash: [6]))
                                        .frame(height: 220)
                                        .foregroundStyle(.secondary)

                                    VStack(spacing: 8) {
                                        Image(systemName: "camera")
                                            .font(.system(size: 36))
                                            .foregroundStyle(.secondary)
                                        Text("Take a photo to start")
                                            .font(.headline)
                                    }
                                }
                            }
                        }

                        HStack(spacing: 12) {
                            Button {
                                showCamera = true
                            } label: {
                                Label("Take Photo", systemImage: "camera.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .disabled(isAnalyzing)

                            Button {
                                showLibrary = true
                            } label: {
                                Label("Library", systemImage: "photo.on.rectangle")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .disabled(isAnalyzing)
                        }

                        if image != nil {
                            Button {
                                Task { await runAutoDetectThenEstimate() }
                            } label: {
                                Label(
                                    isAnalyzing ? "Analyzing..." : "Auto-detect + estimate",
                                    systemImage: "sparkles"
                                )
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .disabled(isAnalyzing)

                            Button(role: .destructive) {
                                clearAll()
                            } label: {
                                Label("Clear Photo", systemImage: "trash")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered)
                            .disabled(isAnalyzing)
                        }
                    }
                    .padding(14)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color(.separator).opacity(0.35), lineWidth: 1)
                    )

                    if !suggestedQuery.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Suggested query")
                                .font(.headline)

                            TextField("Suggested query", text: $suggestedQuery)
                                .textFieldStyle(.roundedBorder)

                            if !detectedText.isEmpty {
                                Text("Text found: \(detectedText.joined(separator: " | "))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            if !detectedLabels.isEmpty {
                                Text("Labels: \(detectedLabels.joined(separator: ", "))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(14)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color(.separator).opacity(0.35), lineWidth: 1)
                        )
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        Text("Optional details")
                            .font(.headline)

                        TextField("What is it? (optional)", text: $whatIsIt)
                            .textFieldStyle(.roundedBorder)

                        Picker("Category", selection: $category) {
                            ForEach(Category.allCases) { c in
                                Text(c.displayName).tag(c)
                            }
                        }
                        .pickerStyle(.menu)

                        ConditionPicker(condition: $condition)
                    }
                    .padding(14)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color(.separator).opacity(0.35), lineWidth: 1)
                    )

                    VStack(alignment: .leading, spacing: 10) {
                        Button {
                            Task {
                                if useLiveEbay {
                                    await runEbayEstimate()
                                } else {
                                    runMockEstimate()
                                }
                            }
                        } label: {
                            Label(useLiveEbay ? "Estimate (eBay)" : "Estimate Value", systemImage: "tag.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(image == nil || isAnalyzing)

                        if let errorMessage {
                            Text(errorMessage)
                                .foregroundStyle(.red)
                                .font(.subheadline)
                        }
                    }
                    .padding(14)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color(.separator).opacity(0.35), lineWidth: 1)
                    )

                    if let result = estimateResult {
                        EstimateCard(result: result, condition: condition)
                    }

                    if !comps.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text(useLiveEbay ? "Comparable listings (eBay)" : "Comparable listings (mock)")
                                .font(.headline)

                            VStack(spacing: 0) {
                                ForEach(comps) { comp in
                                    CompRow(comp: comp)
                                    if comp.id != comps.last?.id { Divider() }
                                }
                            }
                            .padding(10)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color(.separator).opacity(0.35), lineWidth: 1)
                            )
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("")
            .overlay {
                if isAnalyzing {
                    ZStack {
                        Color.black.opacity(0.20).ignoresSafeArea()
                        VStack(spacing: 12) {
                            ProgressView()
                            Text("Analyzing photo...")
                                .font(.headline)
                        }
                        .padding(18)
                        .background(Color(.systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(radius: 20)
                    }
                }
            }
        }
        .sheet(isPresented: $showCamera) {
            CameraCaptureView(sourceType: .camera, image: $image)
        }
        .sheet(isPresented: $showLibrary) {
            CameraCaptureView(sourceType: .photoLibrary, image: $image)
        }

        .onChange(of: image) { _, newImage in
            guard newImage != nil else { return }
            let token = UUID()
            autoRunToken = token

            Task {
                await runAutoDetectThenEstimate(token: token)
            }
        }

        .onChange(of: condition) { _, _ in
            recomputeAdjustedFromRaw()
        }
    }

    // MARK: Helpers

    private func clearAll() {
        self.image = nil
        self.estimateResult = nil
        self.comps = []
        self.errorMessage = nil

        detectedLabels = []
        detectedText = []
        suggestedQuery = ""
        isAnalyzing = false

        lastRawEstimate = nil
        lastQueryUsed = ""
    }

    private func buildFinalQuery() -> String {
        let typed = whatIsIt.trimmingCharacters(in: .whitespacesAndNewlines)

        if !typed.isEmpty {
            return SearchQueryBuilder.build(userText: typed, category: category)
        } else if !suggestedQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return suggestedQuery
        } else {
            return SearchQueryBuilder.build(userText: "", category: category)
        }
    }

    private func recomputeAdjustedFromRaw() {
        guard let raw = lastRawEstimate else { return }
        let adjusted = raw.applying(multiplier: condition.multiplier)
        estimateResult = EstimateResult(
            raw: raw,
            adjusted: adjusted,
            query: lastQueryUsed,
            sampleCount: comps.count
        )
    }

    // Runs the full valuation flow for the latest selected image.
    @MainActor
    private func runAutoDetectThenEstimate(token: UUID? = nil) async {
        if let token, token != autoRunToken { return }
        guard image != nil else { return }
        if isAnalyzing { return }

        await runAutoDetect()

        if let token, token != autoRunToken { return }

        if useLiveEbay {
            await runEbayEstimate()
        } else {
            runMockEstimate()
        }
    }

    @MainActor
    private func runAutoDetect() async {
        guard let image else { return }

        errorMessage = nil
        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            let hints = try await VisionCloudService.fetchHints(image: image)

            detectedText = hints.ocrText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? [] : [hints.ocrText]

            detectedLabels = (hints.logos + hints.webEntities + hints.bestGuessLabels)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }

            let cloudWords = [
                hints.ocrText,
                hints.logos.joined(separator: " "),
                hints.webEntities.joined(separator: " "),
                hints.bestGuessLabels.joined(separator: " ")
            ]
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)

            suggestedQuery = SearchQueryCleaner.makeQuery(
                userText: whatIsIt,
                category: category,
                ocrLines: cloudWords.isEmpty ? [] : [cloudWords],
                labels: detectedLabels,
                maxTokens: 10
            )
        } catch {
            errorMessage = "Cloud Vision failed. Try another photo."
            print("Cloud Vision failed:", error.localizedDescription)
        }
    }

    private func runMockEstimate() {
        errorMessage = nil
        estimateResult = nil
        comps = []

        guard image != nil else {
            errorMessage = "Please take or choose a photo first."
            return
        }

        let query = buildFinalQuery()

        let generated = PriceEstimator.generateMockComps(query: query, count: 20)
        let prices = generated.map { $0.price }

        guard let raw = PriceEstimator.estimate(prices: prices) else {
            errorMessage = "Couldn't estimate from comps."
            return
        }

        let adjusted = raw.applying(multiplier: condition.multiplier)

        comps = generated.sorted { $0.price < $1.price }

        lastRawEstimate = raw
        lastQueryUsed = query

        estimateResult = EstimateResult(
            raw: raw,
            adjusted: adjusted,
            query: query,
            sampleCount: generated.count
        )
    }

    // Queries both a specific search and category fallback to improve comparable coverage.
    @MainActor
    private func runEbayEstimate() async {
        errorMessage = nil
        estimateResult = nil
        comps = []

        guard image != nil else {
            errorMessage = "Please take or choose a photo first."
            return
        }

        let tightQuery = buildFinalQuery()
        let broadQuery = SearchQueryBuilder.build(userText: "", category: category)
        let queries = Array([tightQuery, broadQuery]
            .filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .uniqued()
        )

        isAnalyzing = true
        defer { isAnalyzing = false }

        do {
            let functions = Functions.functions(region: "us-central1")
            var all: [CompItem] = []

            for q in queries {
                let payload: [String: Any] = [
                    "query": q,
                    "limit": 30,
                    "broad": true,
                    "relaxed": true
                ]

                let result = try await functions.httpsCallable("getEbayComps").call(payload)

                guard let dict = result.data as? [String: Any] else { continue }
                let itemsAny = dict["items"] as? [[String: Any]] ?? []

                let mapped: [CompItem] = itemsAny.compactMap { item in
                    let title = (item["title"] as? String) ?? "Untitled"
                    let source = (item["source"] as? String) ?? "eBay"

                    let urlString = (item["url"] as? String) ?? (item["link"] as? String) ?? ""
                    let url = URL(string: urlString) ?? URL(string: "https://www.ebay.com")!

                    let price: Double = {
                        if let p = item["price"] as? Double { return p }
                        if let p = item["price"] as? Int { return Double(p) }
                        if let p = item["price"] as? String { return Double(p) ?? 0 }
                        if let p = item["currentPrice"] as? Double { return p }
                        if let p = item["currentPrice"] as? Int { return Double(p) }
                        if let p = item["currentPrice"] as? String { return Double(p) ?? 0 }
                        return 0
                    }()

                    if price <= 0 { return nil }

                    return CompItem(title: title, price: price, url: url, source: source)
                }

                all.append(contentsOf: mapped)
            }

            let deduped = dedupeComps(all)

            if deduped.isEmpty {
                errorMessage = "No comps returned from eBay for that query."
                return
            }

            let prices = deduped.map { $0.price }
            guard let raw = PriceEstimator.estimate(prices: prices) else {
            errorMessage = "Couldn't estimate from eBay comps."
                return
            }

            let adjusted = raw.applying(multiplier: condition.multiplier)

            comps = deduped.sorted { $0.price < $1.price }

            lastRawEstimate = raw
            lastQueryUsed = tightQuery

            estimateResult = EstimateResult(
                raw: raw,
                adjusted: adjusted,
                query: tightQuery,
                sampleCount: deduped.count
            )

        } catch {
            errorMessage = "eBay error: \(error.localizedDescription)"
        }
    }

    private func dedupeComps(_ items: [CompItem]) -> [CompItem] {
        var seen = Set<String>()
        var out: [CompItem] = []
        out.reserveCapacity(items.count)

        for item in items {
            let key = item.url.absoluteString.lowercased()
            if seen.contains(key) { continue }
            seen.insert(key)
            out.append(item)
        }
        return out
    }
}

private extension Array where Element == String {
    func uniqued() -> [String] {
        var seen = Set<String>()
        return self.filter { seen.insert($0).inserted }
    }
}

private struct ConditionPicker: View {
    @Binding var condition: ItemCondition

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Condition: \(condition.displayName)")
                .font(.subheadline)
                .bold()

            Picker("Condition", selection: $condition) {
                ForEach(ItemCondition.allCases) { c in
                    Text(c.displayName).tag(c)
                }
            }
            .pickerStyle(.segmented)

            Text(condition.description)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

private struct EstimateCard: View {
    let result: EstimateResult
    let condition: ItemCondition

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ballpark price")
                .font(.headline)

            Text("Query: \(result.query)")
                .font(.caption)
                .foregroundStyle(.secondary)

            VStack(alignment: .leading, spacing: 4) {
                Text("Raw (from comps)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(result.raw.estimate.currency)
                    .font(.title2)
                    .bold()
                Text("\(result.raw.low.currency) – \(result.raw.high.currency)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Divider()

            VStack(alignment: .leading, spacing: 4) {
                Text("Adjusted (\(condition.displayName))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(result.adjusted.estimate.currency)
                    .font(.title)
                    .bold()
                Text("\(result.adjusted.low.currency) – \(result.adjusted.high.currency)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Text("Samples: \(result.sampleCount)")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color(.separator).opacity(0.35), lineWidth: 1)
        )
    }
}

private struct CompRow: View {
    let comp: CompItem

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 4) {
                Text(comp.title)
                    .font(.subheadline)
                    .lineLimit(2)
                Text(comp.source)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(comp.price.currency)
                    .bold()
                Button("Open") {
                    ExternalLinkOpener.open(comp.url)
                }
                .font(.caption)
            }
        }
        .padding(.vertical, 6)
    }
}

private extension Double {
    var currency: String {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = "USD"
        return f.string(from: NSNumber(value: self)) ?? "$\(self)"
    }
}
