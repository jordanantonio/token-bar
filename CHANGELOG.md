# Changelog

All notable changes to TokenBar are documented in this file.

## [1.0.0] - 2026-08-05

### Added
- `TokenBarCore` SwiftPM library with models, pricing engine, local log parsers, analytics, budgets, and persistence.
- Incremental byte-offset parsers for Claude Code (`~/.claude/projects/**/*.jsonl`) and Codex (`~/.codex/sessions/**/*.jsonl`).
- Exact `Decimal` cost math with fuzzy model matching and prompt-cache savings calculation.
- Daily & monthly budget threshold evaluation (75%, 90%, 100%) with alert cooldown tracking.
- Native macOS 14+ `MenuBarExtra` SwiftUI app with KPI hero cards, Swift Charts trends, provider/model breakdowns, project attribution, and Settings.
- JSON and CSV import/export support.
- `scripts/build-app.sh` app bundler with `LSUIElement = true` and GitHub Actions macOS CI.
