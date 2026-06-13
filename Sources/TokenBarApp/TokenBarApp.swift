import SwiftUI
import TokenBarCore

@main
struct TokenBarApp: App {
    @State private var viewModel = UsageViewModel()

    var body: some Scene {
        MenuBarExtra {
            DashboardView(viewModel: viewModel)
        } label: {
            let summary = viewModel.menuBarSummary
            MenuBarLabelView(
                cost: summary.totalCost,
                tokens: summary.totalTokens,
                style: viewModel.preferences.menuBarStyle,
                alertSeverity: viewModel.snapshot.budgetEvaluation.highestSeverity
            )
        }
        .menuBarExtraStyle(.window)
    }
}
