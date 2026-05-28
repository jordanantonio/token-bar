import XCTest
@testable import TokenBarCore

final class ClaudeCodeLogParserTests: XCTestCase {
    func testParsesClaudeCodeJSONLTranscript() {
        let jsonl = """
        {"type":"user","uuid":"u1","timestamp":"2026-06-01T14:00:00.000Z","sessionId":"sess-101","cwd":"/Users/jordan/Projects/token-bar","message":{"role":"user","content":"Hello"}}
        {"type":"assistant","uuid":"a1","timestamp":"2026-06-01T14:00:05.120Z","sessionId":"sess-101","cwd":"/Users/jordan/Projects/token-bar","message":{"id":"msg_01","model":"claude-sonnet-4-5-20250929","stop_reason":"end_turn","usage":{"input_tokens":1200,"output_tokens":450,"cache_read_input_tokens":8000,"cache_creation_input_tokens":500}}}
        {"type":"assistant","uuid":"a1-dup","timestamp":"2026-06-01T14:00:05.120Z","sessionId":"sess-101","cwd":"/Users/jordan/Projects/token-bar","message":{"id":"msg_01","model":"claude-sonnet-4-5-20250929","stop_reason":"end_turn","usage":{"input_tokens":1200,"output_tokens":450,"cache_read_input_tokens":8000,"cache_creation_input_tokens":500}}}
        not-valid-json
        {"type":"assistant","uuid":"a2","timestamp":"2026-06-01T14:01:10.000Z","sessionId":"sess-101","cwd":"/Users/jordan/Projects/token-bar","message":{"id":"msg_02","model":"claude-opus-4-5","stop_reason":"end_turn","usage":{"input_tokens":300,"output_tokens":900,"cache_read_input_tokens":2000,"cache_creation_input_tokens":0}}}
        """

        let parser = ClaudeCodeLogParser()
        let records = parser.parseContent(jsonl)

        XCTAssertEqual(records.count, 2)
        XCTAssertEqual(records[0].provider, .claudeCode)
        XCTAssertEqual(records[0].model, "claude-sonnet-4-5-20250929")
        XCTAssertEqual(records[0].inputTokens, 1200)
        XCTAssertEqual(records[0].outputTokens, 450)
        XCTAssertEqual(records[0].cacheReadTokens, 8000)
        XCTAssertEqual(records[0].cacheWriteTokens, 500)
        XCTAssertEqual(records[0].sessionId, "sess-101")
        XCTAssertEqual(records[0].projectPath, "/Users/jordan/Projects/token-bar")
        XCTAssertEqual(records[0].projectName, "token-bar")

        XCTAssertEqual(records[1].model, "claude-opus-4-5")
        XCTAssertEqual(records[1].outputTokens, 900)
    }

    func testIncrementalByteOffsetParsing() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let fileURL = tempDir.appendingPathComponent("session-abc.jsonl")
        let line1 = #"{"type":"assistant","uuid":"a1","timestamp":"2026-06-02T10:00:00Z","sessionId":"abc","message":{"id":"m1","model":"claude-sonnet-4-5","stop_reason":"end_turn","usage":{"input_tokens":100,"output_tokens":50}}}"# + "\n"
        try line1.write(to: fileURL, atomically: true, encoding: .utf8)

        let parser = ClaudeCodeLogParser()
        let firstPass = try parser.parseFile(at: fileURL, startingAtOffset: 0)
        XCTAssertEqual(firstPass.records.count, 1)
        XCTAssertGreaterThan(firstPass.newByteOffset, 0)

        // Second pass with same offset yields 0 new records
        let idlePass = try parser.parseFile(at: fileURL, startingAtOffset: firstPass.newByteOffset)
        XCTAssertTrue(idlePass.records.isEmpty)
        XCTAssertEqual(idlePass.newByteOffset, firstPass.newByteOffset)

        // Append a second line and parse from saved offset
        let line2 = #"{"type":"assistant","uuid":"a2","timestamp":"2026-06-02T10:05:00Z","sessionId":"abc","message":{"id":"m2","model":"claude-haiku-4-5","stop_reason":"end_turn","usage":{"input_tokens":200,"output_tokens":80}}}"# + "\n"
        let handle = try FileHandle(forWritingTo: fileURL)
        try handle.seekToEnd()
        handle.write(Data(line2.utf8))
        try handle.close()

        let secondPass = try parser.parseFile(at: fileURL, startingAtOffset: firstPass.newByteOffset)
        XCTAssertEqual(secondPass.records.count, 1)
        XCTAssertEqual(secondPass.records[0].model, "claude-haiku-4-5")
        XCTAssertEqual(secondPass.records[0].inputTokens, 200)
        XCTAssertGreaterThan(secondPass.newByteOffset, firstPass.newByteOffset)
    }

    func testInfersProjectPathFromEncodedFolderName() {
        let url = URL(fileURLWithPath: "/Users/jordan/.claude/projects/-Users-jordan-Projects-my-app/sess.jsonl")
        let line = #"{"type":"assistant","uuid":"a1","timestamp":"2026-06-02T10:00:00Z","message":{"id":"m1","model":"claude-sonnet-4-5","usage":{"input_tokens":10,"output_tokens":20}}}"#
        let records = ClaudeCodeLogParser().parseContent(line, fileURL: url)
        XCTAssertEqual(records.count, 1)
        XCTAssertEqual(records[0].projectPath, "/Users/jordan/Projects/my/app")
    }
}
