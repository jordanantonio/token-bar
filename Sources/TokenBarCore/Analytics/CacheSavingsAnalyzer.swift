import Foundation

/// Detailed summary of prompt-cache efficiency and cost savings.
public struct CacheSavingsReport: Codable, Sendable, Equatable {
    public let cacheReadTokens: Int
    public let cacheWriteTokens: Int
    public let uncachedInputTokens: Int
    /// Fraction of all prompt tokens served from cache (`0.0 ... 1.0`).
    public let cacheHitRatio: Double
    /// USD saved by reading from cache vs. paying standard input token rates.
    public let grossSavingsUSD: Decimal
    /// Additional USD spent on cache-write creation overhead above standard input rates.
    public let cacheWritePremiumUSD: Decimal
    /// Net USD saved after accounting for cache-write premiums.
    public let netSavingsUSD: Decimal
    /// Effective percentage saved on total prompt input cost (`0.0 ... 1.0`).
    public let effectiveDiscountRate: Double

    public init(
        cacheReadTokens: Int = 0,
        cacheWriteTokens: Int = 0,
        uncachedInputTokens: Int = 0,
        cacheHitRatio: Double = 0,
        grossSavingsUSD: Decimal = 0,
        cacheWritePremiumUSD: Decimal = 0,
        netSavingsUSD: Decimal = 0,
        effectiveDiscountRate: Double = 0
    ) {
        self.cacheReadTokens = cacheReadTokens
        self.cacheWriteTokens = cacheWriteTokens
        self.uncachedInputTokens = uncachedInputTokens
        self.cacheHitRatio = cacheHitRatio
        self.grossSavingsUSD = grossSavingsUSD
        self.cacheWritePremiumUSD = cacheWritePremiumUSD
        self.netSavingsUSD = netSavingsUSD
        self.effectiveDiscountRate = effectiveDiscountRate
    }

    public static let empty = CacheSavingsReport()
}

/// Computes prompt-cache hit rates and net dollar savings across usage records.
public struct CacheSavingsAnalyzer: Sendable {
    public let pricingEngine: PricingEngine
    private static let oneMillion = Decimal(1_000_000)

    public init(pricingEngine: PricingEngine = PricingEngine()) {
        self.pricingEngine = pricingEngine
    }

    public func analyze(records: [TokenUsageRecord]) -> CacheSavingsReport {
        guard !records.isEmpty else { return .empty }

        var cacheRead = 0
        var cacheWrite = 0
        var uncachedInput = 0
        var grossSavings = Decimal(0)
        var writePremium = Decimal(0)
        var uncachedBaselinePromptCost = Decimal(0)

        for record in records {
            cacheRead += record.cacheReadTokens
            cacheWrite += record.cacheWriteTokens
            uncachedInput += record.inputTokens

            guard let pricing = pricingEngine.pricing(for: record.model) else { continue }

            let savings = pricing.cacheSavings(cacheReadTokens: record.cacheReadTokens)
            grossSavings += savings

            if record.cacheWriteTokens > 0 {
                let extraPerMillion = max(0, pricing.cacheWritePerMillion - pricing.inputPerMillion)
                writePremium += (Decimal(record.cacheWriteTokens) * extraPerMillion) / Self.oneMillion
            }

            let promptTokens = record.inputTokens + record.cacheReadTokens + record.cacheWriteTokens
            uncachedBaselinePromptCost += (Decimal(promptTokens) * pricing.inputPerMillion) / Self.oneMillion
        }

        let totalPromptTokens = uncachedInput + cacheRead + cacheWrite
        let hitRatio = totalPromptTokens > 0 ? Double(cacheRead) / Double(totalPromptTokens) : 0
        let netSavings = max(0, grossSavings - writePremium)

        let baselineDouble = NSDecimalNumber(decimal: uncachedBaselinePromptCost).doubleValue
        let netDouble = NSDecimalNumber(decimal: netSavings).doubleValue
        let discountRate = baselineDouble > 0 ? min(1.0, max(0.0, netDouble / baselineDouble)) : 0

        return CacheSavingsReport(
            cacheReadTokens: cacheRead,
            cacheWriteTokens: cacheWrite,
            uncachedInputTokens: uncachedInput,
            cacheHitRatio: hitRatio,
            grossSavingsUSD: grossSavings,
            cacheWritePremiumUSD: writePremium,
            netSavingsUSD: netSavings,
            effectiveDiscountRate: discountRate
        )
    }
}
