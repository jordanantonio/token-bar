import Foundation

/// Complete precomputed snapshot rendered by the TokenBar dashboard.
public struct DashboardSnapshot: Sendable, Equatable {
    public let timeRange: TimeRange
    public let generatedAt: Date
    public let summary: UsageSummary
    public let todaySummary: UsageSummary
    public let providers: [ProviderUsage]
    public let models: [ModelUsage]
    public let projects: [ProjectUsage]
    public let sessions: [SessionSummary]
    public let dailyBuckets: [DailyUsageBucket]
    public let hourlyBuckets: [HourlyUsageBucket]
    public let burnRate: BurnRateSnapshot
    public let cacheReport: CacheSavingsReport
    public let budgetEvaluation: BudgetEvaluation
    public let spendAnomaly: SpendAnomaly?
    public let totalRecordCount: Int

    public init(
        timeRange: TimeRange,
        generatedAt: Date = Date(),
        summary: UsageSummary,
        todaySummary: UsageSummary,
        providers: [ProviderUsage],
        models: [ModelUsage],
        projects: [ProjectUsage],
        sessions: [SessionSummary] = [],
        dailyBuckets: [DailyUsageBucket],
        hourlyBuckets: [HourlyUsageBucket],
        burnRate: BurnRateSnapshot,
        cacheReport: CacheSavingsReport,
        budgetEvaluation: BudgetEvaluation,
        spendAnomaly: SpendAnomaly? = nil,
        totalRecordCount: Int
    ) {
        self.timeRange = timeRange
        self.generatedAt = generatedAt
        self.summary = summary
        self.todaySummary = todaySummary
        self.providers = providers
        self.models = models
        self.projects = projects
        self.sessions = sessions
        self.dailyBuckets = dailyBuckets
        self.hourlyBuckets = hourlyBuckets
        self.burnRate = burnRate
        self.cacheReport = cacheReport
        self.budgetEvaluation = budgetEvaluation
        self.spendAnomaly = spendAnomaly
        self.totalRecordCount = totalRecordCount
    }

    public static func empty(for range: TimeRange) -> DashboardSnapshot {
        DashboardSnapshot(
            timeRange: range,
            summary: .empty(for: range),
            todaySummary: .empty(for: .today),
            providers: [],
            models: [],
            projects: [],
            sessions: [],
            dailyBuckets: [],
            hourlyBuckets: [],
            burnRate: .zero,
            cacheReport: .empty,
            budgetEvaluation: .empty,
            spendAnomaly: nil,
            totalRecordCount: 0
        )
    }
}

/// High-level coordinator that discovers local log files, parses incremental updates,
/// persists records/offsets, and builds `DashboardSnapshot` views.
public final class UsageCoordinator: @unchecked Sendable {
    public let pricingEngine: PricingEngine
    public let discovery: UsageLogDiscovery
    public let claudeParser: ClaudeCodeLogParser
    public let codexParser: CodexLogParser
    public let offsetCache: ParseOffsetCache
    public let recordStore: UsageRecordStore
    public let aggregator: UsageAggregator
    public let timeSeriesBuilder: TimeSeriesBuilder
    public let burnRateCalculator: BurnRateCalculator
    public let cacheSavingsAnalyzer: CacheSavingsAnalyzer
    public let budgetEvaluator: BudgetEvaluator
    public let anomalyDetector: UsageAnomalyDetector

    public init(
        pricingEngine: PricingEngine = PricingEngine(),
        discovery: UsageLogDiscovery = UsageLogDiscovery(),
        claudeParser: ClaudeCodeLogParser = ClaudeCodeLogParser(),
        codexParser: CodexLogParser = CodexLogParser(),
        offsetCache: ParseOffsetCache = ParseOffsetCache(),
        recordStore: UsageRecordStore = UsageRecordStore(),
        calendar: Calendar = .current
    ) {
        self.pricingEngine = pricingEngine
        self.discovery = discovery
        self.claudeParser = claudeParser
        self.codexParser = codexParser
        self.offsetCache = offsetCache
        self.recordStore = recordStore
        self.aggregator = UsageAggregator(pricingEngine: pricingEngine, calendar: calendar)
        self.timeSeriesBuilder = TimeSeriesBuilder(pricingEngine: pricingEngine, calendar: calendar)
        self.burnRateCalculator = BurnRateCalculator(pricingEngine: pricingEngine, calendar: calendar)
        self.cacheSavingsAnalyzer = CacheSavingsAnalyzer(pricingEngine: pricingEngine)
        self.budgetEvaluator = BudgetEvaluator(pricingEngine: pricingEngine, calendar: calendar)
        self.anomalyDetector = UsageAnomalyDetector()
    }

