import SwiftUI
import AppKit

/// Compact footer bar displaying last refresh time, status feedback, and Quit action.
struct FooterStatusView: View {
    let lastRefreshedAt: Date?
    let statusMessage: String?

    var body: some View {
        HStack(spacing: 8) {
            if let statusMessage, !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            } else if let lastRefreshedAt {
                Text("Updated \(lastRefreshedAt, style: .relative) ago")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            } else {
                Text("Ready")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.borderless)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }
}
