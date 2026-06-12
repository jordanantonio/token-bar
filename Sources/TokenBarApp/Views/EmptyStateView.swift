import SwiftUI

/// Friendly onboarding state displayed when no usage logs have been detected yet.
struct EmptyStateView: View {
    let onRefresh: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: "waveform.path.ecg.rectangle")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)

            Text("Waiting for AI Usage Logs")
                .font(.system(size: 13, weight: .semibold))

            Text("TokenBar automatically watches ~/.claude/projects and ~/.codex/sessions, or you can import JSON/CSV logs in Settings.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 270)

            Button("Scan Logs Now", action: onRefresh)
                .controlSize(.small)
                .buttonStyle(.borderedProminent)
                .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, minHeight: 220)
        .padding()
    }
}