    /// Scans local log directories for newly appended bytes, parses them incrementally,
    /// and updates the persistent record store and offset cache.
    @discardableResult
    public func refreshFromDisk(preferences: AppPreferences) -> Int {
        let claudeDir = preferences.customClaudeLogPath.flatMap { path -> URL? in
            let trimmed = path.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            return URL(fileURLWithPath: (trimmed as NSString).expandingTildeInPath, isDirectory: true)
        }
        let codexDir = preferences.customCodexLogPath.flatMap { path -> URL? in
            let trimmed = path.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { return nil }
            return URL(fileURLWithPath: (trimmed as NSString).expandingTildeInPath, isDirectory: true)
        }

        let files = discovery.discoverAll(
            claudeDirectory: claudeDir,
            codexDirectory: codexDir,
            enabledProviders: preferences.enabledProviders
        )

        var newlyInserted = 0
        for file in files {
            let cachedOffset = offsetCache.offset(for: file.url)
            if cachedOffset == file.fileSize,
               let cached = offsetCache.entry(for: file.url),
               cached.lastModified == file.modifiedAt {
                continue
            }

            let parser: UsageLogParser = (file.provider == .claudeCode) ? claudeParser : codexParser
            guard let result = try? parser.parseFile(at: file.url, startingAtOffset: cachedOffset) else {
                continue
            }

            if !result.records.isEmpty {
                newlyInserted += recordStore.upsert(result.records)
            }
            offsetCache.update(url: file.url, byteOffset: result.newByteOffset, lastModified: file.modifiedAt)
        }

        let validPaths = Set(files.map { $0.url.standardizedFileURL.path })
        offsetCache.prune(keeping: validPaths)

        try? offsetCache.save()
        if newlyInserted > 0 {
            try? recordStore.save()
        }

        return newlyInserted
    }

    /// Builds a `DashboardSnapshot` from currently stored records (or an explicit record array).
    public func buildSnapshot(
        for timeRange: TimeRange,
        preferences: AppPreferences,
        overrideRecords: [TokenUsageRecord]? = nil,
        referenceDate: Date = Date()
    ) -> DashboardSnapshot {
        let allRecords = (overrideRecords ?? recordStore.allRecords()).filter {
            preferences.enabledProviders.contains($0.provider)
        }

        let scopedRecords = aggregator.filter(records: allRecords, for: timeRange, referenceDate: referenceDate)
        let summary = aggregator.summarize(records: allRecords, for: timeRange, referenceDate: referenceDate)
        let todaySummary = aggregator.summarize(records: allRecords, for: .today, referenceDate: referenceDate)
        let providers = aggregator.providerBreakdown(records: allRecords, for: timeRange, referenceDate: referenceDate)
        let models = aggregator.modelBreakdown(records: allRecords, for: timeRange, referenceDate: referenceDate)
        let projects = aggregator.projectBreakdown(records: allRecords, for: timeRange, referenceDate: referenceDate)
        let sessions = aggregator.sessionBreakdown(records: allRecords, for: timeRange, referenceDate: referenceDate)

        let chartDays: Int = (timeRange == .last7Days) ? 7 : 30
        let dailyBuckets = timeSeriesBuilder.dailyBuckets(for: allRecords, days: chartDays, endingOn: referenceDate)
        let baselineBuckets = timeSeriesBuilder.dailyBuckets(for: allRecords, days: 8, endingOn: referenceDate)
        let hourlyBuckets = timeSeriesBuilder.hourlyBuckets(for: allRecords, on: referenceDate)
        let burnRate = burnRateCalculator.calculate(records: allRecords, referenceDate: referenceDate)
        let cacheReport = cacheSavingsAnalyzer.analyze(records: scopedRecords)
        let budgetEvaluation = budgetEvaluator.evaluate(
            records: allRecords,
            config: preferences.budgetConfig,
            referenceDate: referenceDate
        )
        let spendAnomaly = anomalyDetector.detectSpike(in: baselineBuckets)

        return DashboardSnapshot(
            timeRange: timeRange,
            generatedAt: referenceDate,
            summary: summary,
            todaySummary: todaySummary,
            providers: providers,
            models: models,
            projects: projects,
            sessions: sessions,
            dailyBuckets: dailyBuckets,
            hourlyBuckets: hourlyBuckets,
            burnRate: burnRate,
            cacheReport: cacheReport,
            budgetEvaluation: budgetEvaluation,
            spendAnomaly: spendAnomaly,
            totalRecordCount: allRecords.count
        )
    }

    /// Imports records from JSON or CSV and persists them to the store.
    @discardableResult
    public func importRecords(_ records: [TokenUsageRecord]) throws -> Int {
        let inserted = recordStore.upsert(records)
        try recordStore.save()
        return inserted
    }
}
