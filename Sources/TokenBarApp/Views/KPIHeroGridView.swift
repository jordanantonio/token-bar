import SwiftUI
import TokenBarCore

/// 2x2 KPI hero cards displaying total cost, token volume, prompt-cache savings, and burn rate.
struct KPIHeroGridView: View {
    let summary: UsageSummary
    let cacheReport: CacheSavingsReport
    let burnRate: BurnRateSnapshot

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            KPICard(
                title: "Total Cost",
                value: UsageFormatters.formatCost(summary.totalCost),
                subtitle: "\(summary.eventCount) requests · \(summary.sessionCount) sessions",
                symbol: "dollarsign.circle.fill",
                tint: .blue
            )

            KPICard(
                title: "Total Tokens",
                value: UsageFormatters.formatTokens(summary.totalTokens),
                subtitle: "In \(UsageFormatters.formatTokens(summary.inputTokens)) · Out \(UsageFormatters.formatTokens(summary.outputTokens))",
                symbol: "text.word.spacing",
                tint: .purple
            )

            KPICard(
                title: "Cache Savings",
                value: UsageFormatters.formatCost(cacheReport.netSavingsUSD),
                subtitle: "\(UsageFormatters.formatPercent(cacheReport.cacheHitRatio)) cache hit rate",
                symbol: "bolt.shield.fill",
                tint: .green
            )

            KPICard(
                title: "Burn Rate",
                value: "\(UsageFormatters.formatCost(burnRate.costPerHour))/hr",
                subtitle: "Est. \(UsageFormatters.formatCost(burnRate.projectedMonthlyCost))/mo",
                symbol: "flame.fill",
                tint: .orange
            )
        }
    }
}

private struct KPICard: View {
    let title: String
    let value: String
    let subtitle: String
    let symbol: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.system(size: 11))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)

            Text(subtitle)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.tail)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.quaternary.opacity(0.5))
        )
    }
}
