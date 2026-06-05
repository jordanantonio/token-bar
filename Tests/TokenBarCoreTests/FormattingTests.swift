import XCTest
@testable import TokenBarCore

final class FormattingTests: XCTestCase {
    func testFormatTokensCompactNotation() {
        XCTAssertEqual(UsageFormatters.formatTokens(0), "0")
        XCTAssertEqual(UsageFormatters.formatTokens(850), "850")
        XCTAssertEqual(UsageFormatters.formatTokens(1_200), "1.2K")
        XCTAssertEqual(UsageFormatters.formatTokens(320_000), "320K")
        XCTAssertEqual(UsageFormatters.formatTokens(1_400_000), "1.4M")
        XCTAssertEqual(UsageFormatters.formatTokens(2_000_000), "2M")
        XCTAssertEqual(UsageFormatters.formatTokens(1_500_000_000), "1.5B")
    }

    func testFormatCostUSD() {
        XCTAssertEqual(UsageFormatters.formatCost(0), "$0.00")
        XCTAssertEqual(UsageFormatters.formatCost(Decimal(string: "0.0042")!), "$0.0042")
        XCTAssertEqual(UsageFormatters.formatCost(Decimal(string: "4.82")!), "$4.82")
        XCTAssertEqual(UsageFormatters.formatCost(Decimal(string: "125.5")!), "$125.50")
    }

    func testMenuBarTitleStyles() {
        let cost = Decimal(string: "4.82")!
        let tokens = 1_200_000

        XCTAssertEqual(
            UsageFormatters.formatMenuBarTitle(cost: cost, tokens: tokens, style: .costAndTokens),
            "$4.82 · 1.2M"
        )
        XCTAssertEqual(
            UsageFormatters.formatMenuBarTitle(cost: cost, tokens: tokens, style: .costOnly),
            "$4.82"
        )
        XCTAssertEqual(
            UsageFormatters.formatMenuBarTitle(cost: cost, tokens: tokens, style: .tokensOnly),
            "1.2M"
        )
        XCTAssertEqual(
            UsageFormatters.formatMenuBarTitle(cost: cost, tokens: tokens, style: .iconOnly),
            ""
        )
    }
}
