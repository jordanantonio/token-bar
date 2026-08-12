import Foundation
import SwiftUI
import Observation
import TokenBarCore

/// Tabs available in the TokenBar popover dashboard.
enum DashboardTab: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case projects = "Projects"
    case sessions = "Sessions"
    case settings = "Settings"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .overview: return "chart.bar.fill"
        case .projects: return "folder.fill"
        case .sessions: return "clock.arrow.circlepath"
        case .settings: return "gearshape.fill"
        }
    }
}

/// Main state controller for the TokenBar macOS menu bar application.
@MainActor
@Observable
final class UsageViewModel {
    private let coordinator: UsageCoordinator
    private let preferencesStore: PreferencesStore
    private let cooldownTracker: AlertCooldownTracker
    private let importer: ManualUsageImporter

    var preferences: AppPreferences {
        didSet {
            preferencesStore.save(preferences)
            rebuildSnapshot()
            restartTimer()
        }
    }

    var selectedRange: TimeRange = .today {
        didSet {
            rebuildSnapshot()
        }
    }

    var selectedTab: DashboardTab = .overview
    var snapshot: DashboardSnapshot = .empty(for: .today)
    var isRefreshing: Bool = false
    var lastRefreshedAt: Date?
    var statusMessage: String?

    private var refreshTask: Task<Void, Never>?

    init(
        coordinator: UsageCoordinator = UsageCoordinator(),
        preferencesStore: PreferencesStore = PreferencesStore(),
        cooldownTracker: AlertCooldownTracker = AlertCooldownTracker(),
        importer: ManualUsageImporter = ManualUsageImporter()
    ) {
        self.coordinator = coordinator
        self.preferencesStore = preferencesStore
        self.cooldownTracker = cooldownTracker
        self.importer = importer
        self.preferences = preferencesStore.load()
        self.selectedRange = self.preferences.menuBarRange

        rebuildSnapshot()
        startAutoRefresh()
    }

    /// Triggers an immediate incremental scan of local log files.
    func refreshNow() {
        guard !isRefreshing else { return }
        isRefreshing = true
        let prefs = preferences
        let coord = coordinator

        Task.detached(priority: .userInitiated) {
            let inserted = coord.refreshFromDisk(preferences: prefs)
            await MainActor.run {
                self.lastRefreshedAt = Date()
                self.isRefreshing = false
                if inserted > 0 {
                    self.statusMessage = "Loaded \(inserted) new usage event\(inserted == 1 ? "" : "s")"
                }
                self.rebuildSnapshot()
            }
        }
    }

    /// Recomputes the dashboard snapshot from stored records.
    func rebuildSnapshot() {
        snapshot = coordinator.buildSnapshot(
            for: selectedRange,
            preferences: preferences
        )
    }

    /// Menu bar summary matching the user's configured menu bar time range.
    var menuBarSummary: UsageSummary {
        if preferences.menuBarRange == selectedRange {
            return snapshot.summary
        }
        return coordinator.aggregator.summarize(
            records: coordinator.recordStore.allRecords().filter {
                preferences.enabledProviders.contains($0.provider)
            },
            for: preferences.menuBarRange
        )
    }

    /// Exports all stored records as CSV text.
    func exportCSV() -> String {
        importer.exportCSV(records: coordinator.recordStore.allRecords())
    }

    /// Exports all stored records as pretty-printed JSON data.
    func exportJSON() throws -> Data {
        try importer.exportJSON(records: coordinator.recordStore.allRecords())
    }

    /// Imports records from a JSON or CSV file URL.
    func importFile(at url: URL) {
        do {
            let data = try Data(contentsOf: url)
            let records: [TokenUsageRecord]
            if url.pathExtension.lowercased() == "csv" {
                records = try importer.importCSV(from: data)
            } else {
                records = try importer.importJSON(from: data)
            }
            let inserted = try coordinator.importRecords(records)
            statusMessage = "Imported \(inserted) record\(inserted == 1 ? "" : "s") from \(url.lastPathComponent)"
            rebuildSnapshot()
        } catch {
            statusMessage = "Import failed: \(error.localizedDescription)"
        }
    }

    /// Clears cached offsets and records, then performs a clean rescan.
    func resetCacheAndRescan() {
        coordinator.offsetCache.clear()
        coordinator.recordStore.clear()
        cooldownTracker.reset()
        statusMessage = "Cache cleared, rescanning..."
        rebuildSnapshot()
        refreshNow()
    }

    func startAutoRefresh() {
        refreshNow()
        restartTimer()
    }

    private func restartTimer() {
        refreshTask?.cancel()
        let interval = max(5, preferences.refreshIntervalSeconds)
        refreshTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: UInt64(interval) * 1_000_000_000)
                guard !Task.isCancelled else { break }
                self?.refreshNow()
            }
        }
    }
}
