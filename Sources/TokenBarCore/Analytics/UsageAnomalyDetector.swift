import Foundation

/// Describes a detected daily spending spike compared to recent baseline usage.
public struct SpendAnomaly: Codable, Sendable, Equatable {
    public let currentDailyCost: Decimal
    public let baselineDailyAverage: Decimal
    public let multiplier: Double
    public let message: String

    public init(
        currentDailyCost: Decimal,
        baselineDailyAverage: Decimal,
        multiplier: Double,
        message: String
    ) {
        self.currentDailyCost = currentDailyCost
        self.baselineDailyAverage = baselineDailyAverage
        self.multiplier = multiplier
        self.message = message
    }
}

/// Detects abnormal daily spending spikes relative to the trailing active-day average.
public struct UsageAnomalyDetector: Sendable {
    public let multiplierThreshold: Double
    public let minimumDailyCostUSD: Decimal

    public init(
        multiplierThreshold: Double = 2.0,
        minimumDailyCostUSD: Decimal = Decimal(5)
    ) {
        self.multiplierThreshold = max(1.2, multiplierThreshold)
        self.minimumDailyCostUSD = max(0, minimumDailyCostUSD)
    }

    /// Evaluates contiguous `dailyBuckets` (oldest to newest, ending with today) and returns
    /// a `SpendAnomaly` if the latest day exceeds `multiplierThreshold` times the prior baseline average.
    public func detectSpike(in dailyBuckets: [DailyUsageBucket]) -> SpendAnomaly? {
        guard dailyBuckets.count >= 4, let today = dailyBuckets.last else {
            return nil
        }
        guard today.cost >= minimumDailyCostUSD else {
            return nil
        }

        let priorBuckets = dailyBuckets.dropLast().filter { $0.cost > 0 }
        guard priorBuckets.count >= 2 else {
            return nil
        }

        let totalPrior = priorBuckets.reduce(Decimal(0)) { $0 + $1.cost }
        let baseline = totalPrior / Decimal(priorBuckets.count)
        let baselineDouble = NSDecimalNumber(decimal: baseline).doubleValue
        guard baselineDouble > 0 else { return nil }

        let todayDouble = NSDecimalNumber(decimal: today.cost).doubleValue
        let multiplier = todayDouble / baselineDouble

        guard multiplier >= multiplierThreshold else {
            return nil
        }

        let formattedMult = String(format: "%.1fx", multiplier)
        return SpendAnomaly(
            currentDailyCost: today.cost,
            baselineDailyAverage: baseline,
            multiplier: multiplier,
            message: "Today's spend (\(UsageFormatters.formatCost(today.cost))) is \(formattedMult) your \(UsageFormatters.formatCost(baseline)) daily average."
        )
    }
}
