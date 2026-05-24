import Foundation

/// Aggregates `TokenUsageRecord` events into summaries and dimensional breakdowns.
public struct UsageAggregator: Sendable {
    public let pricingEngine: PricingEngine
    public let calendar: Calendar

    public init(
        pricingEngine: PricingEngine = PricingEngine(),
        calendar: Calendar = .current
    ) {
        self.pricingEngine = pricingEngine
        self.calendar = calendar
    }

    /// Filters `records` to those falling within `timeRange` relative to `referenceDate`.
    public func filter(
        records: [TokenUsageRecord],
        for timeRange: TimeRange,
        referenceDate: Date = Date()
    ) -> [TokenUsageRecord] {
        guard let start = timeRange.startDate(relativeTo: referenceDate, calendar: calendar) else {
            return records
        }
        return records.filter { $0.timestamp >= start && $0.timestamp <= referenceDate }
    }

    /// Computes a `UsageSummary` for the requested `timeRange`.
    public func summarize(
        records: [TokenUsageRecord],
        for timeRange: TimeRange,
        referenceDate: Date = Date()
    ) -> UsageSummary {
        let scoped = filter(records: records, for: timeRange, referenceDate: referenceDate)
        guard !scoped.isEmpty else {
            return .empty(for: timeRange)
        }

        var inputTokens = 0
        var outputTokens = 0
        var cacheReadTokens = 0
        var cacheWriteTokens = 0
        var totalCost = Decimal(0)
        var cacheSavings = Decimal(0)
        var sessions = Set<String>()

        for record in scoped {
            inputTokens += record.inputTokens
            outputTokens += record.outputTokens
            cacheReadTokens += record.cacheReadTokens
            cacheWriteTokens += record.cacheWriteTokens
            totalCost += pricingEngine.cost(for: record)
            cacheSavings += pricingEngine.cacheSavings(for: record)
            if let sid = record.sessionId, !sid.isEmpty {
                sessions.insert(sid)
            }
        }

        return UsageSummary(
            timeRange: timeRange,
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            cacheReadTokens: cacheReadTokens,
            cacheWriteTokens: cacheWriteTokens,
            totalCost: totalCost,
            cacheSavings: cacheSavings,
            eventCount: scoped.count,
            sessionCount: sessions.count
        )
    }
}
