import Foundation

/// Controls how TokenBar renders its status item in the macOS menu bar.
public enum MenuBarDisplayStyle: String, Codable, CaseIterable, Sendable, Identifiable {
    case costAndTokens = "cost_and_tokens"
    case costOnly = "cost_only"
    case tokensOnly = "tokens_only"
    case iconOnly = "icon_only"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .costAndTokens: return "Cost & Tokens ($4.82 · 1.2M)"
        case .costOnly: return "Cost Only ($4.82)"
        case .tokensOnly: return "Tokens Only (1.2M)"
        case .iconOnly: return "Icon Only"
        }
    }
}

/// User-configurable preferences for TokenBar.
public struct AppPreferences: Codable, Sendable, Equatable {
    public var menuBarStyle: MenuBarDisplayStyle
    public var menuBarRange: TimeRange
    public var refreshIntervalSeconds: Int
    public var enabledProviders: Set<Provider>
    public var budgetConfig: BudgetConfig
    public var customClaudeLogPath: String?
    public var customCodexLogPath: String?
    public var notificationsEnabled: Bool

    public init(
        menuBarStyle: MenuBarDisplayStyle = .costAndTokens,
        menuBarRange: TimeRange = .today,
        refreshIntervalSeconds: Int = 30,
        enabledProviders: Set<Provider> = Set(Provider.allCases),
        budgetConfig: BudgetConfig = .default,
        customClaudeLogPath: String? = nil,
        customCodexLogPath: String? = nil,
        notificationsEnabled: Bool = true
    ) {
        self.menuBarStyle = menuBarStyle
        self.menuBarRange = menuBarRange
        self.refreshIntervalSeconds = max(5, refreshIntervalSeconds)
        self.enabledProviders = enabledProviders
        self.budgetConfig = budgetConfig
        self.customClaudeLogPath = customClaudeLogPath
        self.customCodexLogPath = customCodexLogPath
        self.notificationsEnabled = notificationsEnabled
    }

    public static let `default` = AppPreferences()
}

/// `UserDefaults`-backed persistence layer for `AppPreferences`.
public final class PreferencesStore: @unchecked Sendable {
    private let defaults: UserDefaults
    private let storageKey: String

    public init(defaults: UserDefaults = .standard, storageKey: String = "com.tokenbar.preferences.v1") {
        self.defaults = defaults
        self.storageKey = storageKey
    }

    public func load() -> AppPreferences {
        guard let data = defaults.data(forKey: storageKey) else {
            return .default
        }
        let decoder = JSONDecoder()
        return (try? decoder.decode(AppPreferences.self, from: data)) ?? .default
    }

    public func save(_ preferences: AppPreferences) {
        let encoder = JSONEncoder()
        if let data = try? encoder.encode(preferences) {
            defaults.set(data, forKey: storageKey)
        }
    }

    public func reset() {
        defaults.removeObject(forKey: storageKey)
    }
}
