import Foundation

/// Aggregated metrics for a single coding-agent or API session.
public struct SessionSummary: Codable, Sendable, Equatable, Identifiable {
    public var id: String { "\(provider.rawValue):\(sessionId)" }
    public let sessionId: String
    public let provider: Provider
    public let projectName: String
    public let primaryModel: String
    public let startedAt: Date
    public let lastActivityAt: Date
    public let totalTokens: Int
    public let cacheReadTokens: Int
    public let cost: Decimal
    public let eventCount: Int

    public init(
        sessionId: String,
        provider: Provider,
        projectName: String,
        primaryModel: String,
        startedAt: Date,
        lastActivityAt: Date,
        totalTokens: Int,
        cacheReadTokens: Int,
        cost: Decimal,
        eventCount: Int
    ) {
        self.sessionId = sessionId
        self.provider = provider
        self.projectName = projectName
        self.primaryModel = primaryModel
        self.startedAt = startedAt
        self.lastActivityAt = lastActivityAt
        self.totalTokens = totalTokens
        self.cacheReadTokens = cacheReadTokens
        self.cost = cost
        self.eventCount = eventCount
    }

    public var durationSeconds: TimeInterval {
        max(0, lastActivityAt.timeIntervalSince(startedAt))
    }
}
