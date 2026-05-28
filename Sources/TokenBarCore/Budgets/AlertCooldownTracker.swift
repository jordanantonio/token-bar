import Foundation

/// Tracks recently dispatched budget alerts to prevent repetitive notifications during cooldown windows.
public final class AlertCooldownTracker: @unchecked Sendable {
    private let lock = NSLock()
    private var lastFiredAt: [String: Date] = [:]

    public init(initialHistory: [String: Date] = [:]) {
        self.lastFiredAt = initialHistory
    }

    /// Returns `true` if `alert` is eligible to be notified at `now` given `cooldownMinutes`.
    public func shouldNotify(alert: BudgetAlert, cooldownMinutes: Int, now: Date = Date()) -> Bool {
        lock.lock()
        defer { lock.unlock() }

        guard let previous = lastFiredAt[alert.id] else {
            return true
        }
        let cooldownSeconds = TimeInterval(max(1, cooldownMinutes) * 60)
        return now.timeIntervalSince(previous) >= cooldownSeconds
    }

    /// Marks `alert` as having fired at `now`.
    public func recordNotification(for alert: BudgetAlert, at now: Date = Date()) {
        lock.lock()
        defer { lock.unlock() }
        lastFiredAt[alert.id] = now
    }

    /// Filters a list of alerts to only those not in cooldown, and marks them as fired.
    public func consumeEligibleAlerts(
        from alerts: [BudgetAlert],
        cooldownMinutes: Int,
        now: Date = Date()
    ) -> [BudgetAlert] {
        lock.lock()
        defer { lock.unlock() }

        let cooldownSeconds = TimeInterval(max(1, cooldownMinutes) * 60)
        var eligible: [BudgetAlert] = []
        for alert in alerts {
            if let previous = lastFiredAt[alert.id], now.timeIntervalSince(previous) < cooldownSeconds {
                continue
            }
            lastFiredAt[alert.id] = now
            eligible.append(alert)
        }
        return eligible
    }

    /// Clears all cooldown history.
    public func reset() {
        lock.lock()
        defer { lock.unlock() }
        lastFiredAt.removeAll()
    }
}
