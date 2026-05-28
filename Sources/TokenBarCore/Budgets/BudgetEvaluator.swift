import Foundation

/// Evaluated state of all configured budgets at a point in time.
public struct BudgetEvaluation: Sendable, Equatable {
    public let dailyCostSpent: Decimal
    public let monthlyCostSpent: Decimal
    public let dailyTokensUsed: Int
    public let monthlyTokensUsed: Int
    public let dailyCostUtilization: Double?
    public let monthlyCostUtilization: Double?
    public let dailyTokenUtilization: Double?
    public let monthlyTokenUtilization: Double?
    public let alerts: [BudgetAlert]

    public init(
        dailyCostSpent: Decimal = 0,
        monthlyCostSpent: Decimal = 0,
        dailyTokensUsed: Int = 0,
        monthlyTokensUsed: Int = 0,
        dailyCostUtilization: Double? = nil,
        monthlyCostUtilization: Double? = nil,
        dailyTokenUtilization: Double? = nil,
        monthlyTokenUtilization: Double? = nil,
        alerts: [BudgetAlert] = []
    ) {
        self.dailyCostSpent = dailyCostSpent
        self.monthlyCostSpent = monthlyCostSpent
        self.dailyTokensUsed = dailyTokensUsed
        self.monthlyTokensUsed = monthlyTokensUsed
        self.dailyCostUtilization = dailyCostUtilization
        self.monthlyCostUtilization = monthlyCostUtilization
        self.dailyTokenUtilization = dailyTokenUtilization
        self.monthlyTokenUtilization = monthlyTokenUtilization
        self.alerts = alerts
    }

    /// Highest alert severity currently active, or `nil` if within all thresholds.
    public var highestSeverity: AlertSeverity? {
        alerts.map(\.threshold.severity).max()
    }

    /// Most severe active alert for prominent banner display.
    public var primaryAlert: BudgetAlert? {
        alerts.max { lhs, rhs in
            if lhs.threshold.severity != rhs.threshold.severity {
                return lhs.threshold.severity < rhs.threshold.severity
            }
            return lhs.utilization < rhs.utilization
        }
    }

    public static let empty = BudgetEvaluation()
}

/// Evaluates daily and monthly usage against a `BudgetConfig` and detects crossed thresholds.
public struct BudgetEvaluator: Sendable {
    public let pricingEngine: PricingEngine
    public let calendar: Calendar

    public init(
        pricingEngine: PricingEngine = PricingEngine(),
        calendar: Calendar = .current
    ) {
        self.pricingEngine = pricingEngine
        self.calendar = calendar
    }

    public func evaluate(
        records: [TokenUsageRecord],
        config: BudgetConfig,
        referenceDate: Date = Date()
    ) -> BudgetEvaluation {
        let dayStart = calendar.startOfDay(for: referenceDate)
        let monthComponents = calendar.dateComponents([.year, .month], from: referenceDate)
        let monthStart = calendar.date(from: monthComponents) ?? dayStart

        let todayRecords = records.filter { $0.timestamp >= dayStart && $0.timestamp <= referenceDate }
        let monthRecords = records.filter { $0.timestamp >= monthStart && $0.timestamp <= referenceDate }

        let dailyCost = pricingEngine.totalCost(for: todayRecords)
        let monthlyCost = pricingEngine.totalCost(for: monthRecords)
        let dailyTokens = todayRecords.reduce(0) { $0 + $1.totalTokens }
        let monthlyTokens = monthRecords.reduce(0) { $0 + $1.totalTokens }

        let dailyCostUtil = ratio(spent: dailyCost, limit: config.dailyCostLimit)
        let monthlyCostUtil = ratio(spent: monthlyCost, limit: config.monthlyCostLimit)
        let dailyTokenUtil = ratio(used: dailyTokens, limit: config.dailyTokenLimit)
        let monthlyTokenUtil = ratio(used: monthlyTokens, limit: config.monthlyTokenLimit)

        var alerts: [BudgetAlert] = []
        let sortedThresholds = config.thresholds.sorted { $0.percentage < $1.percentage }

        if let util = dailyCostUtil, let limit = config.dailyCostLimit,
           let threshold = highestCrossedThreshold(utilization: util, in: sortedThresholds) {
            let pct = Int((util * 100).rounded())
            alerts.append(
                BudgetAlert(
                    period: .daily,
                    metric: .cost,
                    threshold: threshold,
                    utilization: util,
                    message: "Daily spend reached \(pct)% of $\(limit) limit"
                )
            )
        }

        if let util = monthlyCostUtil, let limit = config.monthlyCostLimit,
           let threshold = highestCrossedThreshold(utilization: util, in: sortedThresholds) {
            let pct = Int((util * 100).rounded())
            alerts.append(
                BudgetAlert(
                    period: .monthly,
                    metric: .cost,
                    threshold: threshold,
                    utilization: util,
                    message: "Monthly spend reached \(pct)% of $\(limit) limit"
                )
            )
        }

        if let util = dailyTokenUtil, let limit = config.dailyTokenLimit,
           let threshold = highestCrossedThreshold(utilization: util, in: sortedThresholds) {
            let pct = Int((util * 100).rounded())
            alerts.append(
                BudgetAlert(
                    period: .daily,
                    metric: .tokens,
                    threshold: threshold,
                    utilization: util,
                    message: "Daily token usage reached \(pct)% of \(limit) token limit"
                )
            )
        }

        if let util = monthlyTokenUtil, let limit = config.monthlyTokenLimit,
           let threshold = highestCrossedThreshold(utilization: util, in: sortedThresholds) {
            let pct = Int((util * 100).rounded())
            alerts.append(
                BudgetAlert(
                    period: .monthly,
                    metric: .tokens,
                    threshold: threshold,
                    utilization: util,
                    message: "Monthly token usage reached \(pct)% of \(limit) token limit"
                )
            )
        }

        alerts.sort { lhs, rhs in
            if lhs.threshold.severity != rhs.threshold.severity {
                return lhs.threshold.severity > rhs.threshold.severity
            }
            return lhs.utilization > rhs.utilization
        }

        return BudgetEvaluation(
            dailyCostSpent: dailyCost,
            monthlyCostSpent: monthlyCost,
            dailyTokensUsed: dailyTokens,
            monthlyTokensUsed: monthlyTokens,
            dailyCostUtilization: dailyCostUtil,
            monthlyCostUtilization: monthlyCostUtil,
            dailyTokenUtilization: dailyTokenUtil,
            monthlyTokenUtilization: monthlyTokenUtil,
            alerts: alerts
        )
    }

    private func ratio(spent: Decimal, limit: Decimal?) -> Double? {
        guard let limit, limit > 0 else { return nil }
        let spentVal = NSDecimalNumber(decimal: spent).doubleValue
        let limitVal = NSDecimalNumber(decimal: limit).doubleValue
        return spentVal / limitVal
    }

    private func ratio(used: Int, limit: Int?) -> Double? {
        guard let limit, limit > 0 else { return nil }
        return Double(used) / Double(limit)
    }

    private func highestCrossedThreshold(utilization: Double, in sortedThresholds: [AlertThreshold]) -> AlertThreshold? {
        let pct = utilization * 100.0
        return sortedThresholds.last { pct >= Double($0.percentage) }
    }
}
