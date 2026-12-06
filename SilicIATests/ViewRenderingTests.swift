//
//  ViewRenderingTests.swift
//  SilicIATests
//
//  Smoke tests that each top-level view actually builds its `body` without
//  crashing. We host the view in an NSHostingController and force a layout
//  pass — this evaluates the SwiftUI body graph for real (catching
//  force-unwraps, missing environment, type-check explosions, etc.), which
//  a plain value-construction check would not.
//
//  macOS-only: the test bundle runs on the macOS SDK and uses AppKit's
//  hosting controller. Views are given an in-memory SwiftData container so
//  `@Environment(\.modelContext)` / `@Query` resolve.
//

#if os(macOS)
import XCTest
import SwiftUI
import SwiftData
import AppKit
@testable import SilicIA

@MainActor
final class ViewRenderingTests: XCTestCase {

    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: Conversation.self, Message.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    /// Hosts `view`, forces `body` evaluation + a layout pass, and asserts
    /// the hierarchy materialised. Reaching the end without a crash is the
    /// real assertion.
    private func assertRenders<V: View>(
        _ view: V,
        size: NSSize = NSSize(width: 420, height: 840),
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let host = NSHostingController(rootView: view)
        let rootView = host.view              // forces loadView → body evaluation
        rootView.frame = NSRect(origin: .zero, size: size)
        rootView.layoutSubtreeIfNeeded()
        XCTAssertNotNil(rootView, file: file, line: line)
    }

    func testMainViewsRenderWithoutCrashing() throws {
        let container = try makeContainer()
        assertRenders(
            ContentView(
                sharedURLs: .constant([]),
                sharedPDFs: .constant([]),
                sharedImages: .constant([]),
                pendingSearchQuery: .constant(nil)
            )
            .modelContainer(container)
        )
        assertRenders(
            SearchView(chatService: ChatService())
                .modelContainer(container)
        )
        assertRenders(
            ChatView(
                sharedURLs: .constant([]),
                sharedPDFs: .constant([]),
                sharedImages: .constant([]),
                chatService: ChatService()
            )
            .modelContainer(container)
        )
        assertRenders(
            ConversationsListView(
                onLoadConversation: { _ in },
                onDismiss: {}
            )
            .modelContainer(container)
        )
        assertRenders(SharedSettingsView(isPresented: .constant(true)))
        assertRenders(SharedTopBarView(onNew: {}, onHistory: {}, onSettings: {}))
        assertRenders(SourceToggleButtons())
        assertRenders(ModelAvailabilityNotice(reason: .notEnabled, language: .english))

        let originalSettings = AppSettingsStore.shared.settings
        defer { AppSettingsStore.shared.settings = originalSettings }

        // Offline state
        AppSettingsStore.shared.settings.useDuckDuckGo = false
        AppSettingsStore.shared.settings.useWikipedia = false
        assertRenders(SharedSettingsView(isPresented: .constant(true)))
        assertRenders(SourceToggleButtons())

        // Both Wiki and Web active + fast mode (0 webpages)
        AppSettingsStore.shared.settings.useDuckDuckGo = true
        AppSettingsStore.shared.settings.useWikipedia = true
        AppSettingsStore.shared.settings.maxDuckDuckGoResults = 0
        assertRenders(SharedSettingsView(isPresented: .constant(true)))
        assertRenders(SourceToggleButtons())
    }

    func testStreamingAndLocalizedViewsRender() throws {
        // Progressive LaTeX rendering in mid-stream and complete states
        assertRenders(
            StreamingLaTeXText(
                text: "The solution is $x = 1$. Next we compute \\[ y = 2 \\] and",
                isStreaming: true
            )
        )
        assertRenders(
            StreamingLaTeXText(
                text: "The solution is $x = 1$. The total is $5.00.",
                isStreaming: false
            )
        )

        // Localized tabs across all supported languages
        let container = try makeContainer()
        let original = AppSettingsStore.shared.settings
        defer { AppSettingsStore.shared.settings = original }

        for language in ModelLanguage.allCases {
            AppSettingsStore.shared.settings.language = language
            assertRenders(
                ContentView(
                    sharedURLs: .constant([]),
                    sharedPDFs: .constant([]),
                    sharedImages: .constant([]),
                    pendingSearchQuery: .constant(nil)
                )
                .modelContainer(container)
            )
        }
    }

