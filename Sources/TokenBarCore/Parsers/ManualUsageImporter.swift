import Foundation

/// Errors thrown while importing or exporting manual usage logs.
public enum ManualUsageImportError: Error, LocalizedError, Equatable {
    case invalidEncoding
    case emptyContent
    case missingRequiredColumns([String])
    case malformedJSON(String)

    public var errorDescription: String? {
        switch self {
        case .invalidEncoding:
            return "File could not be decoded as UTF-8 text."
        case .emptyContent:
            return "Import file is empty."
        case .missingRequiredColumns(let cols):
            return "CSV is missing required columns: \(cols.joined(separator: ", "))"
        case .malformedJSON(let detail):
            return "Malformed JSON payload: \(detail)"
        }
    }
}

/// Imports and exports `TokenUsageRecord` collections in JSON and CSV formats.
public struct ManualUsageImporter: Sendable {
    public init() {}

    // MARK: - JSON

    public func importJSON(from data: Data) throws -> [TokenUsageRecord] {
        guard !data.isEmpty else { throw ManualUsageImportError.emptyContent }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            return try decoder.decode([TokenUsageRecord].self, from: data)
        } catch {
            throw ManualUsageImportError.malformedJSON(error.localizedDescription)
        }
    }

    public func exportJSON(records: [TokenUsageRecord], prettyPrinted: Bool = true) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if prettyPrinted {
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        }
        return try encoder.encode(records)
    }

    // MARK: - CSV

    private static let csvHeader = [
        "id",
        "timestamp",
        "provider",
        "model",
        "input_tokens",
        "output_tokens",
        "cache_read_tokens",
        "cache_write_tokens",
        "session_id",
        "project_path"
    ]

    public func exportCSV(records: [TokenUsageRecord]) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]

        var lines: [String] = [Self.csvHeader.joined(separator: ",")]
        lines.reserveCapacity(records.count + 1)

        for record in records {
            let fields: [String] = [
                record.id,
                formatter.string(from: record.timestamp),
                record.provider.rawValue,
                record.model,
                String(record.inputTokens),
                String(record.outputTokens),
                String(record.cacheReadTokens),
                String(record.cacheWriteTokens),
                record.sessionId ?? "",
                record.projectPath ?? ""
            ]
            lines.append(fields.map(Self.escapeCSVField).joined(separator: ","))
        }

        return lines.joined(separator: "\n") + "\n"
    }

    public func importCSV(from data: Data) throws -> [TokenUsageRecord] {
        guard let text = String(data: data, encoding: .utf8) else {
            throw ManualUsageImportError.invalidEncoding
        }
        return try importCSV(from: text)
    }

    public func importCSV(from csv: String) throws -> [TokenUsageRecord] {
        let rawLines = csv.split(whereSeparator: \.isNewline).map(String.init)
        guard let headerLine = rawLines.first else {
            throw ManualUsageImportError.emptyContent
        }

        let headers = Self.parseCSVRow(headerLine).map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        }
        var columnIndex: [String: Int] = [:]
        for (idx, name) in headers.enumerated() {
            columnIndex[name] = idx
        }

        let required = ["timestamp", "model", "input_tokens", "output_tokens"]
        let missing = required.filter { columnIndex[$0] == nil }
        if !missing.isEmpty {
            throw ManualUsageImportError.missingRequiredColumns(missing)
        }

        var records: [TokenUsageRecord] = []
        for line in rawLines.dropFirst() {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let fields = Self.parseCSVRow(trimmed)

            func field(_ name: String) -> String? {
                guard let idx = columnIndex[name], idx < fields.count else { return nil }
                let val = fields[idx].trimmingCharacters(in: .whitespacesAndNewlines)
                return val.isEmpty ? nil : val
            }

            guard let tsRaw = field("timestamp"),
                  let timestamp = TimestampParser.parse(tsRaw),
                  let model = field("model") else {
                continue
            }

            let inputTokens = Int(field("input_tokens") ?? "0") ?? 0
            let outputTokens = Int(field("output_tokens") ?? "0") ?? 0
            let cacheReadTokens = Int(field("cache_read_tokens") ?? "0") ?? 0
            let cacheWriteTokens = Int(field("cache_write_tokens") ?? "0") ?? 0

            let provider: Provider
            if let rawProvider = field("provider"), let parsed = Provider(rawValue: rawProvider) {
                provider = parsed
            } else {
                provider = Provider.infer(fromModel: model)
            }

            records.append(
                TokenUsageRecord(
                    id: field("id") ?? UUID().uuidString,
                    timestamp: timestamp,
                    provider: provider,
                    model: model,
                    inputTokens: inputTokens,
                    outputTokens: outputTokens,
                    cacheReadTokens: cacheReadTokens,
                    cacheWriteTokens: cacheWriteTokens,
                    sessionId: field("session_id"),
                    projectPath: field("project_path")
                )
            )
        }

        return records
    }

    // MARK: - CSV Helpers

    private static func escapeCSVField(_ field: String) -> String {
        if field.contains(",") || field.contains("\"") || field.contains("\n") || field.contains("\r") {
            let escaped = field.replacingOccurrences(of: "\"", with: "\"\"")
            return "\"\(escaped)\""
        }
        return field
    }

    private static func parseCSVRow(_ line: String) -> [String] {
        var result: [String] = []
        var current = ""
        var inQuotes = false
        let chars = Array(line)
        var i = 0

        while i < chars.count {
            let ch = chars[i]
            if inQuotes {
                if ch == "\"" {
                    if i + 1 < chars.count && chars[i + 1] == "\"" {
                        current.append("\"")
                        i += 1
                    } else {
                        inQuotes = false
                    }
                } else {
                    current.append(ch)
                }
            } else {
                if ch == "\"" {
                    inQuotes = true
                } else if ch == "," {
                    result.append(current)
                    current = ""
                } else {
                    current.append(ch)
                }
            }
            i += 1
        }
        result.append(current)
        return result
    }
}
