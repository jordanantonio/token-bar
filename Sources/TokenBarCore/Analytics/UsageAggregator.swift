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

    /// Groups records by `Provider`, sorted descending by total cost.
    public func providerBreakdown(
        records: [TokenUsageRecord],
        for timeRange: TimeRange,
        referenceDate: Date = Date()
    ) -> [ProviderUsage] {
        let scoped = filter(records: records, for: timeRange, referenceDate: referenceDate)
        guard !scoped.isEmpty else { return [] }

        let grouped = Dictionary(grouping: scoped, by: \.provider)
        let grandTotalCost = pricingEngine.totalCost(for: scoped)
        let grandTotalDouble = NSDecimalNumber(decimal: grandTotalCost).doubleValue

        return grouped.map { provider, items in
            let cost = pricingEngine.totalCost(for: items)
            let costDouble = NSDecimalNumber(decimal: cost).doubleValue
            let share = grandTotalDouble > 0 ? (costDouble / grandTotalDouble) : 0
            return ProviderUsage(
                provider: provider,
                totalTokens: items.reduce(0) { $0 + $1.totalTokens },
                inputTokens: items.reduce(0) { $0 + $1.inputTokens },
                outputTokens: items.reduce(0) { $0 + $1.outputTokens },
                cacheReadTokens: items.reduce(0) { $0 + $1.cacheReadTokens },
                cost: cost,
                costShare: share,
                eventCount: items.count
            )
        }
        .sorted { lhs, rhs in
            if lhs.cost != rhs.cost { return lhs.cost > rhs.cost }
            return lhs.totalTokens > rhs.totalTokens
        }
    }

    /// Groups records by `(provider, model)` display name, sorted descending by total cost.
    public func modelBreakdown(
        records: [TokenUsageRecord],
        for timeRange: TimeRange,
        referenceDate: Date = Date()
    ) -> [ModelUsage] {
        let scoped = filter(records: records, for: timeRange, referenceDate: referenceDate)
        guard !scoped.isEmpty else { return [] }

        struct Key: Hashable {
            let provider: Provider
            let displayModel: String
        }

        let grouped = Dictionary(grouping: scoped) { record in
            Key(provider: record.provider, displayModel: pricingEngine.displayName(for: record.model))
        }
        let grandTotalCost = pricingEngine.totalCost(for: scoped)
        let grandTotalDouble = NSDecimalNumber(decimal: grandTotalCost).doubleValue

        return grouped.map { key, items in
            let cost = pricingEngine.totalCost(for: items)
            let costDouble = NSDecimalNumber(decimal: cost).doubleValue
            let share = grandTotalDouble > 0 ? (costDouble / grandTotalDouble) : 0
            return ModelUsage(
                model: key.displayModel,
                provider: key.provider,
                totalTokens: items.reduce(0) { $0 + $1.totalTokens },
                inputTokens: items.reduce(0) { $0 + $1.inputTokens },
                outputTokens: items.reduce(0) { $0 + $1.outputTokens },
                cacheReadTokens: items.reduce(0) { $0 + $1.cacheReadTokens },
                cost: cost,
                costShare: share,
                eventCount: items.count
            )
        }
        .sorted { lhs, rhs in
            if lhs.cost != rhs.cost { return lhs.cost > rhs.cost }
            return lhs.totalTokens > rhs.totalTokens
        }
    }

    /// Groups records by project/repository path, sorted descending by total cost.
    public func projectBreakdown(
        records: [TokenUsageRecord],
        for timeRange: TimeRange,
        referenceDate: Date = Date()
    ) -> [ProjectUsage] {
        let scoped = filter(records: records, for: timeRange, referenceDate: referenceDate)
        guard !scoped.isEmpty else { return [] }

        let grouped = Dictionary(grouping: scoped) { record in
            (record.projectPath?.isEmpty == false) ? record.projectPath! : "Uncategorized"
        }
        let grandTotalCost = pricingEngine.totalCost(for: scoped)
        let grandTotalDouble = NSDecimalNumber(decimal: grandTotalCost).doubleValue

        return grouped.map { path, items in
            let cost = pricingEngine.totalCost(for: items)
            let costDouble = NSDecimalNumber(decimal: cost).doubleValue
            let share = grandTotalDouble > 0 ? (costDouble / grandTotalDouble) : 0
            let sessions = Set(items.compactMap(\.sessionId).filter { !$0.isEmpty })

            // Find most frequently used model in this project
            let modelCounts = Dictionary(grouping: items) { pricingEngine.displayName(for: $0.model) }
                .mapValues(\.count)
            let topModel = modelCounts.max { $0.value < $1.value }?.key

            let displayName = path == "Uncategorized"
                ? "Uncategorized"
                : URL(fileURLWithPath: path).lastPathComponent

            return ProjectUsage(
                projectName: displayName,
                projectPath: path,
                totalTokens: items.reduce(0) { $0 + $1.totalTokens },
                cost: cost,
                costShare: share,
                sessionCount: sessions.count,
                eventCount: items.count,
                topModel: topModel
            )
        }
        .sorted { lhs, rhs in
            if lhs.cost != rhs.cost { return lhs.cost > rhs.cost }
            return lhs.totalTokens > rhs.totalTokens
        }
    }
}
