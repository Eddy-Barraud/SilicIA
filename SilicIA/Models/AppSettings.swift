//
//  AppSettings.swift
//  SilicIA
//
//

import Foundation
import CoreGraphics
import NaturalLanguage

/// Supported output languages for generated model responses.
nonisolated enum ModelLanguage: String, CaseIterable, Codable, Sendable {
    case french = "French"
    case english = "English"
    case spanish = "Spanish"

    var code: String {
        switch self {
        case .english: return "en"
        case .french: return "fr"
        case .spanish: return "es"
        }
    }

    var nlLanguage: NLLanguage {
        switch self {
        case .english: return .english
        case .french: return .french
        case .spanish: return .spanish
        }
    }

    static func systemPreferred(preferredLanguages: [String] = Locale.preferredLanguages) -> ModelLanguage {
        for identifier in preferredLanguages {
            let lowered = identifier.lowercased()
            if lowered.hasPrefix("fr") { return .french }
            if lowered.hasPrefix("es") { return .spanish }
            if lowered.hasPrefix("en") { return .english }
        }
        return .english
    }
}

/// Source backend used when Wikipedia search is enabled.
nonisolated enum WikipediaSource: String, CaseIterable, Codable, Sendable {
    case online = "online"
    case wikiFast = "wiki_fast"
}

/// Context source options for searches and chat (`Offline`, `Wiki`, `Web`).
/// `Wiki` and `Web` can be enabled independently or simultaneously; `Offline` disables both.
nonisolated enum ContextSourceKind: String, CaseIterable, Identifiable, Codable, Sendable {
    case offline = "Offline"
    case wiki = "Wiki"
    case web = "Web"

    var id: String { rawValue }

    var displayName: String {
        rawValue
    }

    var systemImage: String {
        switch self {
        case .offline: return "wifi.slash"
        case .wiki: return "book.closed"
        case .web: return "globe"
        }
    }
}

/// User-configurable settings controlling search and summary behavior.
struct AppSettings: Codable, Equatable {
    var maxDuckDuckGoResults: Int = 2 {
        didSet {
            let clamped = min(max(maxDuckDuckGoResults, Self.maxDuckDuckGoResultsRange.lowerBound), Self.maxDuckDuckGoResultsRange.upperBound)
            if maxDuckDuckGoResults != clamped {
                maxDuckDuckGoResults = clamped
            }
        }
    }
    var maxWikipediaResults: Int = 2 {
        didSet {
            let clamped = min(max(maxWikipediaResults, Self.maxWikipediaResultsRange.lowerBound), Self.maxWikipediaResultsRange.upperBound)
            if maxWikipediaResults != clamped {
                maxWikipediaResults = clamped
            }
        }
    }
    var totalTokensBudget: Int = TokenBudgeting.OutputProfileKind.standard.implicitTotalTokensBudget
    var maxResponseTokens: Int = TokenBudgeting.OutputProfileKind.standard.implicitResponseTokens
    var temperature: Double = 0.7 {
        didSet {
            let clamped = min(max(temperature, Self.temperatureRange.lowerBound), Self.temperatureRange.upperBound)
            if temperature != clamped {
                temperature = clamped
            }
        }
    }
    var maxContextTokens: Int = TokenBudgeting.OutputProfileKind.standard.implicitContextTokens
    private var _isReaderViewAndSummaryEnabled: Bool = true
    var isReaderViewAndSummaryEnabled: Bool {
        get {
            guard FoundationModelAvailability.check().isAvailable else { return false }
            return _isReaderViewAndSummaryEnabled
        }
        set {
            _isReaderViewAndSummaryEnabled = newValue
        }
    }
    /// Compatibility alias for isReaderViewAndSummaryEnabled
    var isWebSummariesEnabled: Bool {
        get { isReaderViewAndSummaryEnabled }
        set { isReaderViewAndSummaryEnabled = newValue }
    }
    var useDuckDuckGo: Bool = false
    var useWikipedia: Bool = true
    var wikipediaSource: WikipediaSource = .wikiFast
    var language: ModelLanguage = .systemPreferred()
    var fontSizeAdjustmentPercent: Int = 0 {
        didSet {
            let clamped = min(
                max(fontSizeAdjustmentPercent, Self.fontSizeAdjustmentPercentRange.lowerBound),
                Self.fontSizeAdjustmentPercentRange.upperBound
            )
            if fontSizeAdjustmentPercent != clamped {
                fontSizeAdjustmentPercent = clamped
            }
        }
    }

