import XCTest
@testable import TokenBarCore

final class PricingTests: XCTestCase {
    func testExactDecimalCostBreakdown() {
        let sonnet = ModelPricing(
            modelId: "claude-sonnet-4-5",
            displayName: "Claude Sonnet 4.5",
            provider: .claudeCode,
            inputPerMillion: Decimal(string: "3.00")!,
            outputPerMillion: Decimal(string: "15.00")!,
            cacheReadPerMillion: Decimal(string: "0.30")!,
            cacheWritePerMillion: Decimal(string: "3.75")!
        )

        let breakdown = sonnet.costBreakdown(
            inputTokens: 500_000,
            outputTokens: 100_000,
            cacheReadTokens: 1_000_000,
            cacheWriteTokens: 200_000
        )

        XCTAssertEqual(breakdown.inputCost, Decimal(string: "1.50")!)
        XCTAssertEqual(breakdown.outputCost, Decimal(string: "1.50")!)
        XCTAssertEqual(breakdown.cacheReadCost, Decimal(string: "0.30")!)
        XCTAssertEqual(breakdown.cacheWriteCost, Decimal(string: "0.75")!)
        XCTAssertEqual(breakdown.totalCost, Decimal(string: "4.05")!)
    }

    func testZeroAndNegativeTokensClamped() {
        let model = PricingCatalog.builtInModels.first { $0.modelId == "gpt-4o" }!
        let breakdown = model.costBreakdown(inputTokens: -100, outputTokens: 0, cacheReadTokens: -50)
        XCTAssertEqual(breakdown.totalCost, 0)
    }

    func testBuiltInCatalogCoversCoreProviders() {
        let providers = Set(PricingCatalog.builtInModels.map(\.provider))
        XCTAssertTrue(providers.contains(.claudeCode))
        XCTAssertTrue(providers.contains(.codex))
        XCTAssertTrue(providers.contains(.openAIAPI))
        XCTAssertTrue(providers.contains(.gemini))
    }
}
