import Foundation

/// Persists deduplicated `TokenUsageRecord` entries to a local JSON cache.
public final class UsageRecordStore: @unchecked Sendable {
    private let lock = NSLock()
    private let fileURL: URL
    private var recordsByKey: [String: TokenUsageRecord] = [:]

    public init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? FileManager.default.temporaryDirectory
            self.fileURL = appSupport
                .appendingPathComponent("TokenBar", isDirectory: true)
                .appendingPathComponent("usage-records.json")
        }
        loadFromDisk()
    }

    /// Returns all stored records sorted ascending by timestamp.
    public func allRecords() -> [TokenUsageRecord] {
        lock.lock()
        let values = Array(recordsByKey.values)
        lock.unlock()
        return values.sorted { $0.timestamp < $1.timestamp }
    }

    /// Total number of stored records.
    public var count: Int {
        lock.lock()
        defer { lock.unlock() }
        return recordsByKey.count
    }

    /// Inserts or updates records, deduplicating by `deduplicationKey`.
    /// Returns the number of newly inserted records.
    @discardableResult
    public func upsert(_ newRecords: [TokenUsageRecord]) -> Int {
        lock.lock()
        var inserted = 0
        for record in newRecords {
            let key = record.deduplicationKey
            if recordsByKey[key] == nil {
                inserted += 1
            }
            recordsByKey[key] = record
        }
        lock.unlock()
        return inserted
    }

    /// Replaces the entire store with `records`.
    public func replaceAll(with records: [TokenUsageRecord]) {
        lock.lock()
        recordsByKey.removeAll(keepingCapacity: true)
        for record in records {
            recordsByKey[record.deduplicationKey] = record
        }
        lock.unlock()
    }

    /// Clears all records from memory and removes the persisted file.
    public func clear() {
        lock.lock()
        recordsByKey.removeAll()
        lock.unlock()
        try? FileManager.default.removeItem(at: fileURL)
    }

    /// Persists all records to disk atomically.
    public func save() throws {
        let snapshot = allRecords()
        let dir = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(snapshot)
        try data.write(to: fileURL, options: .atomic)
    }

    private func loadFromDisk() {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let decoded = try? decoder.decode([TokenUsageRecord].self, from: data) else { return }

        lock.lock()
        for record in decoded {
            recordsByKey[record.deduplicationKey] = record
        }
        lock.unlock()
    }
}
