import Foundation

/// Built-in pricing catalog for major Anthropic, OpenAI, Codex, and Gemini models.
/// Rates are expressed in USD per 1,000,000 tokens.
public enum PricingCatalog {
    public static let builtInModels: [ModelPricing] = [
        // MARK: - Anthropic / Claude
        ModelPricing(
            modelId: "claude-opus-4-5",
            displayName: "Claude Opus 4.5",
            provider: .claudeCode,
            aliases: ["claude-opus-4-5", "claude-opus-4.5", "claude-4-5-opus"],
            inputPerMillion: Decimal(string: "5.00")!,
            outputPerMillion: Decimal(string: "25.00")!,
            cacheReadPerMillion: Decimal(string: "0.50")!,
            cacheWritePerMillion: Decimal(string: "6.25")!
        ),
        ModelPricing(
            modelId: "claude-opus-4-1",
            displayName: "Claude Opus 4.1",
            provider: .claudeCode,
            aliases: ["claude-opus-4-1", "claude-opus-4-20250514", "claude-opus-4"],
            inputPerMillion: Decimal(string: "15.00")!,
            outputPerMillion: Decimal(string: "75.00")!,
            cacheReadPerMillion: Decimal(string: "1.50")!,
            cacheWritePerMillion: Decimal(string: "18.75")!
        ),
        ModelPricing(
            modelId: "claude-sonnet-4-5",
            displayName: "Claude Sonnet 4.5",
            provider: .claudeCode,
            aliases: ["claude-sonnet-4-5", "claude-sonnet-4.5", "claude-4-5-sonnet", "claude-sonnet-4-20250514", "claude-sonnet-4"],
            inputPerMillion: Decimal(string: "3.00")!,
            outputPerMillion: Decimal(string: "15.00")!,
            cacheReadPerMillion: Decimal(string: "0.30")!,
            cacheWritePerMillion: Decimal(string: "3.75")!
        ),
        ModelPricing(
            modelId: "claude-3-7-sonnet",
            displayName: "Claude 3.7 Sonnet",
            provider: .anthropicAPI,
            aliases: ["claude-3-7-sonnet", "claude-3.7-sonnet", "claude-3-5-sonnet", "claude-3.5-sonnet"],
            inputPerMillion: Decimal(string: "3.00")!,
            outputPerMillion: Decimal(string: "15.00")!,
            cacheReadPerMillion: Decimal(string: "0.30")!,
            cacheWritePerMillion: Decimal(string: "3.75")!
        ),
        ModelPricing(
            modelId: "claude-haiku-4-5",
            displayName: "Claude Haiku 4.5",
            provider: .claudeCode,
            aliases: ["claude-haiku-4-5", "claude-haiku-4.5", "claude-4-5-haiku"],
            inputPerMillion: Decimal(string: "1.00")!,
            outputPerMillion: Decimal(string: "5.00")!,
            cacheReadPerMillion: Decimal(string: "0.10")!,
            cacheWritePerMillion: Decimal(string: "1.25")!
        ),
        ModelPricing(
            modelId: "claude-3-5-haiku",
            displayName: "Claude 3.5 Haiku",
            provider: .anthropicAPI,
            aliases: ["claude-3-5-haiku", "claude-3.5-haiku"],
            inputPerMillion: Decimal(string: "0.80")!,
            outputPerMillion: Decimal(string: "4.00")!,
            cacheReadPerMillion: Decimal(string: "0.08")!,
            cacheWritePerMillion: Decimal(string: "1.00")!
        ),

        // MARK: - OpenAI / Codex
        ModelPricing(
            modelId: "gpt-5-codex",
            displayName: "GPT-5 Codex",
            provider: .codex,
            aliases: ["gpt-5-codex", "gpt-5.1-codex", "gpt-5.2-codex", "codex-1"],
            inputPerMillion: Decimal(string: "1.25")!,
            outputPerMillion: Decimal(string: "10.00")!,
            cacheReadPerMillion: Decimal(string: "0.125")!,
            cacheWritePerMillion: Decimal(string: "1.25")!
        ),
        ModelPricing(
            modelId: "codex-mini-latest",
            displayName: "Codex Mini",
            provider: .codex,
            aliases: ["codex-mini", "codex-mini-latest"],
            inputPerMillion: Decimal(string: "1.50")!,
            outputPerMillion: Decimal(string: "6.00")!,
            cacheReadPerMillion: Decimal(string: "0.375")!,
            cacheWritePerMillion: Decimal(string: "1.50")!
        ),
        ModelPricing(
            modelId: "gpt-5",
            displayName: "GPT-5",
            provider: .openAIAPI,
            aliases: ["gpt-5", "gpt-5-2025"],
            inputPerMillion: Decimal(string: "1.25")!,
            outputPerMillion: Decimal(string: "10.00")!,
            cacheReadPerMillion: Decimal(string: "0.125")!,
            cacheWritePerMillion: Decimal(string: "1.25")!
        ),
        ModelPricing(
            modelId: "gpt-4.1",
            displayName: "GPT-4.1",
            provider: .openAIAPI,
            aliases: ["gpt-4.1", "gpt-4.1-2025"],
            inputPerMillion: Decimal(string: "2.00")!,
            outputPerMillion: Decimal(string: "8.00")!,
            cacheReadPerMillion: Decimal(string: "0.50")!,
            cacheWritePerMillion: Decimal(string: "2.00")!
        ),
        ModelPricing(
            modelId: "gpt-4o",
            displayName: "GPT-4o",
            provider: .openAIAPI,
            aliases: ["gpt-4o", "gpt-4o-2024"],
            inputPerMillion: Decimal(string: "2.50")!,
            outputPerMillion: Decimal(string: "10.00")!,
            cacheReadPerMillion: Decimal(string: "1.25")!,
            cacheWritePerMillion: Decimal(string: "2.50")!
        ),
        ModelPricing(
            modelId: "gpt-4o-mini",
            displayName: "GPT-4o Mini",
            provider: .openAIAPI,
            aliases: ["gpt-4o-mini", "gpt-4.1-mini"],
            inputPerMillion: Decimal(string: "0.15")!,
            outputPerMillion: Decimal(string: "0.60")!,
            cacheReadPerMillion: Decimal(string: "0.075")!,
            cacheWritePerMillion: Decimal(string: "0.15")!
        ),
        ModelPricing(
            modelId: "o3",
            displayName: "OpenAI o3",
            provider: .openAIAPI,
            aliases: ["o3", "o3-2025"],
            inputPerMillion: Decimal(string: "2.00")!,
            outputPerMillion: Decimal(string: "8.00")!,
            cacheReadPerMillion: Decimal(string: "0.50")!,
            cacheWritePerMillion: Decimal(string: "2.00")!
        ),
        ModelPricing(
            modelId: "o3-mini",
            displayName: "OpenAI o3-mini",
            provider: .openAIAPI,
            aliases: ["o3-mini", "o4-mini"],
            inputPerMillion: Decimal(string: "1.10")!,
            outputPerMillion: Decimal(string: "4.40")!,
            cacheReadPerMillion: Decimal(string: "0.275")!,
            cacheWritePerMillion: Decimal(string: "1.10")!
        ),

        // MARK: - Google Gemini
        ModelPricing(
            modelId: "gemini-2.5-pro",
            displayName: "Gemini 2.5 Pro",
            provider: .gemini,
            aliases: ["gemini-2.5-pro", "gemini-2.5-pro-preview", "gemini-pro"],
            inputPerMillion: Decimal(string: "1.25")!,
            outputPerMillion: Decimal(string: "10.00")!,
            cacheReadPerMillion: Decimal(string: "0.3125")!,
            cacheWritePerMillion: Decimal(string: "1.25")!
        ),
        ModelPricing(
            modelId: "gemini-2.5-flash",
            displayName: "Gemini 2.5 Flash",
            provider: .gemini,
            aliases: ["gemini-2.5-flash", "gemini-2.5-flash-preview", "gemini-2.0-flash", "gemini-flash"],
            inputPerMillion: Decimal(string: "0.30")!,
            outputPerMillion: Decimal(string: "2.50")!,
            cacheReadPerMillion: Decimal(string: "0.075")!,
            cacheWritePerMillion: Decimal(string: "0.30")!
        )
    ]
}
