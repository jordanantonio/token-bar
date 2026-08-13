# TokenBar

A native macOS menu bar app built with **SwiftUI** and **Swift Charts** to track AI token usage, prompt-cache savings, burn rate, and spending budgets across **Claude Code**, **OpenAI Codex**, **Anthropic API**, **OpenAI API**, and **Gemini**.

---

## Features

- **Live Menu Bar Status**: View real-time spend and token totals directly in your macOS menu bar (`$4.82 · 1.2M`, cost-only, tokens-only, or compact icon).
- **Zero-Config Local Log Parsing**:
  - Automatically watches `~/.claude/projects/**/*.jsonl` for Claude Code transcripts.
  - Automatically watches `~/.codex/sessions/**/*.jsonl` for Codex CLI usage events.
  - Incremental byte-offset caching (`ParseOffsetCache`) ensures fast, low-CPU refreshes.
- **Exact `Decimal` Pricing Engine**:
  - Up-to-date per-million input, output, cache-read, and cache-write rates for Claude Opus/Sonnet/Haiku, GPT-5/Codex/GPT-4o/o3, and Gemini Pro/Flash.
  - Fuzzy model-name matching (handles dated snapshots & provider prefixes) plus custom rate overrides.
- **Prompt-Cache Savings Analyzer**: Calculates your cache hit ratio, gross savings, cache-write overhead, and net USD saved.
- **Burn Rate & Monthly Projections**: Rolling hourly spend velocity (`$/hr`) and projected monthly spend based on month-to-date pacing.
- **Budgets & Threshold Alerts**: Configurable daily and monthly cost/token limits with warning (75%), critical (90%), and exceeded (100%) states plus cooldown tracking.
- **Session Inspector**: Browse recent Claude Code and Codex sessions with duration, tokens, and cost per session.
- **Spend Spike Detection**: Get a warning when today's spend is well above your recent daily average.
- **Per-Project Attribution**: See which repositories consume the most tokens and which models they use.
- **Import / Export**: Import custom usage logs or export your full history as JSON or RFC-4180 CSV.

---

## Architecture

TokenBar is organized as a Swift Package Manager project targeting **macOS 14+**:

```text
TokenBar/
├── Package.swift
├── Resources/
│   └── Info.plist                  # LSUIElement = true (menu-bar-only, no Dock icon)
├── scripts/
│   └── build-app.sh                # Builds release binary and packages dist/TokenBar.app
├── Sources/
│   ├── TokenBarCore/               # 100% UI-independent library target
│   │   ├── Models/                 # Provider, TokenUsageRecord, UsageSummary, BudgetConfig
│   │   ├── Pricing/                # ModelPricing, PricingCatalog, PricingEngine
│   │   ├── Parsers/                # ClaudeCodeLogParser, CodexLogParser, ManualUsageImporter
│   │   ├── Analytics/              # UsageAggregator, TimeSeriesBuilder, BurnRateCalculator, CacheSavingsAnalyzer
│   │   ├── Budgets/                # BudgetEvaluator, AlertCooldownTracker
│   │   ├── Storage/                # ParseOffsetCache, UsageRecordStore, AppPreferences
│   │   ├── Formatting/             # UsageFormatters
│   │   └── UsageCoordinator.swift
│   └── TokenBarApp/                # SwiftUI MenuBarExtra app
│       ├── TokenBarApp.swift
│       ├── ViewModels/             # UsageViewModel
│       └── Views/                  # DashboardView, KPIHeroGridView, UsageChartView, BreakdownListView, ...
└── Tests/
    └── TokenBarCoreTests/          # Comprehensive XCTest suite
```

---

## Requirements

- macOS 14.0 (Sonoma) or later
- Swift 5.9+ (Xcode 15+ or Swift Command Line Tools)

---

## Building & Running

### Run in Development

```bash
swift build
swift run TokenBar
```

### Build & Package `TokenBar.app`

```bash
./scripts/build-app.sh
open dist/TokenBar.app
```

To install permanently, drag `dist/TokenBar.app` into `/Applications`.

### Run Unit Tests

```bash
swift test
```

---

## License

Released under the [MIT License](LICENSE).
