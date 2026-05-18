import Foundation

/// Aggregated token and cost totals for a single calendar day.
public struct DailyUsageBucket: Codable, Sendable, Equatable, Identifiable {
    public var id: Date { date }
    public let date: Date
    public let inputTokens: Int
    public let outputTokens: Int
    public let cacheReadTokens: Int
    public let cacheWriteTokens: Int
    public let cost: Decimal
    public let eventCount: Int

    public init(
        date: Date,
        inputTokens: Int = 0,
        outputTokens: Int = 0,
        cacheReadTokens: Int = 0,
        cacheWriteTokens: Int = 0,
        cost: Decimal = 0,
        eventCount: Int = 0
    ) {
        self.date = date
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cacheReadTokens = cacheReadTokens
        self.cacheWriteTokens = cacheWriteTokens
        self.cost = cost
        self.eventCount = eventCount
    }

    public var totalTokens: Int {
        inputTokens + outputTokens + cacheReadTokens + cacheWriteTokens
    }

    public var costDouble: Double {
        NSDecimalNumber(decimal: cost).doubleValue
    }
}

/// Aggregated token and cost totals for a single hour of a day.
public struct HourlyUsageBucket: Codable, Sendable, Equatable, Identifiable {
    public var id: Date { hourStart }
    public let hourStart: Date
    public let totalTokens: Int
    public let cost: Decimal
    public let eventCount: Int

    public init(
        hourStart: Date,
        totalTokens: Int = 0,
        cost: Decimal = 0,
        eventCount: Int = 0
    ) {
        self.hourStart = hourStart
        self.totalTokens = totalTokens
        self.cost = cost
        self.eventCount = eventCount
    }

    public var costDouble: Double {
        NSDecimalNumber(decimal: cost).doubleValue
    }
}
