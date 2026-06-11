import SwiftUI
import TokenBarCore

/// Displays usage breakdowns by Model or Provider with proportional progress bars.
struct BreakdownListView: View {
    enum Mode: String, CaseIterable, Identifiable {
        case models = "Models"
        case providers = "Providers"
        var id: String { rawValue }
    }

    let providers: [ProviderUsage]
    let models: [ModelUsage]

    @State private var mode: Mode = .models

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Breakdown")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                Picker("Breakdown", selection: $mode) {
                    ForEach(Mode.allCases) { item in
                        Text(item.rawValue).tag(item)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 140)
            }

            if mode == .models {
                if models.isEmpty {
                    emptyLabel
                } else {
                    VStack(spacing: 8) {
                        ForEach(models.prefix(5)) { item in
                            BreakdownBarRow(
                                title: item.model,
                                subtitle: "\(item.provider.shortName) · \(UsageFormatters.formatTokens(item.totalTokens))",
                                trailingValue: UsageFormatters.formatCost(item.cost),
                                share: item.costShare,
                                tint: Self.color(for: item.provider)
                            )
                        }
                    }
                }
            } else {
                if providers.isEmpty {
                    emptyLabel
                } else {
                    VStack(spacing: 8) {
                        ForEach(providers) { item in
                            BreakdownBarRow(
                                title: item.provider.displayName,
                                subtitle: "\(UsageFormatters.formatTokens(item.totalTokens)) · \(item.eventCount) req",
                                trailingValue: UsageFormatters.formatCost(item.cost),
                                share: item.costShare,
                                tint: Self.color(for: item.provider)
                            )
                        }
                    }
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.quaternary.opacity(0.45))
        )
    }

    private var emptyLabel: some View {
        Text("No usage recorded in this period.")
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 12)
    }

    static func color(for provider: Provider) -> Color {
        switch provider {
        case .claudeCode: return Color(red: 0.85, green: 0.47, blue: 0.34)
        case .codex: return Color(red: 0.06, green: 0.64, blue: 0.50)
        case .anthropicAPI: return Color(red: 0.80, green: 0.35, blue: 0.22)
        case .openAIAPI: return Color(red: 0.23, green: 0.51, blue: 0.96)
        case .gemini: return Color(red: 0.55, green: 0.36, blue: 0.96)
        }
    }
}

private struct BreakdownBarRow: View {
    let title: String
    let subtitle: String
    let trailingValue: String
    let share: Double
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                Spacer()
                Text(trailingValue)
                    .font(.system(size: 12, weight: .semibold))
                    .monospacedDigit()
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.18))
                    Capsule()
                        .fill(tint)
                        .frame(width: max(4, geo.size.width * min(1, max(0, share))))
                }
            }
            .frame(height: 5)

            HStack {
                Text(subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(UsageFormatters.formatPercent(share))
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }
}
