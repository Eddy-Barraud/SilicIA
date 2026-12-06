//
//  AppSettingsStoreTests.swift
//  SilicIATests
//
//  Covers the shared observable settings store: same-instance sharing, automatic
//  persistence, mutual exclusion, and search conversation recording.
//

import XCTest
import Observation
import SwiftData
@testable import SilicIA

@MainActor
final class AppSettingsStoreTests: XCTestCase {

    private var snapshot: AppSettings!

    override func setUp() async throws {
        try await super.setUp()
        #if DEBUG
        FoundationModelAvailability.isTestingOverride = .available
        #endif
        snapshot = AppSettingsStore.shared.settings
    }

    override func tearDown() async throws {
        AppSettingsStore.shared.settings = snapshot
        #if DEBUG
        FoundationModelAvailability.isTestingOverride = nil
        #endif
        try await super.tearDown()
    }

    private final class SendableBox<T>: @unchecked Sendable {
        nonisolated(unsafe) var value: T
        init(_ value: T) { self.value = value }
    }

    func testSingletonObservationPersistenceAndMutualExclusion() throws {
        XCTAssertTrue(AppSettingsStore.shared === AppSettingsStore.shared)

        let fired = SendableBox(false)
        withObservationTracking {
            _ = AppSettingsStore.shared.settings
        } onChange: {
            fired.value = true
        }
        AppSettingsStore.shared.settings.language =
            AppSettingsStore.shared.settings.language == .french ? .english : .french
        XCTAssertTrue(fired.value, "Mutating settings should notify observation trackers")

        // Automatic persistence and in-memory bounds clamping (including 0 = fast excerpts-only mode)
        AppSettingsStore.shared.settings.temperature = 0.77
        AppSettingsStore.shared.settings.maxDuckDuckGoResults = 0
        AppSettingsStore.shared.settings.save()

        let reloaded = AppSettings.load()
        XCTAssertEqual(reloaded.temperature, 0.77, accuracy: 0.0001)
        XCTAssertEqual(reloaded.maxDuckDuckGoResults, 0)
        XCTAssertTrue(reloaded.isFastInternetSearchEnabled)

        // Multi-source selection: Wiki and Web can be active simultaneously; Offline disables both
        var settings = AppSettings()
        XCTAssertTrue(settings.useWikipedia)
        XCTAssertFalse(settings.useDuckDuckGo)
        XCTAssertFalse(settings.isOffline)

        settings.toggleSource(.web)
        XCTAssertTrue(settings.useDuckDuckGo)
        XCTAssertTrue(settings.useWikipedia)
        XCTAssertTrue(settings.isSourceActive(.web))
        XCTAssertTrue(settings.isSourceActive(.wiki))
        XCTAssertFalse(settings.isSourceActive(.offline))

        settings.maxDuckDuckGoResults = 0
        settings.maxWikipediaResults = 3
        XCTAssertEqual(settings.effectiveMaxSearchResults, AppSettings.fastDuckDuckGoExcerptLimit + 3)

        settings.toggleSource(.offline)
        XCTAssertFalse(settings.useDuckDuckGo)
        XCTAssertFalse(settings.useWikipedia)
        XCTAssertTrue(settings.isOffline)
        XCTAssertTrue(settings.isSourceActive(.offline))
        XCTAssertEqual(settings.effectiveMaxSearchResults, 0)

        // Toggling off the last active source returns to Offline
        settings.toggleSource(.web)
        XCTAssertTrue(settings.useDuckDuckGo)
        XCTAssertFalse(settings.useWikipedia)
        XCTAssertEqual(settings.effectiveMaxSearchResults, AppSettings.fastDuckDuckGoExcerptLimit)
        settings.toggleSource(.web)
        XCTAssertTrue(settings.isOffline)

        // Decoding settings with both sources enabled preserves both
        let dualJSON = #"{"useDuckDuckGo": true, "useWikipedia": true, "maxDuckDuckGoResults": 0}"#.data(using: .utf8)!
        let decoded = try JSONDecoder().decode(AppSettings.self, from: dualJSON)
        XCTAssertTrue(decoded.useDuckDuckGo)
        XCTAssertTrue(decoded.useWikipedia)
        XCTAssertEqual(decoded.maxDuckDuckGoResults, 0)
        XCTAssertTrue(decoded.isFastInternetSearchEnabled)
    }

