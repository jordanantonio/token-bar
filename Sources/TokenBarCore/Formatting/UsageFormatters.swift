import Foundation

/// Human-friendly formatting utilities for token counts, USD costs, percentages, and menu bar titles.
public enum UsageFormatters {
    /// Formats a token count into a compact human-readable string (e.g., `850`, `320K`, `1.4M`, `2.1B`).
    public static func formatTokens(_ count: Int) -> String {
        let absCount = abs(count)
        let sign = count < 0 ? "-" : ""

        switch absCount {
        case 0..<1_000:
            return "\(sign)\(absCount)"
        case 1_000..<1_000_000:
            let value = Double(absCount) / 1_000.0
            return "\(sign)\(formatCompactDecimal(value))K"
        case 1_000_000..<1_000_000_000:
            let value = Double(absCount) / 1_000_000.0
            return "\(sign)\(formatCompactDecimal(value))M"
        default:
            let value = Double(absCount) / 1_000_000_000.0
            return "\(sign)\(formatCompactDecimal(value))B"
        }
    }

    /// Formats a `Decimal` USD amount cleanly (`$0.00`, `$0.004`, `$4.82`, `$1,240.50`).
    public static func formatCost(_ cost: Decimal) -> String {
        let doubleValue = NSDecimalNumber(decimal: cost).doubleValue
        if doubleValue == 0 {
            return "$0.00"
        }
        let absVal = abs(doubleValue)
        let sign = doubleValue < 0 ? "-" : ""

        if absVal < 0.01 {
            return String(format: "%@$%.4f", sign, absVal)
        }
        if absVal < 1_000 {
            return String(format: "%@$%.2f", sign, absVal)
        }

        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.currencySymbol = "$"
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter.string(from: NSDecimalNumber(decimal: cost)) ?? String(format: "%@$%.2f", sign, absVal)
    }

    /// Formats a ratio (`0.0 ... 1.0`) as a whole-number percentage (e.g., `64%`).
    public static func formatPercent(_ ratio: Double) -> String {
        let clamped = max(0, ratio)
        return "\(Int((clamped * 100).rounded()))%"
    }

    /// Builds the menu bar title string for the selected `MenuBarDisplayStyle`.
    public static func formatMenuBarTitle(
        cost: Decimal,
        tokens: Int,
        style: MenuBarDisplayStyle
    ) -> String {
        switch style {
        case .costAndTokens:
            return "\(formatCost(cost)) · \(formatTokens(tokens))"
        case .costOnly:
            return formatCost(cost)
        case .tokensOnly:
            return formatTokens(tokens)
        case .iconOnly:
            return ""
        }
    }

    private static func formatCompactDecimal(_ value: Double) -> String {
        if value >= 100 {
            return String(format: "%.0f", value)
        }
        let formatted = String(format: "%.1f", value)
        if formatted.hasSuffix(".0") {
            return String(formatted.dropLast(2))
        }
        return formatted
    }
}
