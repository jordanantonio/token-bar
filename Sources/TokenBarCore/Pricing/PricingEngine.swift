import Foundation

/// Resolves model names to `ModelPricing` rates and computes exact `Decimal` costs.
public struct PricingEngine: Sendable {
    public let catalog: [ModelPricing]
    public let customOverrides: [String: ModelPricing]

    public init(
        catalog: [ModelPricing] = PricingCatalog.builtInModels,
        customOverrides: [String: ModelPricing] = [:]
    ) {
        self.catalog = catalog
        var normalizedOverrides: [String: ModelPricing] = [:]
        for (key, value) in customOverrides {
            normalizedOverrides[Self.normalize(key)] = value
        }
        self.customOverrides = normalizedOverrides
    }

    /// Resolves a raw model identifier (e.g., `claude-sonnet-4-5-20250929`, `anthropic/claude-opus-4-1`)
    /// to the best matching `ModelPricing` entry.
    public func pricing(for modelName: String) -> ModelPricing? {
        let normalized = Self.normalize(modelName)
        guard !normalized.isEmpty else { return nil }

        // 1. Custom user override
        if let override = customOverrides[normalized] {
            return override
        }

        // 2. Exact modelId match
        if let exact = catalog.first(where: { Self.normalize($0.modelId) == normalized }) {
            return exact
        }

        // 3. Exact alias match
        if let aliasMatch = catalog.first(where: { model in
            model.aliases.contains { Self.normalize($0) == normalized }
        }) {
            return aliasMatch
        }

        // 4. Longest prefix / substring match across modelIds and aliases
        var bestMatch: (pricing: ModelPricing, score: Int)?
        for model in catalog {
            let candidates = [model.modelId] + model.aliases
            for candidate in candidates {
                let normCandidate = Self.normalize(candidate)
                guard !normCandidate.isEmpty else { continue }
                if normalized.hasPrefix(normCandidate) || normalized.contains(normCandidate) {
                    let score = normCandidate.count + (normalized.hasPrefix(normCandidate) ? 10 : 0)
                    if bestMatch == nil || score > bestMatch!.score {
                        bestMatch = (model, score)
                    }
                }
            }
        }
        if let bestMatch {
            return bestMatch.pricing
        }

        // 5. Family fallback (opus, sonnet, haiku, codex, gpt-4o, gemini-pro, gemini-flash)
        if normalized.contains("opus") {
            return catalog.first(where: { $0.modelId == "claude-opus-4-5" })
        }
        if normalized.contains("sonnet") {
            return catalog.first(where: { $0.modelId == "claude-sonnet-4-5" })
        }
        if normalized.contains("haiku") {
            return catalog.first(where: { $0.modelId == "claude-haiku-4-5" })
        }
        if normalized.contains("codex") {
            return catalog.first(where: { $0.modelId == "gpt-5-codex" })
        }
        if normalized.contains("gemini") && normalized.contains("flash") {
            return catalog.first(where: { $0.modelId == "gemini-2.5-flash" })
        }
        if normalized.contains("gemini") {
            return catalog.first(where: { $0.modelId == "gemini-2.5-pro" })
        }

        return nil
    }

    /// Computes total USD cost for a single usage record. Returns `0` if model is unknown.
    public func cost(for record: TokenUsageRecord) -> Decimal {
        guard let pricing = pricing(for: record.model) else { return 0 }
        return pricing.totalCost(for: record)
    }

    /// Computes full USD cost breakdown for a single usage record.
    public func costBreakdown(for record: TokenUsageRecord) -> CostBreakdown {
        guard let pricing = pricing(for: record.model) else { return .zero }
        return pricing.costBreakdown(
            inputTokens: record.inputTokens,
            outputTokens: record.outputTokens,
            cacheReadTokens: record.cacheReadTokens,
            cacheWriteTokens: record.cacheWriteTokens
        )
    }

    /// Computes USD saved from prompt-cache reads for a single record.
    public func cacheSavings(for record: TokenUsageRecord) -> Decimal {
        guard record.cacheReadTokens > 0, let pricing = pricing(for: record.model) else {
            return 0
        }
        return pricing.cacheSavings(cacheReadTokens: record.cacheReadTokens)
    }

    /// Computes total USD cost across a batch of records.
    public func totalCost(for records: [TokenUsageRecord]) -> Decimal {
        records.reduce(Decimal(0)) { $0 + cost(for: $1) }
    }

    /// Computes total USD saved from prompt caching across a batch of records.
    public func totalCacheSavings(for records: [TokenUsageRecord]) -> Decimal {
        records.reduce(Decimal(0)) { $0 + cacheSavings(for: $1) }
    }

    /// Returns a clean display name for a raw model string, falling back to the raw string.
    public func displayName(for modelName: String) -> String {
        pricing(for: modelName)?.displayName ?? modelName
    }

    /// Normalizes a model name by lowercasing, stripping provider prefixes (`anthropic/`, `openai/`),
    /// and collapsing punctuation.
    public static func normalize(_ raw: String) -> String {
        var value = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if let slashIndex = value.lastIndex(of: "/") {
            value = String(value[value.index(after: slashIndex)...])
        }
        if let colonIndex = value.firstIndex(of: ":") {
            value = String(value[..<colonIndex])
        }
        return value
    }
}
