import SwiftUI
import TokenBarCore

/// Lists repositories and working directories ranked by AI token spend.
struct ProjectsUsageView: View {
    let projects: [ProjectUsage]

    var body: some View {
        if projects.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "folder.badge.questionmark")
                    .font(.system(size: 28))
                    .foregroundStyle(.secondary)
                Text("No Project Usage Yet")
                    .font(.system(size: 13, weight: .semibold))
                Text("Start a Claude Code or Codex session in any repository to see per-project token costs.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 260)
            }
            .frame(maxWidth: .infinity, minHeight: 240)
        } else {
            LazyVStack(spacing: 8) {
                ForEach(projects) { project in
                    ProjectUsageRow(project: project)
                }
            }
        }
    }
}

private struct ProjectUsageRow: View {
    let project: ProjectUsage

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                HStack(spacing: 6) {
                    Image(systemName: "folder.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.tint)
                    Text(project.projectName)
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                }
                Spacer()
                Text(UsageFormatters.formatCost(project.cost))
                    .font(.system(size: 12, weight: .bold))
                    .monospacedDigit()
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.secondary.opacity(0.16))
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: max(4, geo.size.width * min(1, max(0, project.costShare))))
                }
            }
            .frame(height: 4)

            HStack(spacing: 6) {
                Text(UsageFormatters.formatTokens(project.totalTokens))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                Text("·")
                    .foregroundStyle(.tertiary)
                Text("\(project.sessionCount) session\(project.sessionCount == 1 ? "" : "s")")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)

                Spacer()

                if let topModel = project.topModel {
                    Text(topModel)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule().fill(.quaternary)
                        )
                }
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.quaternary.opacity(0.45))
        )
        .help(project.projectPath)
    }
}
