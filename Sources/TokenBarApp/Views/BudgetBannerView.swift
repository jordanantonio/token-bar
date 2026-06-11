import SwiftUI
import TokenBarCore

/// Displays active budget threshold warnings and daily/monthly spend progress.
struct BudgetBannerView: View {
    let evaluation: BudgetEvaluation
    let config: BudgetConfig

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let alert = evaluation.primaryAlert {
                HStack(spacing: 8) {
                    Image(systemName: icon(for: alert.threshold.severity))
                        .foregroundStyle(color(for: alert.threshold.severity))
                        .font(.system(size: 13, weight: .semibold))

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title(for: alert.threshold.severity))
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(color(for: alert.threshold.severity))
                        Text(alert.message)
                            .font(.system(size: 11))
                            .foregroundStyle(.primary)
                    }
                    Spacer()
                }
                .padding(8)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(color(for: alert.threshold.severity).opacity(0.14))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .strokeBorder(color(for: alert.threshold.severity).opacity(0.35), lineWidth: 1)
                )
            } else if let dailyLimit = config.dailyCostLimit, let dailyUtil = evaluation.dailyCostUtilization {
                HStack(spacing: 8) {
                    Text("Daily Budget")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                    ProgressView(value: min(1.0, max(0.0, dailyUtil)))
                        .tint(dailyUtil >= 0.75 ? .orange : .green)
                    Text("\(UsageFormatters.formatCost(evaluation.dailyCostSpent)) / \(UsageFormatters.formatCost(dailyLimit))")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(.quaternary.opacity(0.4))
                )
            }
        }
    }

    private func icon(for severity: AlertSeverity) -> String {
        switch severity {
        case .info: return "info.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .critical: return "exclamationmark.octagon.fill"
        case .exceeded: return "flame.fill"
        }
    }

    private func title(for severity: AlertSeverity) -> String {
        switch severity {
        case .info: return "Budget Notice"
        case .warning: return "Budget Warning"
        case .critical: return "Budget Critical"
        case .exceeded: return "Budget Limit Exceeded"
        }
    }

    private func color(for severity: AlertSeverity) -> Color {
        switch severity {
        case .info: return .blue
        case .warning: return .orange
        case .critical: return .red
        case .exceeded: return .red
        }
    }
}