    func testMacOSLandscapeThresholdAndSearchViewRendering() throws {
        let threshold = SearchView.macOSLandscapeWidthThreshold
        XCTAssertGreaterThan(SearchView.maxCenteredControlWidth, 0)
        XCTAssertFalse(SearchView.isMacOSLandscapeLayout(forWidth: threshold - 1))
        XCTAssertFalse(SearchView.isMacOSLandscapeLayout(forWidth: threshold))
        XCTAssertTrue(SearchView.isMacOSLandscapeLayout(forWidth: threshold + 1))
        XCTAssertTrue(SearchView.isMacOSLandscapeLayout(forWidth: 1200))
        XCTAssertTrue(
            SearchView.isMacOSLandscapeLayout(forWidth: SilicIAApp.defaultMacOSWindowSize.width),
            "Default macOS window width should trigger landscape mode on first launch"
        )

        let container = try makeContainer()
        assertRenders(
            SearchView(chatService: ChatService())
                .modelContainer(container),
            size: NSSize(width: 420, height: 840)
        )
        assertRenders(
            SearchView(chatService: ChatService())
                .modelContainer(container),
            size: NSSize(
                width: SilicIAApp.defaultMacOSWindowSize.width,
                height: SilicIAApp.defaultMacOSWindowSize.height
            )
        )
        assertRenders(SearchResultPlaceholderCard(isAnimating: false), size: NSSize(width: 340, height: 140))
        assertRenders(SearchResultPlaceholderCard(isAnimating: true), size: NSSize(width: 340, height: 140))
        assertRenders(SummaryAnswerPlaceholder(), size: NSSize(width: 500, height: 100))
        assertRenders(
            SearchResultCard(
                result: SearchResult(
                    title: "Swift Concurrency",
                    url: "https://developer.apple.com/swift",
                    snippet: "Structured concurrency in Swift."
                ),
                matchingScore: nil
            ),
            size: NSSize(width: 340, height: 140)
        )
    }

    func testFontScalingAcrossAppViews() throws {
        XCTAssertGreaterThan(AppFont.basePointSize(for: .body), 0)

        let container = try makeContainer()
        let original = AppSettingsStore.shared.settings
        defer { AppSettingsStore.shared.settings = original }

        for adjustment in [-20, 50] {
            AppSettingsStore.shared.settings.fontSizeAdjustmentPercent = adjustment
            let scale = AppSettingsStore.shared.settings.fontScaleFactor
            assertRenders(
                ContentView(
                    sharedURLs: .constant([]),
                    sharedPDFs: .constant([]),
                    sharedImages: .constant([]),
                    pendingSearchQuery: .constant(nil)
                )
                .modelContainer(container)
            )
            assertRenders(SharedSettingsView(isPresented: .constant(true)))
            assertRenders(
                MarkdownContentView(markdown: "# Heading\n\nBody paragraph with $x^2 + y^2 = z^2$.")
                    .environment(\.appFontScale, scale)
            )
            assertRenders(
                StreamingLaTeXText(text: "Answer $E = mc^2$.", isStreaming: false)
                    .environment(\.appFontScale, scale)
            )
            assertRenders(
                MatchScoreBadge(percent: 42)
                    .environment(\.appFontScale, scale)
            )
        }
    }

    func testMinimumMacOSWindowSizeRendersCleanly() throws {
        XCTAssertGreaterThan(SilicIAApp.minimumMacOSWindowSize.width, 0)
        XCTAssertGreaterThan(SilicIAApp.minimumMacOSWindowSize.height, 0)
        XCTAssertLessThanOrEqual(SilicIAApp.minimumMacOSWindowSize.width, SilicIAApp.defaultMacOSWindowSize.width)
        XCTAssertLessThanOrEqual(SilicIAApp.minimumMacOSWindowSize.height, SilicIAApp.defaultMacOSWindowSize.height)
        let container = try makeContainer()
        assertRenders(
            ContentView(
                sharedURLs: .constant([]),
                sharedPDFs: .constant([]),
                sharedImages: .constant([]),
                pendingSearchQuery: .constant(nil)
            )
            .modelContainer(container),
            size: NSSize(
                width: SilicIAApp.minimumMacOSWindowSize.width,
                height: SilicIAApp.minimumMacOSWindowSize.height
            )
        )
    }
}
#endif
