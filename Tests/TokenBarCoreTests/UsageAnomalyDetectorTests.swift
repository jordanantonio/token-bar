import XCTest
@testable import TokenBarCore

final class UsageAnomalyDetectorTests: XCTestCase {
    private func makeBuckets(costs: [Decimal]) -> [DailyUsageBucket] {
        let base = Date(timeIntervalSince1970: 1_780_000_000)
        return costs.enumerated().map { idx, cost in
            DailyUsageBucket(
                date: base.addingTimeInterval(Double(idx) * 86400),
                inputTokens: 100_000,
                outputTokens: 20_000,
                cost: cost,
                eventCount: 5
            )
        }
    }

    func testDetectsSpendSpikeAboveThreshold() {
        let buckets = makeBuckets(costs: [4, 5, 6, 5, 14])
        let detector = UsageAnomalyDetector(multiplierThreshold: 2.0, minimumDailyCostUSD: 5)

        let anomaly = detector.detectSpike(in: buckets)
        XCTAssertNotNil(anomaly)
        XCTAssertEqual(anomaly?.currentDailyCost, Decimal(14))
        XCTAssertEqual(anomaly?.baselineDailyAverage, Decimal(5))
        XCTAssertEqual(anomaly?.multiplier ?? 0, 2.8, accuracy: 0.01)
    }

    func testIgnoresNormalSpend() {
        let buckets = makeBuckets(costs: [5, 6, 4, 5, 7])
        let detector = UsageAnomalyDetector()
        XCTAssertNil(detector.detectSpike(in: buckets))
    }

    func testRespectsMinimumDollarFloor() {
        // 3x spike ($3 vs $1) should be ignored when minimumDailyCostUSD is $5
        let buckets = makeBuckets(costs: [1, 1, 1, 3])
        let detector = UsageAnomalyDetector(multiplierThreshold: 2.0, minimumDailyCostUSD: 5)
        XCTAssertNil(detector.detectSpike(in: buckets))
    }
}
