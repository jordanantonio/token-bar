import Foundation

/// Detailed USD cost breakdown for a usage record or aggregate.
public struct CostBreakdown: Codable, Sendable, Equatable {
    public let inputCost: Decimal
    public let outputCost: Decimal
    public let cacheReadCost: Decimal
    public let cacheWriteCost: Decimal

    public init(
        inputCost: Decimal = 0,
        outputCost: Decimal = 0,
        cacheReadCost: Decimal = 0,
        cacheWriteCost: Decimal = 0
    ) {
        self.inputCost = inputCost
        self.outputCost = outputCost
        self.cacheReadCost = cacheReadCost
        self.cacheWriteCost = cacheWriteCost
    }

    public var totalCost: Decimal {
        inputCost + outputCost + cacheReadCost + cacheWriteCost
    }

    public static let zero = CostBreakdown()
}

/// Per-million-token USD pricing rates for an AI model.
public struct ModelPricing: Codable, Sendable, Equatable, Hashable, Identifiable {
    public var id: String { modelId }

    /// Canonical model identifier (e.g., `claude-sonnet-4-5`).
    public let modelId: String
    public let displayName: String
    public let provider: Provider
    /// Matching aliases and prefix tokens for fuzzy lookup.
    public let aliases: [String]
    /// USD per 1,000,000 input tokens.
    public let inputPerMillion: Decimal
    /// USD per 1,000,000 output tokens.
    public let outputPerMillion: Decimal
    /// USD per 1,000,000 cache-read tokens.
    public let cacheReadPerMillion: Decimal
    /// USD per 1,000,000 cache-write (creation) tokens.
    public let cacheWritePerMillion: Decimal

    private static let oneMillion = Decimal(1_000_000)

    public init(
        modelId: String,
        displayName: String,
        provider: Provider,
        aliases: [String] = [],
        inputPerMillion: Decimal,
        outputPerMillion: Decimal,
        cacheReadPerMillion: Decimal? = nil,
        cacheWritePerMillion: Decimal? = nil
    ) {
        self.modelId = modelId
        self.displayName = displayName
        self.provider = provider
        self.aliases = aliases
        self.inputPerMillion = inputPerMillion
        self.outputPerMillion = outputPerMillion
        self.cacheReadPerMillion = cacheReadPerMillion ?? (inputPerMillion * Decimal(string: "0.1")!)
        self.cacheWritePerMillion = cacheWritePerMillion ?? inputPerMillion
    }

    /// Computes exact `Decimal` cost breakdown for the given token counts.
    public func costBreakdown(
        inputTokens: Int,
        outputTokens: Int,
        cacheReadTokens: Int = 0,
        cacheWriteTokens: Int = 0
    ) -> CostBreakdown {
        let input = (Decimal(max(0, inputTokens)) * inputPerMillion) / Self.oneMillion
        let output = (Decimal(max(0, outputTokens)) * outputPerMillion) / Self.oneMillion
        let cacheRead = (Decimal(max(0, cacheReadTokens)) * cacheReadPerMillion) / Self.oneMillion
        let cacheWrite = (Decimal(max(0, cacheWriteTokens)) * cacheWritePerMillion) / Self.oneMillion
        return CostBreakdown(
            inputCost: input,
            outputCost: output,
            cacheReadCost: cacheRead,
            cacheWriteCost: cacheWrite
        )
    }

    /// Computes total USD cost for a `TokenUsageRecord`.
    public func totalCost(for record: TokenUsageRecord) -> Decimal {
        costBreakdown(
            inputTokens: record.inputTokens,
            outputTokens: record.outputTokens,
            cacheReadTokens: record.cacheReadTokens,
            cacheWriteTokens: record.cacheWriteTokens
        ).totalCost
    }

    /// Computes USD saved by reading `cacheReadTokens` from cache instead of paying full input token rate.
    public func cacheSavings(cacheReadTokens: Int) -> Decimal {
        guard cacheReadTokens > 0 else { return 0 }
        let fullInputCost = (Decimal(cacheReadTokens) * inputPerMillion) / Self.oneMillion
        let cachedCost = (Decimal(cacheReadTokens) * cacheReadPerMillion) / Self.oneMillion
        return max(0, fullInputCost - cachedCost)
    }
}
