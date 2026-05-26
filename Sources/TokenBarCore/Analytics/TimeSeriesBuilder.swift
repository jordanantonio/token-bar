import Foundation

/// Builds contiguous daily and hourly usage buckets suitable for Swift Charts.
public struct TimeSeriesBuilder: Sendable {
    public let pricingEngine: PricingEngine
    public let calendar: Calendar

    public init(
        pricingEngine: PricingEngine = PricingEngine(),
        calendar: Calendar = .current
    ) {
        self.pricingEngine = pricingEngine
        self.calendar = calendar
    }

    /// Builds one `HourlyUsageBucket` per hour for the calendar day of `referenceDate`
    /// (from 00:00 up to the current hour or all 24 hours).
    public func hourlyBuckets(
        for records: [TokenUsageRecord],
        on referenceDate: Date = Date(),
        includeFutureHours: Bool = false
    ) -> [HourlyUsageBucket] {
        let dayStart = calendar.startOfDay(for: referenceDate)
        guard let nextDayStart = calendar.date(byAdding: .day, value: 1, to: dayStart) else {
            return []
        }

        let currentHour = calendar.component(.hour, from: referenceDate)
        let hourCount = includeFutureHours ? 24 : (currentHour + 1)

        var grouped: [Int: [TokenUsageRecord]] = [:]
        for record in records where record.timestamp >= dayStart && record.timestamp < nextDayStart {
            let hour = calendar.component(.hour, from: record.timestamp)
            grouped[hour, default: []].append(record)
        }

        var buckets: [HourlyUsageBucket] = []
        buckets.reserveCapacity(hourCount)
        for hour in 0..<hourCount {
            guard let hourDate = calendar.date(byAdding: .hour, value: hour, to: dayStart) else {
                continue
            }
            let items = grouped[hour] ?? []
            buckets.append(
                HourlyUsageBucket(
                    hourStart: hourDate,
                    totalTokens: items.reduce(0) { $0 + $1.totalTokens },
                    cost: pricingEngine.totalCost(for: items),
                    eventCount: items.count
                )
            )
        }
        return buckets
    }

    /// Builds contiguous `DailyUsageBucket` entries for the past `days` calendar days ending on `referenceDate`.
    public func dailyBuckets(
        for records: [TokenUsageRecord],
        days: Int,
        endingOn referenceDate: Date = Date()
    ) -> [DailyUsageBucket] {
        let clampedDays = max(1, days)
        let endDay = calendar.startOfDay(for: referenceDate)
        guard let startDay = calendar.date(byAdding: .day, value: -(clampedDays - 1), to: endDay),
              let exclusiveEnd = calendar.date(byAdding: .day, value: 1, to: endDay) else {
            return []
        }

        var grouped: [Date: [TokenUsageRecord]] = [:]
        for record in records where record.timestamp >= startDay && record.timestamp < exclusiveEnd {
            let bucketDay = calendar.startOfDay(for: record.timestamp)
            grouped[bucketDay, default: []].append(record)
        }

        var buckets: [DailyUsageBucket] = []
        buckets.reserveCapacity(clampedDays)
        for offset in 0..<clampedDays {
            guard let day = calendar.date(byAdding: .day, value: offset, to: startDay) else {
                continue
            }
            let items = grouped[day] ?? []
            buckets.append(
                DailyUsageBucket(
                    date: day,
                    inputTokens: items.reduce(0) { $0 + $1.inputTokens },
                    outputTokens: items.reduce(0) { $0 + $1.outputTokens },
                    cacheReadTokens: items.reduce(0) { $0 + $1.cacheReadTokens },
                    cacheWriteTokens: items.reduce(0) { $0 + $1.cacheWriteTokens },
                    cost: pricingEngine.totalCost(for: items),
                    eventCount: items.count
                )
            )
        }
        return buckets
    }
}
