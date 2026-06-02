import XCTest
@testable import TokenBarCore

final class BurnRateAndTimeSeriesTests: XCTestCase {
    private var utcCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    private func makeDate(year: Int, month: Int, day: Int, hour: Int) -> Date {
        DateComponents(
            calendar: utcCalendar,
            timeZone: TimeZone(secondsFromGMT: 0),
            year: year,
            month: month,
            day: day,
            hour: hour
        ).date!
    }

    func testHourlyBurnRateAndMonthlyProjection() {
        // June 11 at 12:00 UTC -> 10.5 days elapsed in a 30-day month
        let now = makeDate(year: 2026, month: 6, day: 11, hour: 12)
        let records = [
            // 1 hour ago: 1M input Sonnet ($3.00)
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 6, day: 11, hour: 11),
                provider: .claudeCode,
                model: "claude-sonnet-4-5",
                inputTokens: 1_000_000,
                outputTokens: 0
            ),
            // Earlier in month: 2M input Sonnet ($6.00)
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 6, day: 5, hour: 10),
                provider: .claudeCode,
                model: "claude-sonnet-4-5",
                inputTokens: 2_000_000,
                outputTokens: 0
            )
        ]

        let calc = BurnRateCalculator(calendar: utcCalendar)
        let snapshot = calc.calculate(records: records, referenceDate: now, windowHours: 3.0)

        // $3.00 over 3 hours = $1.00 / hr
        XCTAssertEqual(snapshot.costPerHour, Decimal(string: "1.00")!)
        XCTAssertGreaterThan(snapshot.tokensPerHour, 333_000)
        // $9.00 over 10.5 days * 30 days ≈ $25.71
        let projectedDouble = NSDecimalNumber(decimal: snapshot.projectedMonthlyCost).doubleValue
        XCTAssertEqual(projectedDouble, 9.0 / 10.5 * 30.0, accuracy: 0.05)
    }

    func testDailyBucketsGapFilling() {
        let now = makeDate(year: 2026, month: 6, day: 20, hour: 18)
        let records = [
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 6, day: 15, hour: 9),
                provider: .claudeCode,
                model: "claude-sonnet-4-5",
                inputTokens: 100_000,
                outputTokens: 20_000
            ),
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 6, day: 20, hour: 14),
                provider: .claudeCode,
                model: "claude-sonnet-4-5",
                inputTokens: 200_000,
                outputTokens: 50_000
            )
        ]

        let builder = TimeSeriesBuilder(calendar: utcCalendar)
        let buckets = builder.dailyBuckets(for: records, days: 7, endingOn: now)

        XCTAssertEqual(buckets.count, 7)
        XCTAssertEqual(buckets[1].totalTokens, 120_000) // June 15
        XCTAssertEqual(buckets[2].totalTokens, 0)       // June 16 gap filled
        XCTAssertEqual(buckets[6].totalTokens, 250_000) // June 20
    }

    func testHourlyBucketsForCurrentDay() {
        let now = makeDate(year: 2026, month: 6, day: 20, hour: 10)
        let records = [
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 6, day: 20, hour: 8),
                provider: .codex,
                model: "gpt-5-codex",
                inputTokens: 50_000,
                outputTokens: 10_000
            )
        ]

        let builder = TimeSeriesBuilder(calendar: utcCalendar)
        let buckets = builder.hourlyBuckets(for: records, on: now)

        XCTAssertEqual(buckets.count, 11) // 00:00 through 10:00 inclusive
        XCTAssertEqual(buckets[8].totalTokens, 60_000)
        XCTAssertEqual(buckets[9].totalTokens, 0)
    }
}
