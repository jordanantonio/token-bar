# Contributing to TokenBar

Contributions are welcome! Whether you're adding new model pricing rates, supporting additional AI coding CLI log formats, or improving the macOS menu bar UI, please follow these steps:

1. Fork the repository and create a feature branch from `main`.
2. Keep business logic inside `TokenBarCore` so it remains 100% unit-testable without UI dependencies.
3. Add or update unit tests in `Tests/TokenBarCoreTests/`.
4. Verify everything compiles and passes locally:
   ```bash
   swift build
   swift test
   ```
5. Open a pull request describing your changes clearly.

## Adding Model Pricing Rates

To add a new model or update pricing:
- Edit `Sources/TokenBarCore/Pricing/PricingCatalog.swift`.
- Add test coverage in `Tests/TokenBarCoreTests/PricingTests.swift`.
