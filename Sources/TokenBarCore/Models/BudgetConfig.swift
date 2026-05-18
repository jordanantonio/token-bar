import Foundation

/// Severity level for a triggered budget alert.
public enum AlertSeverity: String, Codable, Sendable, Comparable, CaseIterable {
    case info
    case warning
    case critical
    case exceeded

    private var rank: Int {
        switch self {
        case .info: return 0
        case .warning: return 1
        case .critical: return 2
        case .exceeded: return 3
        }
    }

    public static func < (lhs: AlertSeverity, rhs: AlertSeverity) -> Bool {
        lhs.rank < rhs.rank
    }
}

/// Budget tracking window.
public enum BudgetPeriod: String, Codable, Sendable, CaseIterable {
    case daily
    case monthly

    public var displayName: String {
        switch self {
        case .daily: return "Daily"
        case .monthly: return "Monthly"
        }
    }
}

/// A percentage threshold that triggers a budget alert.
public struct AlertThreshold: Codable, Sendable, Equatable, Hashable, Identifiable {
    public var id: String { "\(percentage)-\(severity.rawValue)" }
    /// Trigger percentage (e.g., 75, 90, 100).
    public let percentage: Int
    public let severity: AlertSeverity

    public init(percentage: Int, severity: AlertSeverity) {
        self.percentage = max(1, percentage)
        self.severity = severity
    }

    public static let defaults: [AlertThreshold] = [
        AlertThreshold(percentage: 75, severity: .warning),
        AlertThreshold(percentage: 90, severity: .critical),
        AlertThreshold(percentage: 100, severity: .exceeded)
    ]
}

/// User-configured spending and token usage limits.
public struct BudgetConfig: Codable, Sendable, Equatable {
    public var dailyCostLimit: Decimal?
    public var monthlyCostLimit: Decimal?
    public var dailyTokenLimit: Int?
    public var monthlyTokenLimit: Int?
    public var thresholds: [AlertThreshold]
    public var cooldownMinutes: Int

    public init(
        dailyCostLimit: Decimal? = 20,
        monthlyCostLimit: Decimal? = 250,
        dailyTokenLimit: Int? = nil,
        monthlyTokenLimit: Int? = nil,
        thresholds: [AlertThreshold] = AlertThreshold.defaults,
        cooldownMinutes: Int = 60
    ) {
        self.dailyCostLimit = dailyCostLimit
        self.monthlyCostLimit = monthlyCostLimit
        self.dailyTokenLimit = dailyTokenLimit
        self.monthlyTokenLimit = monthlyTokenLimit
        self.thresholds = thresholds.sorted { $0.percentage < $1.percentage }
        self.cooldownMinutes = max(1, cooldownMinutes)
    }

    public static let `default` = BudgetConfig()
}

/// Metric tracked by a budget status or alert.
public enum BudgetMetric: String, Codable, Sendable {
    case cost
    case tokens
}

/// Active alert produced when current usage crosses a configured threshold.
public struct BudgetAlert: Codable, Sendable, Equatable, Identifiable {
    public var id: String { "\(period.rawValue)-\(metric.rawValue)-\(threshold.percentage)" }
    public let period: BudgetPeriod
    public let metric: BudgetMetric
    public let threshold: AlertThreshold
    public let utilization: Double
    public let message: String

    public init(
        period: BudgetPeriod,
        metric: BudgetMetric,
        threshold: AlertThreshold,
        utilization: Double,
        message: String
    ) {
        self.period = period
        self.metric = metric
        self.threshold = threshold
        self.utilization = utilization
        self.message = message
    }
}
