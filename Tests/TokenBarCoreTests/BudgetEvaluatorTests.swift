import XCTest
@testable import TokenBarCore

final class BudgetEvaluatorTests: XCTestCase {
    private var utcCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    func testBudgetThresholdDetection() {
        let now = DateComponents(
            calendar: utcCalendar,
            timeZone: TimeZone(secondsFromGMT: 0),
            year: 2026,
            month: 6,
            day: 15,
            hour: 14
        ).date!

        // 1M input Sonnet = $3.00, 500K output Sonnet = $7.50 -> $10.50 total
        let records = [
            TokenUsageRecord(
                timestamp: now.addingTimeInterval(-600),
                provider: .claudeCode,
                model: "claude-sonnet-4-5",
                inputTokens: 1_000_000,
                outputTokens: 500_000
            )
        ]

        let config = BudgetConfig(
            dailyCostLimit: Decimal(10),    // 105% -> exceeded
            monthlyCostLimit: Decimal(12),  // 87.5% -> warning (75%)
            dailyTokenLimit: 1_600_000,     // 93.75% -> critical (90%)
            monthlyTokenLimit: nil
        )

        let evaluator = BudgetEvaluator(calendar: utcCalendar)
        let evaluation = evaluator.evaluate(records: records, config: config, referenceDate: now)

        XCTAssertEqual(evaluation.dailyCostSpent, Decimal(string: "10.50")!)
        XCTAssertEqual(evaluation.highestSeverity, .exceeded)
        XCTAssertEqual(evaluation.alerts.count, 3)
        XCTAssertEqual(evaluation.primaryAlert?.period, .daily)
        XCTAssertEqual(evaluation.primaryAlert?.metric, .cost)
        XCTAssertEqual(evaluation.primaryAlert?.threshold.severity, .exceeded)
    }

    func testAlertCooldownSuppressesDuplicatesWithinWindow() {
        let tracker = AlertCooldownTracker()
        let alert = BudgetAlert(
            period: .daily,
            metric: .cost,
            threshold: AlertThreshold(percentage: 90, severity: .critical),
            utilization: 0.92,
            message: "Daily spend reached 92% of $20 limit"
        )

        let t0 = Date(timeIntervalSince1970: 1_780_000_000)
        let firstBatch = tracker.consumeEligibleAlerts(from: [alert], cooldownMinutes: 60, now: t0)
        XCTAssertEqual(firstBatch.count, 1)

        // 30 minutes later -> still in cooldown
        let secondBatch = tracker.consumeEligibleAlerts(
            from: [alert],
            cooldownMinutes: 60,
            now: t0.addingTimeInterval(30 * 60)
        )
        XCTAssertTrue(secondBatch.isEmpty)

        // 61 minutes later -> eligible again
        let thirdBatch = tracker.consumeEligibleAlerts(
            from: [alert],
            cooldownMinutes: 60,
            now: t0.addingTimeInterval(61 * 60)
        )
        XCTAssertEqual(thirdBatch.count, 1)
    }
}
