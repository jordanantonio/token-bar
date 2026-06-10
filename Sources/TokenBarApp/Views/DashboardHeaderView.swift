import SwiftUI
import TokenBarCore

/// Top header bar for the TokenBar popover with time-range selector and live refresh indicator.
struct DashboardHeaderView: View {
    @Binding var selectedRange: TimeRange
    let isRefreshing: Bool
    let onRefresh: () -> Void

    private let visibleRanges: [TimeRange] = [.today, .last7Days, .last30Days]

    var body: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "gauge.with.dots.needle.67percent")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.tint)
                Text("TokenBar")
                    .font(.system(size: 14, weight: .semibold))
            }

            Spacer()

            Picker("Range", selection: $selectedRange) {
                ForEach(visibleRanges) { range in
                    Text(range.shortLabel).tag(range)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 156)

            Button(action: onRefresh) {
                if isRefreshing {
                    ProgressView()
                        .controlSize(.small)
                        .frame(width: 14, height: 14)
                } else {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 12, weight: .medium))
                }
            }
            .buttonStyle(.borderless)
            .help("Refresh usage logs")
            .disabled(isRefreshing)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}
