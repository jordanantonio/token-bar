import Foundation

/// Parses Claude Code session transcripts stored under `~/.claude/projects/**/*.jsonl`.
///
/// Each assistant entry in a Claude Code transcript contains a `message` object with `model`
/// and `usage` (`input_tokens`, `output_tokens`, `cache_read_input_tokens`, `cache_creation_input_tokens`),
/// alongside top-level `timestamp`, `sessionId`, and `cwd`.
public struct ClaudeCodeLogParser: UsageLogParser, Sendable {
    public let provider: Provider = .claudeCode

    public init() {}

    public func parseFile(at url: URL, startingAtOffset byteOffset: UInt64) throws -> LogParseResult {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        let fileSize = (attributes[.size] as? NSNumber)?.uint64Value ?? 0

        // Reset to 0 if the file was truncated or rotated
        let effectiveOffset = byteOffset <= fileSize ? byteOffset : 0
        if effectiveOffset == fileSize {
            return LogParseResult(records: [], newByteOffset: fileSize, skippedLines: 0)
        }

        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }

        try handle.seek(toOffset: effectiveOffset)
        let chunk = try handle.readToEnd() ?? Data()
        guard !chunk.isEmpty else {
            return LogParseResult(records: [], newByteOffset: effectiveOffset, skippedLines: 0)
        }

        // Only consume through the last newline if the file is actively being written,
        // unless the entire file ends cleanly with a JSON object.
        let consumableData: Data
        let consumedBytes: UInt64
        if let lastNewline = chunk.lastIndex(of: 0x0A) {
            let endIdx = chunk.index(after: lastNewline)
            consumableData = chunk[..<endIdx]
            consumedBytes = UInt64(consumableData.count)
        } else {
            consumableData = chunk
            consumedBytes = UInt64(chunk.count)
        }

        let content = String(decoding: consumableData, as: UTF8.self)
        let (records, skipped) = parseContentWithStats(content, fileURL: url)
        return LogParseResult(
            records: records,
            newByteOffset: effectiveOffset + consumedBytes,
            skippedLines: skipped
        )
    }

    public func parseContent(_ content: String, fileURL: URL? = nil) -> [TokenUsageRecord] {
        parseContentWithStats(content, fileURL: fileURL).records
    }

    internal func parseContentWithStats(_ content: String, fileURL: URL?) -> (records: [TokenUsageRecord], skipped: Int) {
        var records: [TokenUsageRecord] = []
        var skipped = 0
        var seenMessageIds = Set<String>()

        let inferredProjectPath = fileURL.flatMap(Self.inferProjectPath(from:))
        let inferredSessionId = fileURL?.deletingPathExtension().lastPathComponent

        let lines = content.split(whereSeparator: \.isNewline)
        for rawLine in lines {
            let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, trimmed.first == "{" else { continue }
            guard let data = trimmed.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                skipped += 1
                continue
            }

            guard let parsed = parseEntry(
                json,
                fallbackSessionId: inferredSessionId,
                fallbackProjectPath: inferredProjectPath,
                seenMessageIds: &seenMessageIds
            ) else {
                continue
            }
            records.append(parsed)
        }

        return (records, skipped)
    }

    private func parseEntry(
        _ json: [String: Any],
        fallbackSessionId: String?,
        fallbackProjectPath: String?,
        seenMessageIds: inout Set<String>
    ) -> TokenUsageRecord? {
        // Extract message block or top-level usage
        let message = json["message"] as? [String: Any]
        guard let usage = (message?["usage"] as? [String: Any]) ?? (json["usage"] as? [String: Any]) else {
            return nil
        }

        // Deduplicate streaming chunks that share the same message.id + requestId
        if let msgId = message?["id"] as? String, !msgId.isEmpty {
            let stopReason = message?["stop_reason"] as? String
            let dedupKey = "\(msgId):\(stopReason ?? "partial")"
            if seenMessageIds.contains(dedupKey) {
                return nil
            }
            seenMessageIds.insert(dedupKey)
        }

        let inputTokens = Self.intValue(usage["input_tokens"])
        let outputTokens = Self.intValue(usage["output_tokens"])
        let cacheReadTokens = Self.intValue(usage["cache_read_input_tokens"])
        let cacheWriteTokens = Self.intValue(usage["cache_creation_input_tokens"])

        guard inputTokens + outputTokens + cacheReadTokens + cacheWriteTokens > 0 else {
            return nil
        }

        let model = (message?["model"] as? String)
            ?? (json["model"] as? String)
            ?? "claude-sonnet-4-5"

        let timestamp: Date
        if let tsString = json["timestamp"] as? String, let parsed = TimestampParser.parse(tsString) {
            timestamp = parsed
        } else if let tsNumber = json["timestamp"] as? Double {
            timestamp = tsNumber > 1_000_000_000_000
                ? Date(timeIntervalSince1970: tsNumber / 1000.0)
                : Date(timeIntervalSince1970: tsNumber)
        } else {
            timestamp = Date()
        }

        let sessionId = (json["sessionId"] as? String)
            ?? (json["session_id"] as? String)
            ?? fallbackSessionId

        let projectPath = (json["cwd"] as? String)
            ?? (json["projectPath"] as? String)
            ?? fallbackProjectPath

        let recordId = (json["uuid"] as? String)
            ?? (message?["id"] as? String)
            ?? UUID().uuidString

        return TokenUsageRecord(
            id: recordId,
            timestamp: timestamp,
            provider: .claudeCode,
            model: model,
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            cacheReadTokens: cacheReadTokens,
            cacheWriteTokens: cacheWriteTokens,
            sessionId: sessionId,
            projectPath: projectPath
        )
    }

    private static func intValue(_ raw: Any?) -> Int {
        if let intVal = raw as? Int { return intVal }
        if let doubleVal = raw as? Double { return Int(doubleVal) }
        if let numVal = raw as? NSNumber { return numVal.intValue }
        return 0
    }

    /// Claude Code encodes project directories like `-Users-jordan-Projects-token-bar`.
    /// This converts the parent folder name back to a readable path when `cwd` is absent.
    internal static func inferProjectPath(from fileURL: URL) -> String? {
        let folder = fileURL.deletingLastPathComponent().lastPathComponent
        guard !folder.isEmpty, folder != "projects" else { return nil }
        if folder.hasPrefix("-") {
            return "/" + folder.dropFirst().replacingOccurrences(of: "-", with: "/")
        }
        return folder
    }
}
