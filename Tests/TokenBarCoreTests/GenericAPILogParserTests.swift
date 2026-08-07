import XCTest
@testable import TokenBarCore

final class GenericAPILogParserTests: XCTestCase {
    func testParsesOpenAIAnthropicAndGeminiLogs() {
        let jsonl = """
        {"id":"oai-1","created":1780000000,"model":"gpt-4o","usage":{"prompt_tokens":2000,"completion_tokens":500,"prompt_tokens_details":{"cached_tokens":1200}}}
        {"id":"ant-1","timestamp":"2026-06-10T12:00:00Z","model":"claude-3-7-sonnet","usage":{"input_tokens":800,"output_tokens":300,"cache_read_input_tokens":4000,"cache_creation_input_tokens":250}}
        {"id":"gem-1","timestamp":"2026-06-10T12:05:00Z","modelVersion":"gemini-2.5-pro","usageMetadata":{"promptTokenCount":3000,"candidatesTokenCount":700,"cachedContentTokenCount":1000}}
        """

        let parser = GenericAPILogParser()
        let records = parser.parseContent(jsonl)

        XCTAssertEqual(records.count, 3)

        // OpenAI
        XCTAssertEqual(records[0].provider, .openAIAPI)
        XCTAssertEqual(records[0].inputTokens, 800) // 2000 - 1200 cached
        XCTAssertEqual(records[0].cacheReadTokens, 1200)
        XCTAssertEqual(records[0].outputTokens, 500)

        // Anthropic
        XCTAssertEqual(records[1].provider, .anthropicAPI)
        XCTAssertEqual(records[1].inputTokens, 800)
        XCTAssertEqual(records[1].cacheReadTokens, 4000)
        XCTAssertEqual(records[1].cacheWriteTokens, 250)

        // Gemini
        XCTAssertEqual(records[2].provider, .gemini)
        XCTAssertEqual(records[2].inputTokens, 2000) // 3000 - 1000 cached
        XCTAssertEqual(records[2].cacheReadTokens, 1000)
        XCTAssertEqual(records[2].outputTokens, 700)
    }
}
