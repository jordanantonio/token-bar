import Foundation

/// Parses generic API response JSONL logs from Anthropic, OpenAI, and Google Gemini SDKs.
///
/// Automatically detects usage schemas:
/// - Anthropic: `usage.input_tokens`, `usage.output_tokens`, `usage.cache_read_input_tokens`
/// - OpenAI: `usage.prompt_tokens`, `usage.completion_tokens`, `usage.prompt_tokens_details.cached_tokens`
/// - Gemini: `usageMetadata.promptTokenCount`, `usageMetadata.candidatesTokenCount`, `usageMetadata.cachedContentTokenCount`
public struct GenericAPILogParser: UsageLogParser, Sendable {
    public let provider: Provider

    public init(provider: Provider = .openAIAPI) {
        self.provider = provider
    }

    public func parseFile(at url: URL, startingAtOffset byteOffset: UInt64) throws -> LogParseResult {
        let attributes = try FileManager.default.attributesOfItem(atPath: url.path)
        let fileSize = (attributes[.size] as? NSNumber)?.uint64Value ?? 0
        let effectiveOffset = byteOffset <= fileSize ? byteOffset : 0
        if effectiveOffset == fileSize {
            return LogParseResult(records: [], newByteOffset: fileSize, skippedLines: 0)
        }

        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }

        try handle.seek(toOffset: effectiveOffset)
        let chunk = try handle.readToEnd() ?? Data()
        let content = String(decoding: chunk, as: UTF8.self)
        let (records, skipped) = parseContentWithStats(content)

        return LogParseResult(
            records: records,
            newByteOffset: effectiveOffset + UInt64(chunk.count),
            skippedLines: skipped
        )
    }

    public func parseContent(_ content: String, fileURL: URL? = nil) -> [TokenUsageRecord] {
        parseContentWithStats(content).records
    }

    private func parseContentWithStats(_ content: String) -> (records: [TokenUsageRecord], skipped: Int) {
        var records: [TokenUsageRecord] = []
        var skipped = 0

        for rawLine in content.split(whereSeparator: \.isNewline) {
            let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, trimmed.first == "{" else { continue }
            guard let data = trimmed.data(using: .utf8),
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                skipped += 1
                continue
            }

            if let record = parseJSONEntry(json) {
                records.append(record)
            }
        }

        return (records, skipped)
    }

    private func parseJSONEntry(_ json: [String: Any]) -> TokenUsageRecord? {
        let model = (json["model"] as? String)
            ?? (json["modelVersion"] as? String)
            ?? "gpt-4o"

        let resolvedProvider: Provider
        if let rawProvider = json["provider"] as? String, let parsed = Provider(rawValue: rawProvider) {
            resolvedProvider = parsed
        } else {
            resolvedProvider = Provider.infer(fromModel: model)
        }

        let timestamp: Date
        if let tsStr = json["timestamp"] as? String, let parsed = TimestampParser.parse(tsStr) {
            timestamp = parsed
        } else if let created = json["created"] as? Double {
            timestamp = Date(timeIntervalSince1970: created)
        } else {
            timestamp = Date()
        }

        var inputTokens = 0
        var outputTokens = 0
        var cacheReadTokens = 0
        var cacheWriteTokens = 0

        if let usageMeta = json["usageMetadata"] as? [String: Any] {
            // Gemini schema
            let promptTotal = Self.intValue(usageMeta["promptTokenCount"])
            cacheReadTokens = Self.intValue(usageMeta["cachedContentTokenCount"])
            inputTokens = max(0, promptTotal - cacheReadTokens)
            outputTokens = Self.intValue(usageMeta["candidatesTokenCount"])
        } else if let usage = json["usage"] as? [String: Any] {
            if usage["prompt_tokens"] != nil || usage["completion_tokens"] != nil {
                // OpenAI schema
                let promptTotal = Self.intValue(usage["prompt_tokens"])
                let details = usage["prompt_tokens_details"] as? [String: Any]
                cacheReadTokens = Self.intValue(details?["cached_tokens"])
                inputTokens = max(0, promptTotal - cacheReadTokens)
                outputTokens = Self.intValue(usage["completion_tokens"])
            } else {
                // Anthropic schema
                inputTokens = Self.intValue(usage["input_tokens"])
                outputTokens = Self.intValue(usage["output_tokens"])
                cacheReadTokens = Self.intValue(usage["cache_read_input_tokens"])
                cacheWriteTokens = Self.intValue(usage["cache_creation_input_tokens"])
            }
        } else {
            return nil
        }

        guard inputTokens + outputTokens + cacheReadTokens + cacheWriteTokens > 0 else {
            return nil
        }

        return TokenUsageRecord(
            id: (json["id"] as? String) ?? UUID().uuidString,
            timestamp: timestamp,
            provider: resolvedProvider,
            model: model,
            inputTokens: inputTokens,
            outputTokens: outputTokens,
            cacheReadTokens: cacheReadTokens,
            cacheWriteTokens: cacheWriteTokens,
            sessionId: json["session_id"] as? String,
            projectPath: json["project_path"] as? String
        )
    }

    private static func intValue(_ raw: Any?) -> Int {
        if let intVal = raw as? Int { return intVal }
        if let doubleVal = raw as? Double { return Int(doubleVal) }
        if let numVal = raw as? NSNumber { return numVal.intValue }
        return 0
    }
}
