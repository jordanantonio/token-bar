import SwiftUI
import TokenBarCore

/// Lists recent coding-agent sessions with model, project, duration, tokens, and USD cost.
struct SessionsListView: View {
    let sessions: [SessionSummary]

    var body: some View {
        if sessions.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: "clock.arrow.circlepath")
                    .font(.system(size: 28))
                    .foregroundStyle(.secondary)
                Text("No Recent Sessions")
                    .font(.system(size: 13, weight: .semibold))
                Text("Sessions from Claude Code and Codex will appear here automatically.")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 250)
            }
            .frame(maxWidth: .infinity, minHeight: 240)
        } else {
            LazyVStack(spacing: 8) {
                ForEach(sessions) { session in
                    SessionRowView(session: session)
                }
            }
        }
    }
}

private struct SessionRowView: View {
    let session: SessionSummary

    private var formattedDuration: String {
        let secs = Int(session.durationSeconds)
        if secs < 60 { return "<1m" }
        let mins = secs / 60
        if mins < 60 { return "\(mins)m" }
        return "\(mins / 60)h \(mins % 60)m"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                HStack(spacing: 5) {
                    Image(systemName: session.provider.symbolName)
                        .font(.system(size: 10))
                        .foregroundStyle(BreakdownListView.color(for: session.provider))
                    Text(session.projectName)
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                }
                Spacer()
                Text(UsageFormatters.formatCost(session.cost))
                    .font(.system(size: 12, weight: .bold))
                    .monospacedDigit()
            }

            HStack(spacing: 6) {
                Text(session.primaryModel)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text("·")
                    .foregroundStyle(.tertiary)
                Text(UsageFormatters.formatTokens(session.totalTokens))
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                Text("·")
                    .foregroundStyle(.tertiary)
                Text(formattedDuration)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                Spacer()
                Text(session.lastActivityAt, style: .relative)
                    .font(.system(size: 9))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(.quaternary.opacity(0.45))
        )
    }
}
