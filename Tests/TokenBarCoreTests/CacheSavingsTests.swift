import XCTest
@testable import TokenBarCore

final class CacheSavingsTests: XCTestCase {
    func testCacheSavingsAnalyzerComputesNetSavingsAndHitRatio() {
        // Claude Sonnet 4.5: input $3.00/M, cacheRead $0.30/M, cacheWrite $3.75/M
        let records = [
            TokenUsageRecord(
                timestamp: Date(),
                provider: .claudeCode,
                model: "claude-sonnet-4-5",
                inputTokens: 200_000,
                outputTokens: 50_000,
                cacheReadTokens: 1_000_000,
                cacheWriteTokens: 400_000
            )
        ]

        let analyzer = CacheSavingsAnalyzer()
        let report = analyzer.analyze(records: records)

        // Gross savings: 1M * ($3.00 - $0.30) = $2.70
        XCTAssertEqual(report.grossSavingsUSD, Decimal(string: "2.70")!)
        // Write premium: 0.4M * ($3.75 - $3.00) = $0.30
        XCTAssertEqual(report.cacheWritePremiumUSD, Decimal(string: "0.30")!)
        // Net savings: $2.70 - $0.30 = $2.40
        XCTAssertEqual(report.netSavingsUSD, Decimal(string: "2.40")!)
        // Hit ratio: 1,000,000 / 1,600,000 = 0.625
        XCTAssertEqual(report.cacheHitRatio, 0.625, accuracy: 0.0001)
        XCTAssertGreaterThan(report.effectiveDiscountRate, 0.49)
    }

    func testEmptyRecordsReturnEmptyReport() {
        let report = CacheSavingsAnalyzer().analyze(records: [])
        XCTAssertEqual(report, .empty)
    }
}
