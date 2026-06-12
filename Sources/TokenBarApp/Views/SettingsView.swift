import SwiftUI
import AppKit
import UniformTypeIdentifiers
import TokenBarCore

/// Settings panel for menu bar appearance, refresh cadence, budgets, log paths, and data export.
struct SettingsView: View {
    @Bindable var viewModel: UsageViewModel

    @State private var dailyBudgetText: String = ""
    @State private var monthlyBudgetText: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            menuBarSection
            budgetSection
        }
        .onAppear {
            syncBudgetFields()
        }
    }

    private var menuBarSection: some View {
        SettingsCard(title: "Menu Bar & Refresh") {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Display Style")
                        .font(.system(size: 11))
                    Spacer()
                    Picker("Display Style", selection: $viewModel.preferences.menuBarStyle) {
                        ForEach(MenuBarDisplayStyle.allCases) { style in
                            Text(style.displayName).tag(style)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 200)
                }

                HStack {
                    Text("Menu Bar Window")
                        .font(.system(size: 11))
                    Spacer()
                    Picker("Window", selection: $viewModel.preferences.menuBarRange) {
                        ForEach([TimeRange.today, .last7Days, .last30Days]) { range in
                            Text(range.displayName).tag(range)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 140)
                }

                HStack {
                    Text("Refresh Every")
                        .font(.system(size: 11))
                    Spacer()
                    Picker("Refresh", selection: $viewModel.preferences.refreshIntervalSeconds) {
                        Text("10 sec").tag(10)
                        Text("30 sec").tag(30)
                        Text("1 min").tag(60)
                        Text("5 min").tag(300)
                    }
                    .labelsHidden()
                    .frame(width: 110)
                }
            }
        }
    }

    private var budgetSection: some View {
        SettingsCard(title: "Spending Budgets (USD)") {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Daily Limit ($)")
                        .font(.system(size: 11))
                    Spacer()
                    TextField("20", text: $dailyBudgetText)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 90)
                        .multilineTextAlignment(.trailing)
                        .onSubmit(applyBudgetFields)
                }

                HStack {
                    Text("Monthly Limit ($)")
                        .font(.system(size: 11))
                    Spacer()
                    TextField("250", text: $monthlyBudgetText)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 90)
                        .multilineTextAlignment(.trailing)
                        .onSubmit(applyBudgetFields)
                }

                HStack {
                    Spacer()
                    Button("Save Budgets") {
                        applyBudgetFields()
                    }
                    .controlSize(.small)
                }
            }
        }
    }

    private func syncBudgetFields() {
        dailyBudgetText = viewModel.preferences.budgetConfig.dailyCostLimit.map { "\($0)" } ?? ""
        monthlyBudgetText = viewModel.preferences.budgetConfig.monthlyCostLimit.map { "\($0)" } ?? ""
    }

    private func applyBudgetFields() {
        let daily = Decimal(string: dailyBudgetText.trimmingCharacters(in: .whitespacesAndNewlines))
        let monthly = Decimal(string: monthlyBudgetText.trimmingCharacters(in: .whitespacesAndNewlines))
        viewModel.preferences.budgetConfig.dailyCostLimit = daily
        viewModel.preferences.budgetConfig.monthlyCostLimit = monthly
        viewModel.statusMessage = "Budget limits updated"
    }
}

struct SettingsCard<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
            content()
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.quaternary.opacity(0.45))
        )
    }
}
