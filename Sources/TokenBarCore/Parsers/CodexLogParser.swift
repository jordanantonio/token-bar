import Foundation

/// Parses OpenAI Codex CLI session logs stored under `~/.codex/sessions/**/*.jsonl`.
///
/// Codex session logs emit `session_meta`, `turn_context`, and `event_msg` entries.
/// Token usage appears in `event_msg` entries with `payload.type == "token_count"`,
/// exposing `last_token_usage` (`input_tokens`, `cached_input_tokens`, `output_tokens`,
/// `reasoning_output_tokens`) or top-level `usage` blocks.
public struct CodexLogParser: UsageLogParser, Sendable {
    public let provider: Provider = .codex

    public init() {}

    public func parseFile(at url: URL, startingAtOffset byteOffset: UInt64) throws -> LogParseResult {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        let fileSize = (attributes[.size] as? NSNumber)?.uint64Value ?? 0

        let effectiveOffset = byteOffset <= fileSize ? byteOffset : 0
        if effectiveOffset == fileSize {
            return LogParseResult(records: [], newByteOffset: fileSize, skippedLines: 0)
        }

        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }

        // If resuming mid-file, peek the first line for session_meta context (cwd, sessionId, model)
        var initialSessionId: String?
        var initialProjectPath: String?
        var initialModel: String?
        if effectiveOffset > 0 {
            try handle.seek(toOffset: 0)
            let headerData = try handle.read(upToCount: min(Int(effectiveOffset), 8192)) ?? Data()
            if let headerStr = String(data: headerData, encoding: .utf8),
               let firstLine = headerStr.split(whereSeparator: \.isNewline).first,
               let lineData = firstLine.data(using: .utf8),
               let json = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any],
               (json["type"] as? String) == "session_meta",
               let payload = json["payload"] as? [String: Any] {
                initialSessionId = payload["id"] as? String
                initialProjectPath = payload["cwd"] as? String
                initialModel = payload["model"] as? String
            }
        }

        try handle.seek(toOffset: effectiveOffset)
        let chunk = try handle.readToEnd() ?? Data()
        guard !chunk.isEmpty else {
            return LogParseResult(records: [], newByteOffset: effectiveOffset, skippedLines: 0)
        }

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
        let (records, skipped) = parseContentWithStats(
            content,
            fileURL: url,
            initialModel: initialModel,
            initialSessionId: initialSessionId,
            initialProjectPath: initialProjectPath
        )
        return LogParseResult(
            records: records,
            newByteOffset: effectiveOffset + consumedBytes,
            skippedLines: skipped
        )
    }

    public func parseContent(_ content: String, fileURL: URL? = nil) -> [TokenUsageRecord] {
        parseContentWithStats(content, fileURL: fileURL).records
    }

    internal func parseContentWithStats(
        _ content: String,
        fileURL: URL?,
        initialModel: String? = nil,
        initialSessionId: String? = nil,
        initialProjectPath: String? = nil
    ) -> (records: [TokenUsageRecord], skipped: Int) {
        var records: [TokenUsageRecord] = []
        var skipped = 0

        var activeModel = initialModel ?? "gpt-5-codex"
        var activeSessionId = initialSessionId ?? fileURL?.deletingPathExtension().lastPathComponent
        var activeProjectPath: String? = initialProjectPath

        let lines = content.split(whereSeparator: \.isNewline)
        for (lineIdx, rawLine) in lines.enumerated() {
            let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, trimmed.first == "{" else { continue }
            guard let data = trimmed.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                skipped += 1
                continue
            }

            let entryType = json["type"] as? String
            let payload = json["payload"] as? [String: Any]

            // Capture session metadata
            if entryType == "session_meta", let payload {
                if let id = payload["id"] as? String, !id.isEmpty {
                    activeSessionId = id
                }
                if let cwd = payload["cwd"] as? String, !cwd.isEmpty {
                    activeProjectPath = cwd
                }
                if let model = payload["model"] as? String, !model.isEmpty {
                    activeModel = model
                }
                continue
            }

            // Capture turn context model/cwd updates
            if entryType == "turn_context", let payload {
                if let model = payload["model"] as? String, !model.isEmpty {
                    activeModel = model
                }
                if let cwd = payload["cwd"] as? String, !cwd.isEmpty {
                    activeProjectPath = cwd
                }
                continue
            }

            // Extract token_count events
            if let usageDict = extractUsageDict(json: json, payload: payload) {
                let rawInput = Self.intValue(usageDict["input_tokens"] ?? usageDict["prompt_tokens"])
                let cachedInput = Self.intValue(usageDict["cached_input_tokens"] ?? usageDict["cache_read_input_tokens"])
                let outputTokens = Self.intValue(usageDict["output_tokens"] ?? usageDict["completion_tokens"])
                let reasoningTokens = Self.intValue(usageDict["reasoning_output_tokens"])

                // Codex reports cached_input_tokens as a subset of input_tokens in some versions
                let nonCachedInput = max(0, rawInput - cachedInput)
                let totalOutput = outputTokens + reasoningTokens

                guard nonCachedInput + cachedInput + totalOutput > 0 else { continue }

                let model = (payload?["model"] as? String)
                    ?? (json["model"] as? String)
                    ?? activeModel

                let timestamp: Date
                if let tsString = json["timestamp"] as? String, let parsed = TimestampParser.parse(tsString) {
                    timestamp = parsed
                } else {
                    timestamp = Date()
                }

                let recordId = (json["id"] as? String)
                    ?? "\(activeSessionId ?? "codex")-line-\(lineIdx)"

                records.append(
                    TokenUsageRecord(
                        id: recordId,
                        timestamp: timestamp,
                        provider: .codex,
                        model: model,
                        inputTokens: nonCachedInput,
                        outputTokens: totalOutput,
                        cacheReadTokens: cachedInput,
                        cacheWriteTokens: 0,
                        sessionId: activeSessionId,
                        projectPath: (json["cwd"] as? String) ?? activeProjectPath
                    )
                )
            }
        }

        return (records, skipped)
    }

    private func extractUsageDict(json: [String: Any], payload: [String: Any]?) -> [String: Any]? {
        // Format A: { "type": "event_msg", "payload": { "type": "token_count", "info": { "last_token_usage": { ... } } } }
        if let payload, (payload["type"] as? String) == "token_count" {
            if let info = payload["info"] as? [String: Any] {
                if let last = info["last_token_usage"] as? [String: Any] {
                    return last
                }
                if let total = info["total_token_usage"] as? [String: Any] {
                    return total
                }
            }
            if let usage = payload["usage"] as? [String: Any] {
                return usage
            }
        }

        // Format B: { "type": "token_count", "usage": { ... } } or direct top-level "usage"
        if let usage = json["usage"] as? [String: Any] {
            return usage
        }

        return nil
    }

    private static func intValue(_ raw: Any?) -> Int {
        if let intVal = raw as? Int { return intVal }
        if let doubleVal = raw as? Double { return Int(doubleVal) }
        if let numVal = raw as? NSNumber { return numVal.intValue }
        return 0
    }
}
