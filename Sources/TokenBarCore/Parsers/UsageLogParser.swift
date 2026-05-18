import Foundation

/// Outcome of parsing a single log file (full or incremental from a byte offset).
public struct LogParseResult: Sendable, Equatable {
    public let records: [TokenUsageRecord]
    public let newByteOffset: UInt64
    public let skippedLines: Int

    public init(records: [TokenUsageRecord], newByteOffset: UInt64, skippedLines: Int = 0) {
        self.records = records
        self.newByteOffset = newByteOffset
        self.skippedLines = skippedLines
    }
}

/// Protocol implemented by local AI tool log parsers.
public protocol UsageLogParser: Sendable {
    var provider: Provider { get }

    /// Parses a file starting at `byteOffset` (defaults to 0 for a full parse).
    func parseFile(at url: URL, startingAtOffset byteOffset: UInt64) throws -> LogParseResult

    /// Parses raw UTF-8 text content directly (useful for testing and in-memory streams).
    func parseContent(_ content: String, fileURL: URL?) -> [TokenUsageRecord]
}

public extension UsageLogParser {
    func parseFile(at url: URL) throws -> LogParseResult {
        try parseFile(at: url, startingAtOffset: 0)
    }
}

/// Shared date parsing helper supporting ISO-8601 strings with or without fractional seconds,
/// as well as Unix epoch timestamps.
public enum TimestampParser {
    public static func parse(_ raw: String) -> Date? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractional.date(from: trimmed) {
            return date
        }

        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        if let date = standard.date(from: trimmed) {
            return date
        }

        if let epoch = Double(trimmed) {
            // Heuristic: milliseconds if > 10^12
            if epoch > 1_000_000_000_000 {
                return Date(timeIntervalSince1970: epoch / 1000.0)
            }
            return Date(timeIntervalSince1970: epoch)
        }

        return nil
    }
}
