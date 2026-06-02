import XCTest
@testable import TokenBarCore

final class ManualUsageImporterTests: XCTestCase {
    private func sampleRecords() -> [TokenUsageRecord] {
        let baseDate = Date(timeIntervalSince1970: 1_780_000_000)
        return [
            TokenUsageRecord(
                id: "rec-1",
                timestamp: baseDate,
                provider: .anthropicAPI,
                model: "claude-sonnet-4-5",
                inputTokens: 12_000,
                outputTokens: 3_400,
                cacheReadTokens: 40_000,
                cacheWriteTokens: 2_000,
                sessionId: "s1",
                projectPath: "/Users/jordan/Projects/token-bar"
            ),
            TokenUsageRecord(
                id: "rec-2",
                timestamp: baseDate.addingTimeInterval(300),
                provider: .openAIAPI,
                model: "gpt-4o",
                inputTokens: 5_000,
                outputTokens: 1_200,
                cacheReadTokens: 0,
                cacheWriteTokens: 0,
                sessionId: "s2",
                projectPath: "/Users/jordan/Projects/client, \"v2\""
            )
        ]
    }

    func testJSONRoundTrip() throws {
        let importer = ManualUsageImporter()
        let original = sampleRecords()

        let data = try importer.exportJSON(records: original)
        let decoded = try importer.importJSON(from: data)

        XCTAssertEqual(decoded.count, original.count)
        XCTAssertEqual(decoded[0].id, original[0].id)
        XCTAssertEqual(decoded[0].model, original[0].model)
        XCTAssertEqual(decoded[1].projectPath, original[1].projectPath)
    }

    func testCSVRoundTripWithEscapedFields() throws {
        let importer = ManualUsageImporter()
        let original = sampleRecords()

        let csv = importer.exportCSV(records: original)
        let decoded = try importer.importCSV(from: csv)

        XCTAssertEqual(decoded.count, 2)
        XCTAssertEqual(decoded[0].provider, .anthropicAPI)
        XCTAssertEqual(decoded[0].cacheReadTokens, 40_000)
        XCTAssertEqual(decoded[1].provider, .openAIAPI)
        XCTAssertEqual(decoded[1].projectPath, "/Users/jordan/Projects/client, \"v2\"")
    }

    func testCSVThrowsOnMissingRequiredColumns() {
        let badCSV = "timestamp,model\n2026-06-01T00:00:00Z,gpt-4o\n"
        let importer = ManualUsageImporter()

        XCTAssertThrowsError(try importer.importCSV(from: badCSV)) { error in
            XCTAssertEqual(
                error as? ManualUsageImportError,
                .missingRequiredColumns(["input_tokens", "output_tokens"])
            )
        }
    }
}
