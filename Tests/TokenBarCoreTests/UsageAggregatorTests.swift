import XCTest
@testable import TokenBarCore

final class UsageAggregatorTests: XCTestCase {
    private var utcCalendar: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        return cal
    }

    private func makeDate(year: Int, month: Int, day: Int, hour: Int) -> Date {
        let comps = DateComponents(
            calendar: utcCalendar,
            timeZone: TimeZone(secondsFromGMT: 0),
            year: year,
            month: month,
            day: day,
            hour: hour
        )
        return comps.date!
    }

    func testTimeRangeRollups() {
        let now = makeDate(year: 2026, month: 6, day: 20, hour: 15)
        let records = [
            // Today
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 6, day: 20, hour: 10),
                provider: .claudeCode,
                model: "claude-sonnet-4-5",
                inputTokens: 100_000,
                outputTokens: 50_000,
                sessionId: "s-today",
                projectPath: "/Users/jordan/Projects/token-bar"
            ),
            // 3 days ago (within 7D)
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 6, day: 17, hour: 12),
                provider: .codex,
                model: "gpt-5-codex",
                inputTokens: 200_000,
                outputTokens: 40_000,
                sessionId: "s-week",
                projectPath: "/Users/jordan/Projects/api"
            ),
            // 20 days ago (within 30D)
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 5, day: 31, hour: 9),
                provider: .openAIAPI,
                model: "gpt-4o",
                inputTokens: 300_000,
                outputTokens: 10_000,
                sessionId: "s-month",
                projectPath: "/Users/jordan/Projects/api"
            ),
            // 45 days ago (All-time only)
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 5, day: 6, hour: 8),
                provider: .gemini,
                model: "gemini-2.5-flash",
                inputTokens: 500_000,
                outputTokens: 100_000,
                sessionId: "s-old",
                projectPath: "/Users/jordan/Projects/legacy"
            )
        ]

        let aggregator = UsageAggregator(calendar: utcCalendar)

        let today = aggregator.summarize(records: records, for: .today, referenceDate: now)
        XCTAssertEqual(today.eventCount, 1)
        XCTAssertEqual(today.totalTokens, 150_000)

        let week = aggregator.summarize(records: records, for: .last7Days, referenceDate: now)
        XCTAssertEqual(week.eventCount, 2)
        XCTAssertEqual(week.sessionCount, 2)

        let month = aggregator.summarize(records: records, for: .last30Days, referenceDate: now)
        XCTAssertEqual(month.eventCount, 3)

        let all = aggregator.summarize(records: records, for: .allTime, referenceDate: now)
        XCTAssertEqual(all.eventCount, 4)
        XCTAssertEqual(all.sessionCount, 4)
    }

    func testProviderModelAndProjectBreakdowns() {
        let now = makeDate(year: 2026, month: 6, day: 20, hour: 15)
        let records = [
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 6, day: 20, hour: 9),
                provider: .claudeCode,
                model: "claude-opus-4-5",
                inputTokens: 1_000_000,
                outputTokens: 200_000,
                sessionId: "s1",
                projectPath: "/Users/jordan/Projects/token-bar"
            ),
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 6, day: 20, hour: 11),
                provider: .codex,
                model: "gpt-5-codex",
                inputTokens: 500_000,
                outputTokens: 100_000,
                sessionId: "s2",
                projectPath: "/Users/jordan/Projects/cli-tool"
            )
        ]

        let aggregator = UsageAggregator(calendar: utcCalendar)

        let providers = aggregator.providerBreakdown(records: records, for: .today, referenceDate: now)
        XCTAssertEqual(providers.count, 2)
        XCTAssertEqual(providers[0].provider, .claudeCode)
        XCTAssertGreaterThan(providers[0].costShare, 0.5)

        let models = aggregator.modelBreakdown(records: records, for: .today, referenceDate: now)
        XCTAssertEqual(models.count, 2)
        XCTAssertEqual(models[0].model, "Claude Opus 4.5")

        let projects = aggregator.projectBreakdown(records: records, for: .today, referenceDate: now)
        XCTAssertEqual(projects.count, 2)
        XCTAssertEqual(projects[0].projectName, "token-bar")
        XCTAssertEqual(projects[0].topModel, "Claude Opus 4.5")
    }

    func testSessionBreakdownGroupsAndSortsByLatestActivity() {
        let now = makeDate(year: 2026, month: 6, day: 20, hour: 15)
        let records = [
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 6, day: 20, hour: 9),
                provider: .claudeCode,
                model: "claude-sonnet-4-5",
                inputTokens: 10_000,
                outputTokens: 2_000,
                sessionId: "sess-a",
                projectPath: "/Users/jordan/Projects/token-bar"
            ),
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 6, day: 20, hour: 10),
                provider: .claudeCode,
                model: "claude-sonnet-4-5",
                inputTokens: 15_000,
                outputTokens: 3_000,
                sessionId: "sess-a",
                projectPath: "/Users/jordan/Projects/token-bar"
            ),
            TokenUsageRecord(
                timestamp: makeDate(year: 2026, month: 6, day: 20, hour: 14),
                provider: .codex,
                model: "gpt-5-codex",
                inputTokens: 8_000,
                outputTokens: 1_500,
                sessionId: "sess-b",
                projectPath: "/Users/jordan/Projects/cli-tool"
            )
        ]

        let aggregator = UsageAggregator(calendar: utcCalendar)
        let sessions = aggregator.sessionBreakdown(records: records, for: .today, referenceDate: now)

        XCTAssertEqual(sessions.count, 2)
        XCTAssertEqual(sessions[0].sessionId, "sess-b") // Most recent
        XCTAssertEqual(sessions[1].sessionId, "sess-a")
        XCTAssertEqual(sessions[1].eventCount, 2)
        XCTAssertEqual(sessions[1].totalTokens, 30_000)
        XCTAssertEqual(sessions[1].durationSeconds, 3600)
    }
}
