import SwiftUI
import TokenBarCore

/// Renders the dynamic status label inside the macOS menu bar.
struct MenuBarLabelView: View {
    let cost: Decimal
    let tokens: Int
    let style: MenuBarDisplayStyle
    let alertSeverity: AlertSeverity?

    private var iconName: String {
        switch alertSeverity {
        case .exceeded:
            return "exclamationmark.triangle.fill"
        case .critical:
            return "exclamationmark.circle.fill"
        default:
            return "gauge.with.dots.needle.67percent"
        }
    }

    private var formattedTitle: String {
        UsageFormatters.formatMenuBarTitle(cost: cost, tokens: tokens, style: style)
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: iconName)
                .symbolRenderingMode(.hierarchical)
            if style != .iconOnly {
                Text(formattedTitle)
                    .monospacedDigit()
            }
        }
    }
}
