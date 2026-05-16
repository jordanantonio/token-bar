import Foundation

/// Supported AI coding tools and API providers tracked by TokenBar.
public enum Provider: String, Codable, CaseIterable, Sendable, Identifiable, Hashable {
    case claudeCode = "claude_code"
    case codex = "codex"
    case anthropicAPI = "anthropic_api"
    case openAIAPI = "openai_api"
    case gemini = "gemini"

    public var id: String { rawValue }

    /// Full human-readable provider name.
    public var displayName: String {
        switch self {
        case .claudeCode: return "Claude Code"
        case .codex: return "Codex"
        case .anthropicAPI: return "Anthropic API"
        case .openAIAPI: return "OpenAI API"
        case .gemini: return "Gemini"
        }
    }

    /// Compact label for tight UI badges and chart legends.
    public var shortName: String {
        switch self {
        case .claudeCode: return "Claude"
        case .codex: return "Codex"
        case .anthropicAPI: return "Anthropic"
        case .openAIAPI: return "OpenAI"
        case .gemini: return "Gemini"
        }
    }

    /// SF Symbol name representing the provider.
    public var symbolName: String {
        switch self {
        case .claudeCode: return "terminal.fill"
        case .codex: return "chevron.left.forwardslash.chevron.right"
        case .anthropicAPI: return "sparkles"
        case .openAIAPI: return "cpu"
        case .gemini: return "diamond.fill"
        }
    }

    /// Hex color used in charts and breakdown bars.
    public var accentHex: String {
        switch self {
        case .claudeCode: return "#D97757"
        case .codex: return "#10A37F"
        case .anthropicAPI: return "#CC5A38"
        case .openAIAPI: return "#3B82F6"
        case .gemini: return "#8B5CF6"
        }
    }

    /// Whether this provider reads local CLI transcripts by default.
    public var supportsLocalLogs: Bool {
        switch self {
        case .claudeCode, .codex:
            return true
        case .anthropicAPI, .openAIAPI, .gemini:
            return false
        }
    }

    /// Attempts to infer a provider from a model identifier string.
    public static func infer(fromModel model: String) -> Provider {
        let lower = model.lowercased()
        if lower.contains("claude") {
            return .anthropicAPI
        }
        if lower.contains("codex") {
            return .codex
        }
        if lower.contains("gpt") || lower.hasPrefix("o1") || lower.hasPrefix("o3") || lower.hasPrefix("o4") {
            return .openAIAPI
        }
        if lower.contains("gemini") {
            return .gemini
        }
        return .openAIAPI
    }
}
