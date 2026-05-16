import Foundation

/// A single recorded AI token usage event parsed from a local log or imported manually.
public struct TokenUsageRecord: Codable, Sendable, Equatable, Hashable, Identifiable {
    public let id: String
    public let timestamp: Date
    public let provider: Provider
    public let model: String
    public let inputTokens: Int
    public let outputTokens: Int
    public let cacheReadTokens: Int
    public let cacheWriteTokens: Int
    public let sessionId: String?
    public let projectPath: String?

    public init(
        id: String = UUID().uuidString,
        timestamp: Date,
        provider: Provider,
        model: String,
        inputTokens: Int,
        outputTokens: Int,
        cacheReadTokens: Int = 0,
        cacheWriteTokens: Int = 0,
        sessionId: String? = nil,
        projectPath: String? = nil
    ) {
        self.id = id
        self.timestamp = timestamp
        self.provider = provider
        self.model = model
        self.inputTokens = max(0, inputTokens)
        self.outputTokens = max(0, outputTokens)
        self.cacheReadTokens = max(0, cacheReadTokens)
        self.cacheWriteTokens = max(0, cacheWriteTokens)
        self.sessionId = sessionId
        self.projectPath = projectPath
    }

    /// Sum of all token categories (input, output, cache read, and cache write).
    public var totalTokens: Int {
        inputTokens + outputTokens + cacheReadTokens + cacheWriteTokens
    }

    /// Total prompt-side tokens including cached tokens.
    public var totalPromptTokens: Int {
        inputTokens + cacheReadTokens + cacheWriteTokens
    }

    /// Short project/repository display name derived from `projectPath`.
    public var projectName: String {
        guard let path = projectPath, !path.isEmpty else {
            return "Uncategorized"
        }
        let cleaned = path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if cleaned.isEmpty {
            return "Uncategorized"
        }
        return URL(fileURLWithPath: path).lastPathComponent
    }

    /// Deterministic key used to deduplicate records across incremental re-parses.
    public var deduplicationKey: String {
        let epochMs = Int64((timestamp.timeIntervalSince1970 * 1000.0).rounded())
        return "\(provider.rawValue)|\(sessionId ?? "")|\(epochMs)|\(model)|\(inputTokens)|\(outputTokens)|\(cacheReadTokens)|\(cacheWriteTokens)"
    }
}
