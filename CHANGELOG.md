# Changelog

All notable changes to TokenBar are documented in this file.

## [1.1.0] - 2026-08-14

### Added
- Sessions tab listing recent coding-agent sessions with project, model, duration, tokens, and cost.
- Daily spend spike detection (`UsageAnomalyDetector`) with a warning banner on the Overview tab.
- `GenericAPILogParser` in `TokenBarCore` for Anthropic, OpenAI, and Gemini API JSONL logs.

## [1.0.0] - 2026-08-05

### Added
- `TokenBarCore` SwiftPM library with models, pricing engine, local log parsers, analytics, budgets, and persistence.
- Incremental byte-offset parsers for Claude Code (`~/.claude/projects/**/*.jsonl`) and Codex (`~/.codex/sessions/**/*.jsonl`).
- Exact `Decimal` cost math with fuzzy model matching and prompt-cache savings calculation.
- Daily & monthly budget threshold evaluation (75%, 90%, 100%) with alert cooldown tracking.
- Native macOS 14+ `MenuBarExtra` SwiftUI app with KPI hero cards, Swift Charts trends, provider/model breakdowns, project attribution, and Settings.
- JSON and CSV import/export support.
- `scripts/build-app.sh` app bundler with `LSUIElement = true` and GitHub Actions macOS CI.
