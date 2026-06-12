import SwiftUI
import AppKit
import UniformTypeIdentifiers
import TokenBarCore

/// Settings panel for menu bar appearance, refresh cadence, budgets, log paths, and data export.
struct SettingsView: View {
    @Bindable var viewModel: UsageViewModel

    @State private var dailyBudgetText: String = ""
    @State private var monthlyBudgetText: String = ""
    @State private var claudePathText: String = ""
    @State private var codexPathText: String = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            menuBarSection
            budgetSection
            providersSection
            logPathsSection
            dataPortabilitySection
        }
        .onAppear {
            syncBudgetFields()
            claudePathText = viewModel.preferences.customClaudeLogPath ?? ""
            codexPathText = viewModel.preferences.customCodexLogPath ?? ""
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

    private var providersSection: some View {
        SettingsCard(title: "Enabled Providers") {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(Provider.allCases) { provider in
                    Toggle(isOn: Binding(
                        get: { viewModel.preferences.enabledProviders.contains(provider) },
                        set: { enabled in
                            if enabled {
                                viewModel.preferences.enabledProviders.insert(provider)
                            } else {
                                viewModel.preferences.enabledProviders.remove(provider)
                            }
                        }
                    )) {
                        HStack(spacing: 6) {
                            Image(systemName: provider.symbolName)
                                .font(.system(size: 11))
                                .foregroundStyle(BreakdownListView.color(for: provider))
                            Text(provider.displayName)
                                .font(.system(size: 11))
                        }
                    }
                    .toggleStyle(.checkbox)
                }
            }
        }
    }

    private var logPathsSection: some View {
        SettingsCard(title: "Local Log Directories") {
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Claude Code Projects")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                    TextField("~/.claude/projects", text: $claudePathText)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 11, design: .monospaced))
                        .onSubmit(applyLogPaths)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("Codex Sessions")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                    TextField("~/.codex/sessions", text: $codexPathText)
                        .textFieldStyle(.roundedBorder)
                        .font(.system(size: 11, design: .monospaced))
                        .onSubmit(applyLogPaths)
                }

                HStack {
                    Spacer()
                    Button("Apply Paths") {
                        applyLogPaths()
                    }
                    .controlSize(.small)
                }
            }
        }
    }

    private func applyLogPaths() {
        let trimmedClaude = claudePathText.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedCodex = codexPathText.trimmingCharacters(in: .whitespacesAndNewlines)
        viewModel.preferences.customClaudeLogPath = trimmedClaude.isEmpty ? nil : trimmedClaude
        viewModel.preferences.customCodexLogPath = trimmedCodex.isEmpty ? nil : trimmedCodex
        viewModel.refreshNow()
        viewModel.statusMessage = "Log paths updated"
    }

    private var dataPortabilitySection: some View {
        SettingsCard(title: "Import & Export") {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Button("Export CSV") {
                        saveFile(defaultName: "tokenbar-usage.csv", contentType: .commaSeparatedText) { url in
                            let csv = viewModel.exportCSV()
                            try csv.write(to: url, atomically: true, encoding: .utf8)
                            viewModel.statusMessage = "Exported CSV to \(url.lastPathComponent)"
                        }
                    }
                    .controlSize(.small)

                    Button("Export JSON") {
                        saveFile(defaultName: "tokenbar-usage.json", contentType: .json) { url in
                            let data = try viewModel.exportJSON()
                            try data.write(to: url, options: .atomic)
                            viewModel.statusMessage = "Exported JSON to \(url.lastPathComponent)"
                        }
                    }
                    .controlSize(.small)

                    Button("Import...") {
                        openImportPanel()
                    }
                    .controlSize(.small)
                }

                Divider()

                HStack {
                    Text("\(viewModel.snapshot.totalRecordCount) cached events")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Reset & Rescan") {
                        viewModel.resetCacheAndRescan()
                    }
                    .controlSize(.small)
                }
            }
        }
    }

    private func saveFile(defaultName: String, contentType: UTType, writer: (URL) throws -> Void) {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = defaultName
        panel.allowedContentTypes = [contentType]
        panel.canCreateDirectories = true
        if panel.runModal() == .OK, let url = panel.url {
            do {
                try writer(url)
            } catch {
                viewModel.statusMessage = "Export failed: \(error.localizedDescription)"
            }
        }
    }

    private func openImportPanel() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json, .commaSeparatedText]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            viewModel.importFile(at: url)
        }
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
