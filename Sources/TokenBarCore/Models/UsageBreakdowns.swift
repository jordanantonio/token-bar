import Foundation

/// Usage breakdown entry for a single AI provider.
public struct ProviderUsage: Codable, Sendable, Equatable, Identifiable {
    public var id: Provider { provider }
    public let provider: Provider
    public let totalTokens: Int
    public let inputTokens: Int
    public let outputTokens: Int
    public let cacheReadTokens: Int
    public let cost: Decimal
    public let costShare: Double
    public let eventCount: Int

    public init(
        provider: Provider,
        totalTokens: Int,
        inputTokens: Int,
        outputTokens: Int,
        cacheReadTokens: Int,
        cost: Decimal,
        costShare: Double,
        eventCount: Int
    ) {
        self.provider = provider
        self.totalTokens = totalTokens
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cacheReadTokens = cacheReadTokens
        self.cost = cost
        self.costShare = costShare
        self.eventCount = eventCount
    }
}

/// Usage breakdown entry for a specific model identifier.
public struct ModelUsage: Codable, Sendable, Equatable, Identifiable {
    public var id: String { "\(provider.rawValue):\(model)" }
    public let model: String
    public let provider: Provider
    public let totalTokens: Int
    public let inputTokens: Int
    public let outputTokens: Int
    public let cacheReadTokens: Int
    public let cost: Decimal
    public let costShare: Double
    public let eventCount: Int

    public init(
        model: String,
        provider: Provider,
        totalTokens: Int,
        inputTokens: Int,
        outputTokens: Int,
        cacheReadTokens: Int,
        cost: Decimal,
        costShare: Double,
        eventCount: Int
    ) {
        self.model = model
        self.provider = provider
        self.totalTokens = totalTokens
        self.inputTokens = inputTokens
        self.outputTokens = outputTokens
        self.cacheReadTokens = cacheReadTokens
        self.cost = cost
        self.costShare = costShare
        self.eventCount = eventCount
    }
}

/// Usage breakdown entry for a repository or working directory.
public struct ProjectUsage: Codable, Sendable, Equatable, Identifiable {
    public var id: String { projectPath }
    public let projectName: String
    public let projectPath: String
    public let totalTokens: Int
    public let cost: Decimal
    public let costShare: Double
    public let sessionCount: Int
    public let eventCount: Int
    public let topModel: String?

    public init(
        projectName: String,
        projectPath: String,
        totalTokens: Int,
        cost: Decimal,
        costShare: Double,
        sessionCount: Int,
        eventCount: Int,
        topModel: String? = nil
    ) {
        self.projectName = projectName
        self.projectPath = projectPath
        self.totalTokens = totalTokens
        self.cost = cost
        self.costShare = costShare
        self.sessionCount = sessionCount
        self.eventCount = eventCount
        self.topModel = topModel
    }
}
