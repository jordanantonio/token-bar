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

    func testFuzzyModelMatching() {
        let engine = PricingEngine()

        XCTAssertEqual(engine.pricing(for: "claude-sonnet-4-5-20250929")?.modelId, "claude-sonnet-4-5")
        XCTAssertEqual(engine.pricing(for: "anthropic/claude-opus-4-1-20250805")?.modelId, "claude-opus-4-1")
        XCTAssertEqual(engine.pricing(for: "openai/gpt-4o-2024-11-20")?.modelId, "gpt-4o")
        XCTAssertEqual(engine.pricing(for: "gpt-5.1-codex")?.modelId, "gpt-5-codex")
        XCTAssertEqual(engine.pricing(for: "gemini-2.5-flash-preview-05-20")?.modelId, "gemini-2.5-flash")
        XCTAssertEqual(engine.pricing(for: "custom-claude-haiku-experimental")?.modelId, "claude-haiku-4-5")
        XCTAssertNil(engine.pricing(for: "totally-unknown-model-xyz"))
    }

    func testCustomOverrideTakesPrecedence() {
        let custom = ModelPricing(
            modelId: "claude-sonnet-4-5",
            displayName: "Enterprise Sonnet",
            provider: .claudeCode,
            inputPerMillion: Decimal(string: "1.50")!,
            outputPerMillion: Decimal(string: "7.50")!
        )
        let engine = PricingEngine(customOverrides: ["claude-sonnet-4-5": custom])

        let resolved = engine.pricing(for: "claude-sonnet-4-5")
        XCTAssertEqual(resolved?.displayName, "Enterprise Sonnet")
        XCTAssertEqual(resolved?.inputPerMillion, Decimal(string: "1.50")!)
    }

    func testCacheSavingsCalculation() {
        let engine = PricingEngine()
        let record = TokenUsageRecord(
            timestamp: Date(),
            provider: .claudeCode,
            model: "claude-sonnet-4-5",
            inputTokens: 100_000,
            outputTokens: 20_000,
            cacheReadTokens: 1_000_000,
            cacheWriteTokens: 0
        )

        // Sonnet input is $3.00/M, cache read is $0.30/M -> $2.70 saved per 1M cache read tokens
        XCTAssertEqual(engine.cacheSavings(for: record), Decimal(string: "2.70")!)
    }
}