    func testSearchRegistersConversationInHistoricDataAndDefaults() throws {
        let container = try ModelContainer(
            for: Conversation.self, Message.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let chatService = ChatService()
        chatService.modelContext = context

        // Register a search query and answer
        chatService.startConversationFromSearch(
            query: "What is SwiftData?",
            answer: "SwiftData is Apple's modern persistence framework.",
            citations: "https://developer.apple.com"
        )

        let descriptor = FetchDescriptor<Conversation>()
        let conversations = try context.fetch(descriptor)
        XCTAssertEqual(conversations.count, 1)
        let messages = conversations[0].messages.sorted { $0.timestamp < $1.timestamp }
        XCTAssertEqual(messages.count, 2)
        XCTAssertEqual(messages[0].content, "What is SwiftData?")
        XCTAssertEqual(messages[1].content, "SwiftData is Apple's modern persistence framework.")

        // Deduplication: calling again with same exchange does not duplicate
        chatService.startConversationFromSearch(
            query: "What is SwiftData?",
            answer: "SwiftData is Apple's modern persistence framework.",
            citations: "https://developer.apple.com"
        )
        let reloaded = try context.fetch(descriptor)
        XCTAssertEqual(reloaded.count, 1)

        // Default settings verification
        let defaults = AppSettings()
        XCTAssertTrue(defaults.useWikipedia)
        XCTAssertFalse(defaults.useDuckDuckGo)
        XCTAssertEqual(defaults.outputProfileKind, .standard)
        XCTAssertTrue(defaults.isReaderViewAndSummaryEnabled)
        XCTAssertEqual(defaults.fontSizeAdjustmentPercent, 0)
        XCTAssertEqual(defaults.fontScaleFactor, 1.0, accuracy: 0.0001)
        XCTAssertEqual(defaults.formattedFontSizeAdjustment, "0%")

        // Font size clamping & persistence (-20% to +50%)
        var fontSettings = AppSettings()
        fontSettings.fontSizeAdjustmentPercent = -40
        XCTAssertEqual(fontSettings.fontSizeAdjustmentPercent, -20)
        XCTAssertEqual(fontSettings.fontScaleFactor, 0.80, accuracy: 0.0001)
        XCTAssertEqual(fontSettings.formattedFontSizeAdjustment, "-20%")

        fontSettings.fontSizeAdjustmentPercent = 90
        XCTAssertEqual(fontSettings.fontSizeAdjustmentPercent, 50)
        XCTAssertEqual(fontSettings.fontScaleFactor, 1.50, accuracy: 0.0001)
        XCTAssertEqual(fontSettings.formattedFontSizeAdjustment, "+50%")

        AppSettingsStore.shared.settings.fontSizeAdjustmentPercent = 25
        AppSettingsStore.shared.settings.save()
        let reloadedFont = AppSettings.load()
        XCTAssertEqual(reloadedFont.fontSizeAdjustmentPercent, 25)
        XCTAssertEqual(reloadedFont.fontScaleFactor, 1.25, accuracy: 0.0001)

        // Legacy JSON without fontSizeAdjustmentPercent defaults cleanly to 0
        let legacyFontJSON = #"{"useWikipedia": true}"#.data(using: .utf8)!
        let decodedLegacyFont = try JSONDecoder().decode(AppSettings.self, from: legacyFontJSON)
        XCTAssertEqual(decodedLegacyFont.fontSizeAdjustmentPercent, 0)
    }
}
