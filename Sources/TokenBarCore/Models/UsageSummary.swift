import Foundation

/// Selectable dashboard aggregation windows.
public enum TimeRange: String, Codable, CaseIterable, Sendable, Identifiable {
    case today = "today"
    case last7Days = "7d"
    case last30Days = "30d"
    case allTime = "all"

    public var id: String { rawValue }

    public var shortLabel: String {
        switch self {
        case .today: return "Today"
        case .last7Days: return "7D"
        case .last30Days: return "30D"
        case .allTime: return "All"
        }
    }

    public var displayName: String {
        switch self {
        case .today: return "Today"
        case .last7Days: return "Last 7 Days"
        case .last30Days: return "Last 30 Days"
        case .allTime: return "All Time"
        }
    }

    /// Returns the inclusive start date for this range relative to `referenceDate`,
    /// or `nil` for `.allTime`.
    public func startDate(relativeTo referenceDate: Date = Date(), calendar: Calendar = .current) -> Date? {
        switch self {
        case .today:
            return calendar.startOfDay(for: referenceDate)
        case .last7Days:
            let startOfToday = calendar.startOfDay(for: referenceDate)
            return calendar.date(byAdding: .day, value: -6, to: startOfToday)
        case .last30Days:
            let startOfToday = calendar.startOfDay(for: referenceDate)
            return calendar.date(byAdding: .day, value: -29, to: startOfToday)
        case .allTime:
            return nil
        }
    }
}

/// Aggregated token usage and cost totals for a given time range.
public struct UsageSummary: Codable, Sendable, Equatable {
    public let timeRange: TimeRange
    public let inputTokens: Int
    public let outputTokens: Int
    public let cacheReadTokens: Int
    public let cacheWriteTokens: Int
    public let totalCost: Decimal
    public let cacheSavings: Decimal
    public let eventCount: Int
    public let sessionCount: Int

    public init(
        timeRange: TimeRange,
        inputTokens: Int = 0,
        outputTokens: Int = 0,
        cacheReadTokens: Int = 0,
        cacheWriteTokens: Int = 0,
        totalCost: Decimal = 0,
        cacheSavings: Decimal = 0,
        eventCount: Int = 0,
        sessionCount: Int = 0
    ) {
        self.timeRange = timeRange
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cacheReadTokens = cacheReadTokens
        self.cacheWriteTokens = cacheWriteTokens
        self.totalCost = totalCost
        self.cacheSavings = cacheSavings
        self.eventCount = eventCount
        self.sessionCount = sessionCount
    }

    public var totalTokens: Int {
        inputTokens + outputTokens + cacheReadTokens + cacheWriteTokens
    }

    /// Fraction of prompt tokens served from cache (`0.0 ... 1.0`).
    public var cacheHitRatio: Double {
        let promptTotal = inputTokens + cacheReadTokens + cacheWriteTokens
        guard promptTotal > 0 else { return 0 }
        return Double(cacheReadTokens) / Double(promptTotal)
    }

    public static func empty(for range: TimeRange) -> UsageSummary {
        UsageSummary(timeRange: range)
    }
}
