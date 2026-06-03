import XCTest
@testable import TokenBarCore

final class StorageTests: XCTestCase {
    func testParseOffsetCacheSaveAndReload() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let cacheFile = tempDir.appendingPathComponent("offsets.json")
        let logFile = tempDir.appendingPathComponent("session.jsonl")
        let modified = Date(timeIntervalSince1970: 1_780_000_000)

        let cache1 = ParseOffsetCache(fileURL: cacheFile)
        cache1.update(url: logFile, byteOffset: 4096, lastModified: modified)
        try cache1.save()

        let cache2 = ParseOffsetCache(fileURL: cacheFile)
        XCTAssertEqual(cache2.offset(for: logFile), 4096)

        cache2.prune(keeping: [])
        XCTAssertEqual(cache2.offset(for: logFile), 0)
    }

    func testUsageRecordStoreDeduplicatesAndPersists() throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let storeFile = tempDir.appendingPathComponent("records.json")
        let ts = Date(timeIntervalSince1970: 1_780_000_500)
        let record = TokenUsageRecord(
            timestamp: ts,
            provider: .claudeCode,
            model: "claude-sonnet-4-5",
            inputTokens: 500,
            outputTokens: 120,
            sessionId: "s1"
        )

        let store1 = UsageRecordStore(fileURL: storeFile)
        XCTAssertEqual(store1.upsert([record, record]), 1)
        try store1.save()

        let store2 = UsageRecordStore(fileURL: storeFile)
        XCTAssertEqual(store2.count, 1)
        XCTAssertEqual(store2.allRecords().first?.inputTokens, 500)
    }

    func testPreferencesStoreRoundTrip() {
        let suiteName = "com.tokenbar.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let store = PreferencesStore(defaults: defaults)
        var prefs = AppPreferences.default
        prefs.menuBarStyle = .costOnly
        prefs.refreshIntervalSeconds = 60
        prefs.budgetConfig.dailyCostLimit = Decimal(35)
        prefs.enabledProviders = [.claudeCode, .codex]

        store.save(prefs)
        let loaded = store.load()

        XCTAssertEqual(loaded.menuBarStyle, .costOnly)
        XCTAssertEqual(loaded.refreshIntervalSeconds, 60)
        XCTAssertEqual(loaded.budgetConfig.dailyCostLimit, Decimal(35))
        XCTAssertEqual(loaded.enabledProviders, [.claudeCode, .codex])
    }
}
