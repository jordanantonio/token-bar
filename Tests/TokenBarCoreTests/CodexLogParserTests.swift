import XCTest
@testable import TokenBarCore

final class CodexLogParserTests: XCTestCase {
    func testParsesCodexSessionEvents() {
        let jsonl = """
        {"timestamp":"2026-06-03T09:00:00Z","type":"session_meta","payload":{"id":"codex-sess-7","cwd":"/Users/jordan/Projects/api-gateway","model":"gpt-5-codex"}}
        {"timestamp":"2026-06-03T09:00:12Z","type":"turn_context","payload":{"model":"gpt-5.1-codex","cwd":"/Users/jordan/Projects/api-gateway"}}
        {"timestamp":"2026-06-03T09:00:15Z","type":"event_msg","payload":{"type":"token_count","info":{"last_token_usage":{"input_tokens":5000,"cached_input_tokens":3500,"output_tokens":600,"reasoning_output_tokens":200}}}}
        {"timestamp":"2026-06-03T09:01:00Z","type":"event_msg","payload":{"type":"agent_message","message":"Done"}}
        """

        let parser = CodexLogParser()
        let records = parser.parseContent(jsonl)

        XCTAssertEqual(records.count, 1)
        let record = records[0]
        XCTAssertEqual(record.provider, .codex)
        XCTAssertEqual(record.model, "gpt-5.1-codex")
        XCTAssertEqual(record.sessionId, "codex-sess-7")
        XCTAssertEqual(record.projectPath, "/Users/jordan/Projects/api-gateway")
        XCTAssertEqual(record.inputTokens, 1500) // 5000 - 3500 cached
        XCTAssertEqual(record.cacheReadTokens, 3500)
        XCTAssertEqual(record.outputTokens, 800) // 600 + 200 reasoning
    }

    func testIncrementalParsingPreservesSessionMetaHeader() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("rollout-1.jsonl")
        let initial = """
        {"timestamp":"2026-06-03T10:00:00Z","type":"session_meta","payload":{"id":"cdx-99","cwd":"/Users/jordan/Projects/compiler","model":"gpt-5-codex"}}
        {"timestamp":"2026-06-03T10:00:10Z","type":"event_msg","payload":{"type":"token_count","info":{"last_token_usage":{"input_tokens":1000,"cached_input_tokens":0,"output_tokens":250}}}}
        """ + "\n"
        try initial.write(to: fileURL, atomically: true, encoding: .utf8)

        let parser = CodexLogParser()
        let first = try parser.parseFile(at: fileURL, startingAtOffset: 0)
        XCTAssertEqual(first.records.count, 1)
        XCTAssertEqual(first.records[0].sessionId, "cdx-99")
        XCTAssertEqual(first.records[0].projectPath, "/Users/jordan/Projects/compiler")

        let appended = #"{"timestamp":"2026-06-03T10:02:00Z","type":"event_msg","payload":{"type":"token_count","info":{"last_token_usage":{"input_tokens":2000,"cached_input_tokens":500,"output_tokens":400}}}}"# + "\n"
        let handle = try FileHandle(forWritingTo: fileURL)
        try handle.seekToEnd()
        handle.write(Data(appended.utf8))
        try handle.close()

        let second = try parser.parseFile(at: fileURL, startingAtOffset: first.newByteOffset)
        XCTAssertEqual(second.records.count, 1)
        XCTAssertEqual(second.records[0].sessionId, "cdx-99")
        XCTAssertEqual(second.records[0].projectPath, "/Users/jordan/Projects/compiler")
        XCTAssertEqual(second.records[0].inputTokens, 1500)
        XCTAssertEqual(second.records[0].cacheReadTokens, 500)
    }
}
