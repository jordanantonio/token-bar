import SwiftUI
import TokenBarCore

/// Root popover dashboard view rendered inside TokenBar's MenuBarExtra window.
struct DashboardView: View {
    @Bindable var viewModel: UsageViewModel

    var body: some View {
        VStack(spacing: 0) {
            DashboardHeaderView(
                selectedRange: $viewModel.selectedRange,
                isRefreshing: viewModel.isRefreshing,
                onRefresh: { viewModel.refreshNow() }
            )

            tabBar

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    switch viewModel.selectedTab {
                    case .overview:
                        overviewContent
                    case .projects:
                        ProjectsUsageView(projects: viewModel.snapshot.projects)
                    case .sessions:
                        SessionsListView(sessions: viewModel.snapshot.sessions)
                    case .settings:
                        SettingsView(viewModel: viewModel)
                    }
                }
                .padding(12)
            }

            Divider()

            FooterStatusView(
                lastRefreshedAt: viewModel.lastRefreshedAt,
                statusMessage: viewModel.statusMessage
            )
        }
        .frame(width: 400, height: 560)
    }

    private var tabBar: some View {
        HStack(spacing: 4) {
            ForEach(DashboardTab.allCases) { tab in
                let isSelected = viewModel.selectedTab == tab
                Button {
                    viewModel.selectedTab = tab
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: tab.symbolName)
                            .font(.system(size: 11))
                        Text(tab.rawValue)
                            .font(.system(size: 11, weight: isSelected ? .semibold : .regular))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .fill(isSelected ? Color.accentColor.opacity(0.16) : Color.clear)
                    )
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var overviewContent: some View {
        if viewModel.snapshot.totalRecordCount == 0 {
            EmptyStateView(onRefresh: { viewModel.refreshNow() })
        } else {
            BudgetBannerView(
                evaluation: viewModel.snapshot.budgetEvaluation,
                config: viewModel.preferences.budgetConfig
            )

            if let anomaly = viewModel.snapshot.spendAnomaly {
                Label(anomaly.message, systemImage: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 11))
                    .foregroundStyle(.orange)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.orange.opacity(0.12))
                    )
            }

            KPIHeroGridView(
                summary: viewModel.snapshot.summary,
                cacheReport: viewModel.snapshot.cacheReport,
                burnRate: viewModel.snapshot.burnRate
            )

            UsageChartView(
                timeRange: viewModel.selectedRange,
                hourlyBuckets: viewModel.snapshot.hourlyBuckets,
                dailyBuckets: viewModel.snapshot.dailyBuckets
            )

            BreakdownListView(
                providers: viewModel.snapshot.providers,
                models: viewModel.snapshot.models
            )
        }
    }
}
