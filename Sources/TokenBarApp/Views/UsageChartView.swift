import SwiftUI
import Charts
import TokenBarCore

/// Interactive Swift Charts bar chart for hourly (Today) or daily (7D / 30D) usage trends.
struct UsageChartView: View {
    enum MetricMode: String, CaseIterable, Identifiable {
        case cost = "Cost"
        case tokens = "Tokens"
        var id: String { rawValue }
    }

    let timeRange: TimeRange
    let hourlyBuckets: [HourlyUsageBucket]
    let dailyBuckets: [DailyUsageBucket]

    @State private var metricMode: MetricMode = .cost

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(timeRange == .today ? "Hourly Usage" : "Daily Trend")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)

                Spacer()

                Picker("Metric", selection: $metricMode) {
                    ForEach(MetricMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 118)
            }

            Group {
                if timeRange == .today {
                    hourlyChart
                } else {
                    dailyChart
                }
            }
            .frame(height: 112)
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.quaternary.opacity(0.45))
        )
    }

    private var hourlyChart: some View {
        Chart(hourlyBuckets) { bucket in
            BarMark(
                x: .value("Hour", bucket.hourStart, unit: .hour),
                y: .value(
                    metricMode.rawValue,
                    metricMode == .cost ? bucket.costDouble : Double(bucket.totalTokens)
                )
            )
            .foregroundStyle(metricMode == .cost ? Color.accentColor.gradient : Color.purple.gradient)
            .cornerRadius(3)
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .hour, count: 4)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.hour(.defaultDigits(amPM: .abbreviated)))
                    .font(.system(size: 9))
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let num = value.as(Double.self) {
                        Text(formatAxisValue(num))
                            .font(.system(size: 9))
                    }
                }
            }
        }
    }

    private var dailyChart: some View {
        Chart(dailyBuckets) { bucket in
            BarMark(
                x: .value("Date", bucket.date, unit: .day),
                y: .value(
                    metricMode.rawValue,
                    metricMode == .cost ? bucket.costDouble : Double(bucket.totalTokens)
                )
            )
            .foregroundStyle(metricMode == .cost ? Color.accentColor.gradient : Color.purple.gradient)
            .cornerRadius(3)
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: timeRange == .last7Days ? 1 : 7)) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
                    .font(.system(size: 9))
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 3)) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let num = value.as(Double.self) {
                        Text(formatAxisValue(num))
                            .font(.system(size: 9))
                    }
                }
            }
        }
    }

    private func formatAxisValue(_ value: Double) -> String {
        switch metricMode {
        case .cost:
            return UsageFormatters.formatCost(Decimal(value))
        case .tokens:
            return UsageFormatters.formatTokens(Int(value.rounded()))
        }
    }
}