    /// Multiplier derived from `fontSizeAdjustmentPercent` (0.80 at -20% up to 1.50 at +50%).
    var fontScaleFactor: CGFloat {
        1.0 + CGFloat(fontSizeAdjustmentPercent) / 100.0
    }

    /// Human-readable signed percentage string for UI display (e.g. `-20%`, `0%`, `+50%`).
    var formattedFontSizeAdjustment: String {
        fontSizeAdjustmentPercent > 0 ? "+\(fontSizeAdjustmentPercent)%" : "\(fontSizeAdjustmentPercent)%"
    }

    /// True when internet search runs in fast excerpts-only mode (0 full webpages downloaded/scraped).
    var isFastInternetSearchEnabled: Bool {
        maxDuckDuckGoResults == 0
    }

    /// True when both Wiki and Web context sources are disabled.
    var isOffline: Bool {
        !useDuckDuckGo && !useWikipedia
    }

    /// Returns whether a given top-bar/settings source button is currently active.
    func isSourceActive(_ source: ContextSourceKind) -> Bool {
        switch source {
        case .offline: return isOffline
        case .wiki: return useWikipedia
        case .web: return useDuckDuckGo
        }
    }

    /// Applies a button tap for one of the three independent source buttons:
    /// - `.offline`: disables both Wiki and Web.
    /// - `.wiki`: toggles Wikipedia independently (can be active alongside Web; toggling off the last active source returns to Offline).
    /// - `.web`: toggles DuckDuckGo independently (can be active alongside Wiki; toggling off the last active source returns to Offline).
    mutating func toggleSource(_ source: ContextSourceKind) {
        switch source {
        case .offline:
            useDuckDuckGo = false
            useWikipedia = false
        case .wiki:
            useWikipedia.toggle()
        case .web:
            useDuckDuckGo.toggle()
        }
    }

    /// Active reasoning / output profile level (`Concise`, `Standard`, `Detailed`).
    /// Setting this updates `maxResponseTokens`, `maxContextTokens`, and `totalTokensBudget`
    /// to the level's implicit input/output token budgets.
    var outputProfileKind: TokenBudgeting.OutputProfileKind {
        get {
            TokenBudgeting.outputProfile(forResponseTokens: maxResponseTokens).kind
        }
        set {
            applyOutputProfile(newValue)
        }
    }

    mutating func applyOutputProfile(_ kind: TokenBudgeting.OutputProfileKind) {
        maxResponseTokens = kind.implicitResponseTokens
        maxContextTokens = kind.implicitContextTokens
        totalTokensBudget = kind.implicitTotalTokensBudget
    }

    /// Combined per-search result cap exposed for callers that still need a single number
    /// (e.g. results display limit, scraping cap).
    var maxSearchResults: Int { maxDuckDuckGoResults + maxWikipediaResults }

    /// Effective result cap across currently enabled sources, accounting for fast excerpts-only mode.
    var effectiveMaxSearchResults: Int {
        let ddg = useDuckDuckGo ? (isFastInternetSearchEnabled ? Self.fastDuckDuckGoExcerptLimit : maxDuckDuckGoResults) : 0
        let wiki = useWikipedia ? maxWikipediaResults : 0
        return ddg + wiki
    }

    private static let storageKey = "SilicIA.AppSettings"
    private static let defaultSettings = AppSettings()

    private enum CodingKeys: String, CodingKey {
        case maxDuckDuckGoResults
        case maxWikipediaResults
        case totalTokensBudget
        case maxResponseTokens
        case temperature
        case maxContextTokens
        case isReaderViewAndSummaryEnabled
        case isWebSummariesEnabled
        case useDuckDuckGo
        case useWikipedia
        case wikipediaSource
        case language
        case fontSizeAdjustmentPercent
    }

    private enum LegacyCodingKeys: String, CodingKey {
        case maxContextWords
        case maxScrapingCharacters
        case maxSearchResults
    }

    init() {}

