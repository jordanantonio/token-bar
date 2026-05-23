import Foundation

/// Represents a discovered local log file along with its associated provider.
public struct DiscoveredLogFile: Sendable, Equatable, Hashable {
    public let url: URL
    public let provider: Provider
    public let fileSize: UInt64
    public let modifiedAt: Date

    public init(url: URL, provider: Provider, fileSize: UInt64, modifiedAt: Date) {
        self.url = url
        self.provider = provider
        self.fileSize = fileSize
        self.modifiedAt = modifiedAt
    }
}

/// Scans configured local directories to discover JSONL transcript and session files.
public struct UsageLogDiscovery: Sendable {
    public static var defaultClaudeProjectsURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".claude", isDirectory: true)
            .appendingPathComponent("projects", isDirectory: true)
    }

    public static var defaultCodexSessionsURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".codex", isDirectory: true)
            .appendingPathComponent("sessions", isDirectory: true)
    }

    public init() {}

    /// Recursively locates all `.jsonl` files under `directory` for the given `provider`.
    public func discoverFiles(in directory: URL, provider: Provider) -> [DiscoveredLogFile] {
        let fm = FileManager.default
        var isDir: ObjCBool = false
        guard fm.fileExists(atPath: directory.path, isDirectory: &isDir), isDir.boolValue else {
            return []
        }

        guard let enumerator = fm.enumerator(
            at: directory,
            includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else {
            return []
        }

        var found: [DiscoveredLogFile] = []
        for case let fileURL as URL in enumerator {
            guard fileURL.pathExtension.lowercased() == "jsonl" else { continue }
            guard let values = try? fileURL.resourceValues(
                forKeys: [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey]
            ), values.isRegularFile == true else {
                continue
            }
            let size = UInt64(max(0, values.fileSize ?? 0))
            let modified = values.contentModificationDate ?? .distantPast
            found.append(
                DiscoveredLogFile(
                    url: fileURL,
                    provider: provider,
                    fileSize: size,
                    modifiedAt: modified
                )
            )
        }

        return found.sorted { $0.modifiedAt > $1.modifiedAt }
    }

    /// Discovers log files across all enabled providers using their configured directories.
    public func discoverAll(
        claudeDirectory: URL? = nil,
        codexDirectory: URL? = nil,
        enabledProviders: Set<Provider> = Set(Provider.allCases)
    ) -> [DiscoveredLogFile] {
        var results: [DiscoveredLogFile] = []

        if enabledProviders.contains(.claudeCode) {
            let dir = claudeDirectory ?? Self.defaultClaudeProjectsURL
            results.append(contentsOf: discoverFiles(in: dir, provider: .claudeCode))
        }

        if enabledProviders.contains(.codex) {
            let dir = codexDirectory ?? Self.defaultCodexSessionsURL
            results.append(contentsOf: discoverFiles(in: dir, provider: .codex))
        }

        return results.sorted { $0.modifiedAt > $1.modifiedAt }
    }
}
