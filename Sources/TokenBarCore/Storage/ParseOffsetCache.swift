import Foundation

/// Cached byte-offset entry for an incrementally parsed log file.
public struct CachedFileOffset: Codable, Sendable, Equatable {
    public let byteOffset: UInt64
    public let lastModified: Date

    public init(byteOffset: UInt64, lastModified: Date) {
        self.byteOffset = byteOffset
        self.lastModified = lastModified
    }
}

/// Persists file byte offsets to disk so subsequent refreshes only read newly appended log lines.
public final class ParseOffsetCache: @unchecked Sendable {
    private let lock = NSLock()
    private let fileURL: URL
    private var entries: [String: CachedFileOffset] = [:]

    public init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            self.fileURL = appSupport
                .appendingPathComponent("TokenBar", isDirectory: true)
                .appendingPathComponent("parse-offsets.json")
        }
        loadFromDisk()
    }

    /// Returns the stored byte offset for `url`, or `0` if unseen.
    public func offset(for url: URL) -> UInt64 {
        lock.lock()
        defer { lock.unlock() }
        return entries[url.standardizedFileURL.path]?.byteOffset ?? 0
    }

    /// Returns the full cached entry for `url`, if present.
    public func entry(for url: URL) -> CachedFileOffset? {
        lock.lock()
        defer { lock.unlock() }
        return entries[url.standardizedFileURL.path]
    }

    /// Updates the cached byte offset and modification timestamp for `url`.
    public func update(url: URL, byteOffset: UInt64, lastModified: Date) {
        lock.lock()
        entries[url.standardizedFileURL.path] = CachedFileOffset(
            byteOffset: byteOffset,
            lastModified: lastModified
        )
        lock.unlock()
    }

    /// Removes entries whose file paths are not in `validPaths`.
    public func prune(keeping validPaths: Set<String>) {
        lock.lock()
        entries = entries.filter { validPaths.contains($0.key) }
        lock.unlock()
    }

    /// Clears all cached offsets from memory and disk.
    public func clear() {
        lock.lock()
        entries.removeAll()
        lock.unlock()
        try? FileManager.default.removeItem(at: fileURL)
    }

    /// Persists the current offset map to disk as JSON.
    public func save() throws {
        lock.lock()
        let snapshot = entries
        lock.unlock()

        let dir = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(snapshot)
        try data.write(to: fileURL, options: .atomic)
    }

    private func loadFromDisk() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode([String: CachedFileOffset].self, from: data) {
            lock.lock()
            entries = decoded
            lock.unlock()
        }
    }
}
