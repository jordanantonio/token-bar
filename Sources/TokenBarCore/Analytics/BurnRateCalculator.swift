import Foundation

/// Snapshot of current spending velocity and projected monthly spend.
public struct BurnRateSnapshot: Codable, Sendable, Equatable {
    /// Rolling USD spend per hour over the active lookback window.
    public let costPerHour: Decimal
    /// Rolling tokens consumed per hour over the active lookback window.
    public let tokensPerHour: Double
    /// Average daily USD spend across active days in the recent window.
    public let dailyAverageCost: Decimal
    /// Projected 30-day / current-month total USD spend.
    public let projectedMonthlyCost: Decimal
    /// Lookback window in hours used to compute the hourly burn rate.
    public let windowHours: Double

    public init(
        costPerHour: Decimal = 0,
        tokensPerHour: Double = 0,
        dailyAverageCost: Decimal = 0,
        projectedMonthlyCost: Decimal = 0,
        windowHours: Double = 1
    ) {
        self.costPerHour = costPerHour
        self.tokensPerHour = tokensPerHour
        self.dailyAverageCost = dailyAverageCost
        self.projectedMonthlyCost = projectedMonthlyCost
        self.windowHours = windowHours
    }

    public static let zero = BurnRateSnapshot()
}

/// Calculates real-time hourly burn rates and projected monthly spending.
public struct BurnRateCalculator: Sendable {
    public let pricingEngine: PricingEngine
    public let calendar: Calendar

    public init(
        pricingEngine: PricingEngine = PricingEngine(),
        calendar: Calendar = .current
    ) {
        self.pricingEngine = pricingEngine
        self.calendar = calendar
    }

    /// Computes hourly burn rate over the trailing `windowHours` (default 3 hours)
    /// and projects monthly spend using month-to-date pacing (blended with 7-day rolling average
    /// early in the month).
    public func calculate(
        records: [TokenUsageRecord],
        referenceDate: Date = Date(),
        windowHours: Double = 3.0
    ) -> BurnRateSnapshot {
        guard !records.isEmpty else { return .zero }

        let safeWindow = max(0.25, windowHours)
        let windowStart = referenceDate.addingTimeInterval(-safeWindow * 3600.0)
        let recent = records.filter { $0.timestamp >= windowStart && $0.timestamp <= referenceDate }

        let recentCost = pricingEngine.totalCost(for: recent)
        let recentTokens = recent.reduce(0) { $0 + $1.totalTokens }

        let windowDecimal = Decimal(safeWindow)
        let costPerHour = recentCost / windowDecimal
        let tokensPerHour = Double(recentTokens) / safeWindow

        // Calculate month-to-date spend and elapsed days in current month
        let monthComponents = calendar.dateComponents([.year, .month], from: referenceDate)
        let startOfMonth = calendar.date(from: monthComponents) ?? calendar.startOfDay(for: referenceDate)
        let daysInMonth = calendar.range(of: .day, in: .month, for: referenceDate)?.count ?? 30

        let elapsedSeconds = max(3600.0, referenceDate.timeIntervalSince(startOfMonth))
        let elapsedDays = max(1.0, elapsedSeconds / 86400.0)

        let mtdRecords = records.filter { $0.timestamp >= startOfMonth && $0.timestamp <= referenceDate }
        let mtdCost = pricingEngine.totalCost(for: mtdRecords)

        let dailyAverageCost: Decimal
        let projectedMonthlyCost: Decimal

        if mtdRecords.isEmpty {
            // Fall back to trailing 7 days
            let sevenDaysAgo = referenceDate.addingTimeInterval(-7 * 86400)
            let last7 = records.filter { $0.timestamp >= sevenDaysAgo && $0.timestamp <= referenceDate }
            let last7Cost = pricingEngine.totalCost(for: last7)
            dailyAverageCost = last7Cost / Decimal(7)
            projectedMonthlyCost = dailyAverageCost * Decimal(daysInMonth)
        } else {
            dailyAverageCost = mtdCost / Decimal(elapsedDays)
            projectedMonthlyCost = dailyAverageCost * Decimal(daysInMonth)
        }

        return BurnRateSnapshot(
            costPerHour: costPerHour,
            tokensPerHour: tokensPerHour,
            dailyAverageCost: dailyAverageCost,
            projectedMonthlyCost: projectedMonthlyCost,
            windowHours: safeWindow
        )
    }
}