    /// Loads settings from UserDefaults and falls back to defaults if unavailable.
    static func load() -> AppSettings {
        guard let data = UserDefaults.standard.data(forKey: storageKey) else {
            return AppSettings().normalized()
        }

        do {
            return try JSONDecoder().decode(AppSettings.self, from: data).normalized()
        } catch {
            return AppSettings().normalized()
        }
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let legacyContainer = try decoder.container(keyedBy: LegacyCodingKeys.self)

        if let storedDDG = try container.decodeIfPresent(Int.self, forKey: .maxDuckDuckGoResults) {
            maxDuckDuckGoResults = storedDDG
        } else if let legacyTotal = try legacyContainer.decodeIfPresent(Int.self, forKey: .maxSearchResults) {
            // Pre-Task-6 builds had a single combined cap; keep it for DDG.
            maxDuckDuckGoResults = legacyTotal
        } else {
            maxDuckDuckGoResults = Self.defaultSettings.maxDuckDuckGoResults
        }
        maxWikipediaResults = try container.decodeIfPresent(Int.self, forKey: .maxWikipediaResults)
            ?? Self.defaultSettings.maxWikipediaResults

        totalTokensBudget = try container.decodeIfPresent(Int.self, forKey: .totalTokensBudget)
            ?? Self.defaultSettings.totalTokensBudget
        maxResponseTokens = try container.decodeIfPresent(Int.self, forKey: .maxResponseTokens)
            ?? Self.defaultSettings.maxResponseTokens
        temperature = try container.decodeIfPresent(Double.self, forKey: .temperature)
            ?? Self.defaultSettings.temperature
        if let readerAndSummary = try container.decodeIfPresent(Bool.self, forKey: .isReaderViewAndSummaryEnabled) {
            isReaderViewAndSummaryEnabled = readerAndSummary
        } else if let legacyWebSummaries = try container.decodeIfPresent(Bool.self, forKey: .isWebSummariesEnabled) {
            isReaderViewAndSummaryEnabled = legacyWebSummaries
        } else {
            isReaderViewAndSummaryEnabled = Self.defaultSettings.isReaderViewAndSummaryEnabled
        }
        useDuckDuckGo = try container.decodeIfPresent(Bool.self, forKey: .useDuckDuckGo)
            ?? Self.defaultSettings.useDuckDuckGo
        useWikipedia = try container.decodeIfPresent(Bool.self, forKey: .useWikipedia)
            ?? Self.defaultSettings.useWikipedia
        wikipediaSource = try container.decodeIfPresent(WikipediaSource.self, forKey: .wikipediaSource)
            ?? Self.defaultSettings.wikipediaSource
        language = try container.decodeIfPresent(ModelLanguage.self, forKey: .language)
            ?? Self.defaultSettings.language
        fontSizeAdjustmentPercent = try container.decodeIfPresent(Int.self, forKey: .fontSizeAdjustmentPercent)
            ?? Self.defaultSettings.fontSizeAdjustmentPercent

        if let storedContextTokens = try container.decodeIfPresent(Int.self, forKey: .maxContextTokens) {
            maxContextTokens = storedContextTokens
        } else if let storedContextWords = try legacyContainer.decodeIfPresent(Int.self, forKey: .maxContextWords) {
            maxContextTokens = max(1, TokenBudgeting.estimatedTokens(forApproxWords: storedContextWords))
        } else if let legacyScrapeCharacters = try legacyContainer.decodeIfPresent(Int.self, forKey: .maxScrapingCharacters) {
            // Preserve user intent from older builds where context was configured in characters.
            maxContextTokens = max(1, legacyScrapeCharacters / TokenBudgeting.avgCharsPerToken)
        } else {
            maxContextTokens = Self.defaultSettings.maxContextTokens
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(maxDuckDuckGoResults, forKey: .maxDuckDuckGoResults)
        try container.encode(maxWikipediaResults, forKey: .maxWikipediaResults)
        try container.encode(totalTokensBudget, forKey: .totalTokensBudget)
        try container.encode(maxResponseTokens, forKey: .maxResponseTokens)
        try container.encode(temperature, forKey: .temperature)
        try container.encode(maxContextTokens, forKey: .maxContextTokens)
        try container.encode(isReaderViewAndSummaryEnabled, forKey: .isReaderViewAndSummaryEnabled)
        try container.encode(isReaderViewAndSummaryEnabled, forKey: .isWebSummariesEnabled)
        try container.encode(useDuckDuckGo, forKey: .useDuckDuckGo)
        try container.encode(useWikipedia, forKey: .useWikipedia)
        try container.encode(wikipediaSource, forKey: .wikipediaSource)
        try container.encode(language, forKey: .language)
        try container.encode(fontSizeAdjustmentPercent, forKey: .fontSizeAdjustmentPercent)
    }

    /// Persists settings in UserDefaults for future launches.
    func save() {
        do {
            let data = try JSONEncoder().encode(normalized())
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        } catch {
            #if DEBUG
            print("[AppSettings] Failed to save settings: \(error)")
            #endif
        }
    }

    // Value ranges for validation
    static let maxDuckDuckGoResultsRange = 0...12
    static let fastDuckDuckGoExcerptLimit = 10
    static let maxWikipediaResultsRange = 2...12
    /// Combined per-search cap derived from per-source ranges; used by callers that need a
    /// merged limit (e.g. clamping legacy `maxWebResults` style parameters).
    static let maxSearchResultsRange = 2...40
    static let defaultTotalTokensBudget = 2700
    static let totalTokensBudgetRange = 1000...4000
    static var totalTokensBudget: Int { defaultTotalTokensBudget }
    static let maxResponseTokensRange = 250...3500
    static let temperatureRange = 0.3...1.0
    static let maxContextTokensRange = 250...3500
    static let fontSizeAdjustmentPercentRange = -20...50

    /// Re-allocates response and context tokens proportionately when the total token budget changes.
    mutating func setTotalTokensBudget(_ newTotal: Int) {
        let clampedTotal = min(max(newTotal, Self.totalTokensBudgetRange.lowerBound), Self.totalTokensBudgetRange.upperBound)
        guard clampedTotal != totalTokensBudget else { return }
        let oldTotal = Double(max(1, totalTokensBudget))
        let responseRatio = Double(maxResponseTokens) / oldTotal
        totalTokensBudget = clampedTotal
        let rawResponse = Int(round(Double(clampedTotal) * responseRatio))
        let minResp = Self.maxResponseTokensRange.lowerBound
        let maxResp = max(minResp, clampedTotal - Self.maxContextTokensRange.lowerBound)
        maxResponseTokens = min(max(rawResponse, minResp), maxResp)
        maxContextTokens = max(Self.maxContextTokensRange.lowerBound, clampedTotal - maxResponseTokens)
    }

    static func maxAllowedContextTokens(forResponseTokens responseTokens: Int, totalBudget: Int = defaultTotalTokensBudget) -> Int {
        let clampedResponse = min(max(responseTokens, maxResponseTokensRange.lowerBound), maxResponseTokensRange.upperBound)
        return max(maxContextTokensRange.lowerBound, totalBudget - clampedResponse)
    }

    private func normalized() -> AppSettings {
        var copy = self
        copy.totalTokensBudget = min(max(copy.totalTokensBudget, Self.totalTokensBudgetRange.lowerBound), Self.totalTokensBudgetRange.upperBound)
        copy.maxDuckDuckGoResults = min(max(copy.maxDuckDuckGoResults, Self.maxDuckDuckGoResultsRange.lowerBound), Self.maxDuckDuckGoResultsRange.upperBound)
        copy.maxWikipediaResults = min(max(copy.maxWikipediaResults, Self.maxWikipediaResultsRange.lowerBound), Self.maxWikipediaResultsRange.upperBound)

        let maxAllowedResponse = max(Self.maxResponseTokensRange.lowerBound, copy.totalTokensBudget - Self.maxContextTokensRange.lowerBound)
        let responseUpper = min(Self.maxResponseTokensRange.upperBound, maxAllowedResponse)
        copy.maxResponseTokens = min(max(copy.maxResponseTokens, Self.maxResponseTokensRange.lowerBound), responseUpper)
        let maxAllowedContext = max(Self.maxContextTokensRange.lowerBound, copy.totalTokensBudget - copy.maxResponseTokens)
        copy.maxContextTokens = min(max(copy.maxContextTokens, Self.maxContextTokensRange.lowerBound), maxAllowedContext)

        copy.temperature = min(max(copy.temperature, Self.temperatureRange.lowerBound), Self.temperatureRange.upperBound)
        copy.fontSizeAdjustmentPercent = min(
            max(copy.fontSizeAdjustmentPercent, Self.fontSizeAdjustmentPercentRange.lowerBound),
            Self.fontSizeAdjustmentPercentRange.upperBound
        )
        if !FoundationModelAvailability.check().isAvailable {
            copy.isReaderViewAndSummaryEnabled = false
        }
        return copy
    }
}
