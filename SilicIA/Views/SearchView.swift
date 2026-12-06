//
//  SearchView.swift
//  SilicIA
//
//

import SwiftUI
import UniformTypeIdentifiers
#if canImport(SwiftData)
import SwiftData
#endif
#if os(macOS)
import AppKit
#elseif canImport(UIKit)
import UIKit
import SafariServices
#endif
#if canImport(WebKit)
import WebKit
#endif

/// Main search experience that fetches web results and generates AI summaries.
struct SearchView: View {
    private static let aiSummaryOverfetchResults = 3
    /// Maximum width for centered controls (search bar and example query buttons).
    static let maxCenteredControlWidth: CGFloat = 700
    #if os(macOS)
    /// Window width threshold (in points, ~18 cm on MacBook displays) above which Search Assist
    /// and its Reader View overlay switch to side-by-side landscape layout on macOS.
    static let macOSLandscapeWidthThreshold: CGFloat = 700
    /// Fixed width of the left sources pane in macOS landscape mode.
    static let macOSLandscapeSourcesPaneWidth: CGFloat = 340

    static func isMacOSLandscapeLayout(forWidth width: CGFloat) -> Bool {
        width > macOSLandscapeWidthThreshold
    }
    #endif
    let initialQuery: String?
    let onInitialQueryHandled: (() -> Void)?
    let chatService: ChatService
    let onOfflineQuery: ((String) -> Void)?
    let onChatQuery: ((String) -> Void)?
    let onChatMore: ((_ query: String, _ answer: String, _ citations: String?) -> Void)?
    var onSelectConversation: ((Conversation) -> Void)? = nil
    /// Dropping a PDF/image on the search surface writes here so that the
    /// containing view can flip to the Chat tab and ChatView picks the file
    /// up as context via its existing shared-input merge.
    let onAttachmentsDropped: (([URL], [URL]) -> Void)?

    @Environment(\.modelContext) private var modelContext
    @State private var showHistory = false

    private static let imageFileExtensions: Set<String> = [
        "jpg", "jpeg", "png", "heic", "heif", "gif", "webp", "tiff", "bmp"
    ]

    @StateObject private var searchService = WebSearchService()
    @ObservedObject var aiService = AIService()

    @State private var searchQuery = ""
    @State private var searchResults: [SearchResult] = []
    @State private var hasAttemptedSearch: Bool = false
    /// Per-source RAG match-score percentages keyed by `SearchResult.url`.
    /// Populated by `aiService.summarize` via its `onMatchingScores` callback.
    /// Missing keys are treated as 0% by the card view.
    @State private var matchingScoresByURL: [String: Double] = [:]

    /// True while RAG relevance scoring is still pending for the current non-no-AI search.
    private var isRAGScorePending: Bool {
        !isNoAIMode && matchingScoresByURL.isEmpty && (searchService.isSearching || aiService.isSummarizing)
    }

    /// True when at least one external search source (Web or Wiki) is active.
    private var expectsExternalSources: Bool {
        settings.useDuckDuckGo || settings.useWikipedia
    }

    /// True on the initial/reset screen before any search has been triggered.
    private var isEmptySearchState: Bool {
        !hasAttemptedSearch && !searchService.isSearching && searchResults.isEmpty && !hasToolDrivenSummary
    }

    /// True when tool calling is on AND the user has run a search and the
    /// model is either still generating a tool-driven summary or has just
    /// finished one. Used by the body-level branch to keep the resultsView
    /// visible (and therefore the summary card) even though
    /// `searchResults` is intentionally empty in this mode.
    private var hasToolDrivenSummary: Bool {
        guard hasAttemptedSearch else { return false }
        return aiService.isSummarizing
            || !aiService.summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    /// Filters raw per-URL relevance scores to only those URLs actually
    /// displayed as cards, renormalizes so the values sum to 100, then
    /// applies largest-remainder (Hamilton) rounding so the integer values
    /// shown in the `MatchScoreBadge`s also sum to exactly 100 — naive
    /// `round()` would let three 33.33s collapse to 99% or six 16.67s
    /// expand to 102%.
    private static func rebalanceScores(
        _ raw: [String: Double],
        displayedURLs: Set<String>
    ) -> [String: Double] {
        let filtered = raw.filter { displayedURLs.contains($0.key) }
        guard !filtered.isEmpty else { return [:] }
        let total = filtered.values.reduce(0, +)
        guard total > 0 else {
            return filtered.mapValues { _ in 0.0 }
        }

        let scaled = filtered.mapValues { ($0 / total) * 100 }

        // Largest-remainder allocation: floor each value, then distribute
        // the leftover units to the entries with the largest fractional
        // remainders. Ties broken by URL for determinism.
        var floors: [String: Int] = [:]
        var remainders: [(url: String, frac: Double)] = []
        for (url, value) in scaled {
            let f = floor(value)
            floors[url] = Int(f)
            remainders.append((url, value - f))
        }
        var leftover = 100 - floors.values.reduce(0, +)
        remainders.sort { lhs, rhs in
            lhs.frac != rhs.frac ? lhs.frac > rhs.frac : lhs.url < rhs.url
        }
        var i = 0
        while leftover > 0 && i < remainders.count {
            floors[remainders[i].url, default: 0] += 1
            leftover -= 1
            i += 1
        }
        // Negative leftover (sum exceeds 100 from FP drift) — trim smallest.
        if leftover < 0 {
            for entry in remainders.reversed() where leftover < 0 {
                if let v = floors[entry.url], v > 0 {
                    floors[entry.url] = v - 1
                    leftover += 1
                }
            }
        }
        return floors.mapValues { Double($0) }
    }

    /// `searchResults` sorted by descending RAG match score, with stable
    /// ordering on ties (preserves the original web-search rank).
    /// Returns the original list unchanged while `matchingScoresByURL` is
    /// empty (i.e. before the AI summary lands).
    private var sortedSearchResults: [SearchResult] {
        guard !matchingScoresByURL.isEmpty else { return searchResults }
        return searchResults
            .enumerated()
            .sorted { lhs, rhs in
                let lScore = matchingScoresByURL[lhs.element.url] ?? 0
                let rScore = matchingScoresByURL[rhs.element.url] ?? 0
                if lScore != rScore { return lScore > rScore }
                return lhs.offset < rhs.offset
            }
            .map(\.element)
    }
    @State private var showingSummary = false
    @State private var isNoAIMode = false
    @State private var errorMessage: String?
    @FocusState private var isSearchFieldFocused: Bool

    // Settings
    /// Shared settings store (@Observable). `@Bindable` so the settings
    /// panel can derive `$settingsStore.settings.x` bindings.
    @Bindable private var settingsStore = AppSettingsStore.shared
    /// Convenience accessor over the shared store so existing `settings.x`
    /// reads and `settings.x = y` writes keep working unchanged; binding
    /// sites use `$settingsStore.settings.x`.
    private var settings: AppSettings {
        get { settingsStore.settings }
        nonmutating set { settingsStore.settings = newValue }
    }
    @State private var showSettings = false

    // Generation timer
    @State private var summaryStartTime: Date? = nil
    @State private var summaryElapsedSeconds: Double? = nil
    @State private var activeSearchRequestID = UUID()
    @State private var didCopySummary = false

    // Per-result web page reader view and summaries
    @State private var isShowingWebPageSummaryOverlay = false
    @State private var selectedWebPageSummaryResult: SearchResult?
    @State private var webPageSummaryText: String = ""
    @State private var webPageReaderHTML: String = ""
    @State private var webPageReaderBaseURL: URL? = nil
    @State private var webPageContentHeight: CGFloat = 800
    @State private var webPageMarkdownText: String = ""
    @State private var webPageSummaryError: String?
    @State private var isGeneratingWebPageSummary = false
    @State private var activeWebPageSummaryRequestID = UUID()
    @State private var viewWidth: CGFloat = 0

    private var isMacOSLandscape: Bool {
        #if os(macOS)
        Self.isMacOSLandscapeLayout(forWidth: viewWidth)
        #else
        false
        #endif
    }

    init(
        initialQuery: String? = nil,
        onInitialQueryHandled: (() -> Void)? = nil,
        chatService: ChatService,
        aiService: AIService? = nil,
        onOfflineQuery: ((String) -> Void)? = nil,
        onChatQuery: ((String) -> Void)? = nil,
        onChatMore: ((_ query: String, _ answer: String, _ citations: String?) -> Void)? = nil,
        onAttachmentsDropped: (([URL], [URL]) -> Void)? = nil,
        onSelectConversation: ((Conversation) -> Void)? = nil
    ) {
        self.initialQuery = initialQuery
        self.onInitialQueryHandled = onInitialQueryHandled
        self.chatService = chatService
        if let aiService {
            self._aiService = ObservedObject(wrappedValue: aiService)
        }
        self.onOfflineQuery = onOfflineQuery
        self.onChatQuery = onChatQuery ?? onOfflineQuery
        self.onChatMore = onChatMore
        self.onAttachmentsDropped = onAttachmentsDropped
        self.onSelectConversation = onSelectConversation
    }
    
    private var maxAllowedContextTokensForCurrentResponse: Int {
        AppSettings.maxAllowedContextTokens(forResponseTokens: settings.maxResponseTokens, totalBudget: settings.totalTokensBudget)
    }

    private var effectiveContextTokens: Int {
        min(settings.maxContextTokens, maxAllowedContextTokensForCurrentResponse)
    }

    private var defaultScrapingCharactersFromContextTokens: Int {
        max(TokenBudgeting.estimatedContextCharacters(forTokens: effectiveContextTokens) * 2, 1500)
    }

    private var hasChatMoreContext: Bool {
        !searchResults.isEmpty &&
        !aiService.summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !aiService.isSummarizing
    }

    private var chatButtonTitle: String {
        return hasChatMoreContext
            ? L.t("search.button.chatMore", language: settings.language)
            : L.t("search.button.chat", language: settings.language)
    }

    private var isChatButtonDisabled: Bool {
        searchService.isSearching
    }

    private func handleChatButtonTap() {
        if hasChatMoreContext {
            let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
            let answer = aiService.summary.trimmingCharacters(in: .whitespacesAndNewlines)
            let citationsTrimmed = aiService.citations.trimmingCharacters(in: .whitespacesAndNewlines)
            let citations = citationsTrimmed.isEmpty ? nil : citationsTrimmed
            onChatMore?(query, answer, citations)
            return
        }
        let trimmedQuery = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        if let onChatQuery {
            onChatQuery(trimmedQuery)
        } else {
            onOfflineQuery?(trimmedQuery)
        }
    }

    /// Lays out header, search controls, and context-sensitive body content.
    var body: some View {
        if showHistory {
            ConversationsListView(
                onLoadConversation: { conversation in
                    chatService.loadConversation(id: conversation.id)
                    showHistory = false
                    onSelectConversation?(conversation)
                },
                onDismiss: {
                    showHistory = false
                }
            )
        } else if showSettings {
            SharedSettingsView(
                isPresented: $showSettings,
                mode: .full
            )
        } else {
            ZStack {
                VStack(spacing: 0) {
                    // Header
                    headerView

                    // Content
                    if isEmptySearchState || searchService.isSearching || !searchResults.isEmpty || hasToolDrivenSummary {
                        resultsView
                    } else {
                        emptyStateView
                    }

                    // Search Bar
                    searchBarView
                }

                if isShowingWebPageSummaryOverlay {
                    webPageSummaryOverlay
                }
            }
            .background(Color.platformWindowBackground)
            .onGeometryChange(for: CGFloat.self) { proxy in
                proxy.size.width
            } action: { newWidth in
                if abs(viewWidth - newWidth) > 0.5 {
                    viewWidth = newWidth
                }
            }
            .contentShape(Rectangle())
            .onDrop(of: [.pdf, .plainText, .text, .image, .fileURL], isTargeted: nil) { providers in
                handleAttachmentDrop(providers)
            }
            // Mirror the AIService's tool-call accumulator into the local
            // searchResults state whenever it changes — this is how the cards
            // get populated in tool-calling mode (the auto web search is
            // skipped, so the model's webSearch invocations are the only
            // source of URLs). Filtered to current request only by also
            // checking hasAttemptedSearch so a stale post-cancel notification
            // doesn't repopulate the cards on the welcome screen.
            .onChange(of: aiService.toolFetchedResults) { _, newResults in
                guard hasAttemptedSearch else { return }
                searchResults = newResults
            }
            .onAppear {
                chatService.modelContext = modelContext
                consumeInitialQueryIfNeeded()
                // Drop the caret into the search field whenever this screen
                // appears in an idle state. Triggers the iOS soft keyboard
                // immediately so the user can start typing without an extra
                // tap. We skip it when results are visible to avoid stealing
                // focus while the user is scanning them.
                if searchResults.isEmpty && !searchService.isSearching {
                    // Defer a runloop so the TextField is mounted before we
                    // request focus — SwiftUI ignores focus changes made
                    // before the target view is in the responder chain.
                    DispatchQueue.main.async {
                        isSearchFieldFocused = true
                    }
                }
            }
            .onChange(of: initialQuery) {
                consumeInitialQueryIfNeeded()
            }
            #if canImport(UIKit)
            .overlay {
                KeyboardDismissTapOverlay(onTapOutsideTextInput: {
                    dismissKeyboard()
                })
            }
            #endif
        }
    }

    // MARK: - Header View
    private var headerView: some View {
        SharedTopBarView(
            settingsStore: settingsStore,
            showContextSelector: true,
            onNew: { startNew() },
            onHistory: {
                #if canImport(UIKit)
                dismissKeyboard()
                #endif
                showHistory = true
            },
            onSettings: {
                #if canImport(UIKit)
                dismissKeyboard()
                #endif
                showSettings = true
            }
        )
    }

    private func startNew() {
        cancelCurrentSearch()
        goHome()
        chatService.resetConversation()
    }

    // MARK: - Search Bar View
    private var searchBarView: some View {
        let isInputEmpty = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let isPrimaryDisabled = isInputEmpty || searchService.isSearching
        return VStack(spacing: 10) {
            // Growing text field — expands vertically as the query grows.
            // The send button lives in the action row below, so there's no
            // need for Return/Enter to submit; on iOS the keyboard Search
            // button still fires `.onSubmit` via `.submitLabel(.search)`.
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                    .padding(.top, 3)

                TextField(L.t("search.placeholder", language: settings.language), text: $searchQuery, axis: .vertical)
                    .textFieldStyle(.plain)
                    .scaledFont(.body)
                    .lineLimit(1...6)
                    .focused($isSearchFieldFocused)
                    .submitLabel(.search)
                    #if canImport(UIKit)
                    .textInputAutocapitalization(.sentences)
                    .autocorrectionDisabled(false)
                    #endif
                    .onSubmit {
                        performSearch()
                    }

                if !searchQuery.isEmpty {
                    Button(action: { searchQuery = ""; hasAttemptedSearch = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 3)
                    .help(L.t("common.clear", language: settings.language))
                    .accessibilityLabel(L.t("common.clear", language: settings.language))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            // No inner fill — the field sits directly on the glass island
            // (avoids glass-on-glass) and matches the ChatView composer.

            if let errorMessage,
               !errorMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(errorMessage)
                    .scaledFont(.caption)
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            // Action row: Chat left-aligned, send arrow right.
            HStack(spacing: 8) {
                Button(action: handleChatButtonTap) {
                    Label(chatButtonTitle, systemImage: "bubble.left.and.bubble.right")
                        .scaledFont(.subheadline)
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(isChatButtonDisabled)
                .accessibilityLabel(chatButtonTitle)

                Spacer()

                // Swap send → stop while any phase is running (web search,
                // RAG scoring, AI summary). Tapping rotates
                // `activeSearchRequestID`, which every in-flight task
                // checks before publishing — same mechanism as `goHome()`.
                let isBusy = searchService.isSearching || aiService.isSummarizing
                if isBusy {
                    Button(action: cancelCurrentSearch) {
                        Image(systemName: "stop.circle.fill")
                            .resizable()
                            .frame(width: 28, height: 28)
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(Color.red)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help(L.t("search.button.stop", language: settings.language))
                    .accessibilityLabel(L.t("search.button.stop", language: settings.language))
                } else {
                    Button(action: { performSearch() }) {
                        Image(systemName: "arrow.up.circle.fill")
                            .resizable()
                            .frame(width: 28, height: 28)
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(isPrimaryDisabled ? Color.secondary : Color.accentColor)
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .disabled(isPrimaryDisabled)
                    .help(L.t("search.button.go", language: settings.language))
                    .accessibilityLabel(L.t("search.button.go", language: settings.language))
                }
            }
        }
        .padding(10)
        // Liquid Glass search island — mirrors the ChatView composer so
        // the two screens share one input-surface look. The system
        // material refracts the results / welcome content behind it.
        .glassCard(cornerRadius: 16)
        // Whole rounded surface is the tap target for focusing the field —
        // previously only the placeholder text caught taps which made the
        // hit area a thin sliver in a tall container. Buttons inside (Chat,
        // Extensive, send/stop) still consume their own taps first because
        // SwiftUI prioritises Button.action gestures above ancestor
        // `.onTapGesture`. Match the ChatView composer convention.
        .contentShape(Rectangle())
        .onTapGesture {
            isSearchFieldFocused = true
        }
        .frame(maxWidth: Self.maxCenteredControlWidth)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .center)
    }

    // MARK: - Results View
    private var resultsView: some View {
        Group {
            if isMacOSLandscape && !isNoAIMode && (!searchResults.isEmpty || ((searchService.isSearching || isEmptySearchState) && expectsExternalSources)) {
                HStack(alignment: .top, spacing: 0) {
                    // Left pane: fixed-width sources list
                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            searchResultCardsContent
                        }
                        .padding()
                    }
                    .frame(width: {
                        #if os(macOS)
                        Self.macOSLandscapeSourcesPaneWidth
                        #else
                        340
                        #endif
                    }())
                    .frame(maxHeight: .infinity)

                    Divider()

                    // Right pane: flexible-width AI Summary
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            if isEmptySearchState || showingSummary {
                                summaryCard
                            }

                            if hasAttemptedSearch {
                                Button(action: { toggleSummary() }) {
                                    HStack {
                                        Image(systemName: showingSummary ? "eye.slash" : "sparkles")
                                        Text(showingSummary ? L.t("search.summary.hide", language: settings.language) : L.t("search.summary.show", language: settings.language))
                                    }
                                    .scaledFont(.subheadline)
                                    .fontWeight(.medium)
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .padding()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        if !isNoAIMode {
                            // AI Summary
                            if isEmptySearchState || showingSummary {
                                summaryCard
                            }

                            if hasAttemptedSearch {
                                // Toggle summary button
                                Button(action: { toggleSummary() }) {
                                    HStack {
                                        Image(systemName: showingSummary ? "eye.slash" : "sparkles")
                                        Text(showingSummary ? L.t("search.summary.hide", language: settings.language) : L.t("search.summary.show", language: settings.language))
                                    }
                                    .scaledFont(.subheadline)
                                    .fontWeight(.medium)
                                }
                                .buttonStyle(.bordered)
                            }

                            if !searchResults.isEmpty || ((searchService.isSearching || isEmptySearchState) && expectsExternalSources) {
                                Divider()
                            }
                        }

                        searchResultCardsContent
                    }
                    .padding()
                }
            }
        }
        .textSelection(.enabled)
    }

    @ViewBuilder
    private var searchResultCardsContent: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !searchResults.isEmpty {
                ForEach(sortedSearchResults) { result in
                    SearchResultCard(
                        result: result,
                        matchingScore: isRAGScorePending ? nil : (matchingScoresByURL[result.url] ?? 0),
                        accessibilityLanguage: settings.language,
                        isReaderViewAndSummaryEnabled: settings.isReaderViewAndSummaryEnabled,
                        onRequestSummary: { tapped in
                            presentWebPageSummary(for: tapped)
                        }
                    )
                }
            }

            if (searchService.isSearching || isEmptySearchState) && expectsExternalSources {
                let placeholderTarget = min(max(1, settings.effectiveMaxSearchResults), 5)
                let remainingPlaceholders = max(0, placeholderTarget - searchResults.count)
                ForEach(0..<remainingPlaceholders, id: \.self) { _ in
                    SearchResultPlaceholderCard(isAnimating: searchService.isSearching)
                }
            }
        }
        .animation(.easeInOut(duration: 0.35), value: sortedSearchResults.map(\.id))
        .animation(.easeInOut(duration: 0.35), value: matchingScoresByURL)
    }

    // MARK: - Summary Card
    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "sparkles")
                    .foregroundColor(.accentColor)
                Text(L.t("search.summary.aiSummary", language: settings.language))
                    .scaledFont(.headline)
                    .fontWeight(.semibold)

                Spacer()

                if !isEmptySearchState && FoundationModelAvailability.check().isAvailable {
                    Button {
                        let textToCopy = aiService.summary
                        guard !textToCopy.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
                        PlatformClipboard.copyPlainText(textToCopy)
                        didCopySummary = true
                        Task {
                            try? await Task.sleep(for: .seconds(1.2))
                            didCopySummary = false
                        }
                    } label: {
                        Image(systemName: didCopySummary ? "checkmark.circle.fill" : "doc.on.doc")
                            .foregroundColor(didCopySummary ? .green : .secondary)
                    }
                    .buttonStyle(.plain)
                    .help(L.t("common.copy", language: settings.language))
                    .disabled(aiService.summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }

                if searchService.isSearching || aiService.isSummarizing {
                    ProgressView()
                        .scaleEffect(0.8)
                }
            }

            if isEmptySearchState {
                VStack(spacing: 16) {
                    Image(systemName: "sparkle.magnifyingglass")
                        .scaledSystemFont(size: 42, weight: .regular)
                        .foregroundStyle(.tint)
                        .padding(.top, 8)
                        .accessibilityHidden(true)

                    VStack(spacing: 6) {
                        Text(L.t("search.welcome.title", language: settings.language))
                            .scaledFont(.title2)
                            .fontWeight(.semibold)
                            .multilineTextAlignment(.center)

                        Text(L.t("search.welcome.subtitle", language: settings.language))
                            .scaledFont(.body)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    exampleQueryChips
                        .padding(.top, 4)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            } else if case .unavailable(let reason) = FoundationModelAvailability.check() {
                ModelAvailabilityNotice(reason: reason, language: settings.language, drawBackground: false)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L.t("search.summary.webContextAnswer", language: settings.language))
                        .scaledFont(.subheadline)
                        .fontWeight(.semibold)

                    if searchService.isSearching {
                        Text(L.t("search.loading.searching", language: settings.language))
                            .foregroundColor(.secondary)
                            .italic()
                    } else if aiService.isSummarizing && aiService.summary.isEmpty {
                        Text(L.t("search.summary.analyzingPages", language: settings.language))
                            .foregroundColor(.secondary)
                            .italic()
                    }

                    if !aiService.summary.isEmpty {
                        StreamingLaTeXText(text: aiService.summary, isStreaming: aiService.isSummarizing)

                        if !aiService.citations.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            Divider()
                            Text(L.t("search.summary.topSources", language: settings.language))
                                .scaledFont(.subheadline)
                                .fontWeight(.semibold)

                             if let attributedCitations = try? AttributedString(
                                markdown: aiService.citations,
                                options: AttributedString.MarkdownParsingOptions(
                                    interpretedSyntax: .inlineOnlyPreservingWhitespace
                                )
                            ) {
                                #if canImport(UIKit)
                                citationLinksView(from: aiService.citations)
                                #else
                                Text(attributedCitations)
                                    .scaledFont(.footnote)
                                    .foregroundColor(.secondary)
                                    .tint(.accentColor)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                #endif
                            } else {
                                Text(aiService.citations)
                                    .scaledFont(.footnote)
                                    .foregroundColor(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    } else if searchService.isSearching || aiService.isSummarizing {
                        SummaryAnswerPlaceholder()
                    } else {
                        Text(L.t("search.summary.waitingAnswer", language: settings.language))
                            .foregroundColor(.secondary)
                            .italic()
                    }
                }

                // Time to first token shown at bottom-right once the first token is displayed
                if let elapsed = summaryElapsedSeconds, !aiService.summary.isEmpty {
                    HStack {
                        Spacer()
                        Text(L.t("search.summary.timeToFirst", language: settings.language, elapsed))
                            .scaledFont(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
        .padding()
        .subtleAccentCard(cornerRadius: 16)
    }

    // MARK: - Loading View
    private var loadingView: some View {
        ScrollView {
            VStack(spacing: 16) {
                ProgressView()
                    .scaleEffect(1.5)
                Text(L.t("search.loading.searching", language: settings.language))
                    .foregroundColor(.secondary)
            }
            .padding()
        }
        .textSelection(.enabled)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Three localized example queries that pre-fill the search field
    /// on tap. Picked to span the categories the first-guess prompt
    /// already understands (definition / time-sensitive / how-to).
    @ViewBuilder
    private var exampleQueryChips: some View {
        let examples: [String] = {
            switch settings.language {
            case .french:
                return [
                    "Qu'est-ce que la photosynthèse ?",
                    "Actualité des marchés financiers cette semaine",
                    "Comment configurer SwiftData étape par étape"
                ]
            case .spanish:
                return [
                    "¿Qué es la fotosíntesis?",
                    "Noticias del mercado financiero esta semana",
                    "Cómo configurar SwiftData paso a paso"
                ]
            default:
                return [
                    "What is photosynthesis?",
                    "Financial market news this week",
                    "How to set up SwiftData step by step"
                ]
            }
        }()

        VStack(spacing: 8) {
            ForEach(examples, id: \.self) { example in
                Button {
                    searchQuery = example
                    isSearchFieldFocused = true
                } label: {
                    HStack {
                        Image(systemName: "text.cursor")
                            .foregroundStyle(.tertiary)
                        Text(example)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .foregroundStyle(.primary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .subtleTile(cornerRadius: 10)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(example)
            }
        }
        .frame(maxWidth: Self.maxCenteredControlWidth)
        .padding(.horizontal, 4)
    }



    // MARK: - Web Page Reader View and Summary Overlay
    private var webPageSummaryOverlay: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture {
                    dismissWebPageSummaryOverlay()
                }

            VStack(alignment: .leading, spacing: 14) {
                // Header bar
                HStack(spacing: 12) {
                    if let result = selectedWebPageSummaryResult {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(result.title)
                                .scaledFont(.headline)
                                .lineLimit(1)
                            Text(result.url)
                                .scaledFont(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                    }

                    Spacer()

                    Button {
                        guard let urlString = selectedWebPageSummaryResult?.url else { return }
                        openWebPage(urlString)
                    } label: {
                        Label(
                            L.t("search.webPage.openPage", language: settings.language),
                            systemImage: "safari"
                        )
                        .scaledFont(.subheadline)
                        .fontWeight(.medium)
                    }
                    .buttonStyle(.borderedProminent)

                    Button {
                        dismissWebPageSummaryOverlay()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .scaledSystemFont(size: 26, weight: .semibold)
                            .symbolRenderingMode(.hierarchical)
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                    .contentShape(Circle())
                    .keyboardShortcut(.escape, modifiers: [])
                    .help(L.t("common.close", language: settings.language))
                }

                Divider()

                if isMacOSLandscape {
                    GeometryReader { geo in
                        let spacing: CGFloat = 16
                        let availableWidth = max(0, geo.size.width - spacing)
                        let readerWidth = availableWidth * 0.75
                        let summaryWidth = availableWidth * 0.25

                        HStack(alignment: .top, spacing: spacing) {
                            ScrollView {
                                webPageReaderContent
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 2)
                            }
                            .frame(width: readerWidth, height: geo.size.height, alignment: .topLeading)

                            webPageSummaryCardContent(isLandscape: true)
                                .frame(width: summaryWidth, height: geo.size.height, alignment: .topLeading)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    // Unified vertical scroll field containing both the native AI Summary and the HTML WebKit view
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            webPageSummaryCardContent(isLandscape: false)
                            webPageReaderContent
                        }
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .glassCard(cornerRadius: 16)
            .shadow(color: Color.black.opacity(0.3), radius: 24, x: 0, y: 8)
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 16)
        }
    }

    @ViewBuilder
    private func webPageSummaryCardContent(isLandscape: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label(L.t("search.webPage.readerSummary", language: settings.language), systemImage: "sparkles")
                    .scaledFont(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.accentColor)

                if isGeneratingWebPageSummary {
                    ProgressView()
                        .scaleEffect(0.7)
                }
                Spacer()
            }

            ScrollView {
                Group {
                    if isGeneratingWebPageSummary && webPageSummaryText.isEmpty {
                        Text(L.t("search.webPage.generatingSummary", language: settings.language))
                            .scaledFont(.subheadline)
                            .foregroundColor(.secondary)
                            .italic()
                    } else if let webPageSummaryError, webPageSummaryText.isEmpty {
                        Text(webPageSummaryError)
                            .scaledFont(.subheadline)
                            .foregroundColor(.red)
                    } else if !webPageSummaryText.isEmpty {
                        StreamingLaTeXText(text: webPageSummaryText, isStreaming: isGeneratingWebPageSummary)
                            .scaledFont(.body)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: isLandscape ? nil : 185)
            .frame(maxWidth: .infinity, maxHeight: isLandscape ? .infinity : nil)
        }
        .padding(14)
        .frame(maxWidth: isLandscape ? .infinity : nil, maxHeight: isLandscape ? .infinity : nil, alignment: .topLeading)
        .subtleAccentCard(cornerRadius: 12)
    }

    @ViewBuilder
    private var webPageReaderContent: some View {
        if !webPageReaderHTML.isEmpty {
            ReaderHTMLWebView(
                html: webPageReaderHTML,
                baseURL: webPageReaderBaseURL,
                contentHeight: $webPageContentHeight,
                onLinkClicked: { clickedURL in
                    openWebPage(clickedURL.absoluteString)
                }
            )
            .frame(height: max(400, webPageContentHeight))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        } else if webPageMarkdownText.isEmpty && isGeneratingWebPageSummary {
            ProgressView()
                .padding(.vertical, 30)
                .frame(maxWidth: .infinity)
        } else if !webPageMarkdownText.isEmpty {
            MarkdownContentView(markdown: webPageMarkdownText)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else if let snippet = selectedWebPageSummaryResult?.snippet, !snippet.isEmpty {
            Text(snippet)
                .scaledFont(.body)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func presentWebPageSummary(for result: SearchResult) {
        guard settings.isReaderViewAndSummaryEnabled else { return }

        selectedWebPageSummaryResult = result
        webPageSummaryText = ""
        webPageReaderHTML = ""
        webPageReaderBaseURL = URL(string: result.url)
        webPageContentHeight = 800
        webPageMarkdownText = ""
        webPageSummaryError = nil
        isGeneratingWebPageSummary = true
        isShowingWebPageSummaryOverlay = true

        let requestID = UUID()
        activeWebPageSummaryRequestID = requestID

        Task {
            var preExtractedPlainText: String? = nil
            if let wikiFastTitle = result.wikiFastTitle {
                // Fast Wiki mode: fetch Markdown directly from /articles/{page_title}
                // (falling back to already retrieved Markdown from /top_n_articles) and render via MarkdownContentView.
                let fetchedArticle = try? await searchService.fetchWikiFastArticle(title: wikiFastTitle)
                guard activeWebPageSummaryRequestID == requestID else { return }
                let rawMarkdown = (fetchedArticle?.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false)
                    ? fetchedArticle!.text
                    : (result.retrievedContent ?? result.snippet)
                let articleMarkdown = ModelOutputLaTeXSanitizer.formatWikiFastMath(rawMarkdown)
                webPageReaderHTML = ""
                webPageMarkdownText = articleMarkdown
                preExtractedPlainText = articleMarkdown
            } else if let targetURL = URL(string: result.url) {
                if let readerContent = try? await WebScrapingService().extractReaderHTML(from: targetURL) {
                    guard activeWebPageSummaryRequestID == requestID else { return }
                    webPageReaderHTML = readerContent.styledHTML
                    webPageReaderBaseURL = readerContent.baseURL
                    preExtractedPlainText = readerContent.plainText
                }
            }

            let (summary, markdown) = await aiService.summarizeWebPage(
                title: result.title,
                url: result.url,
                language: settings.language,
                preExtractedContent: preExtractedPlainText,
                onPartialUpdate: { partial in
                    guard activeWebPageSummaryRequestID == requestID else { return }
                    webPageSummaryText = partial
                }
            )
            guard activeWebPageSummaryRequestID == requestID else { return }
            isGeneratingWebPageSummary = false

            if webPageReaderHTML.isEmpty && webPageMarkdownText.isEmpty && !markdown.isEmpty {
                webPageMarkdownText = ModelOutputLaTeXSanitizer.formatWikiFastMath(markdown)
            }
            let trimmed = summary.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty && webPageSummaryText.isEmpty {
                webPageSummaryError = L.t("search.webPage.unavailable", language: settings.language)
            } else if !trimmed.isEmpty {
                webPageSummaryText = trimmed
            }
        }
    }

    private func dismissWebPageSummaryOverlay() {
        isShowingWebPageSummaryOverlay = false
        isGeneratingWebPageSummary = false
        selectedWebPageSummaryResult = nil
        webPageSummaryText = ""
        webPageReaderHTML = ""
        webPageReaderBaseURL = nil
        webPageContentHeight = 800
        webPageMarkdownText = ""
        webPageSummaryError = nil
        activeWebPageSummaryRequestID = UUID()
    }

    private func openWebPage(_ urlString: String) {
        guard let url = URL(string: urlString) else { return }
        #if os(macOS)
        NSWorkspace.shared.open(url)
        #elseif canImport(UIKit)
        openURLInSafari(url)
        #endif
    }

    #if canImport(UIKit)
    private func dismissKeyboard() {
        isSearchFieldFocused = false
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }

    private func openURLInSafari(_ url: URL) {
        DispatchQueue.main.async {
            let safariViewController = SFSafariViewController(url: url)
            safariViewController.modalPresentationStyle = .fullScreen
            
            if let windowScene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
               let rootViewController = windowScene.windows.first?.rootViewController {
                rootViewController.present(safariViewController, animated: true, completion: nil)
            } else {
                // Fallback to UIApplication.open if SFSafariViewController presentation fails
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        }
    }
    #endif

    #if canImport(UIKit)
    @ViewBuilder
    private func citationLinksView(from text: String) -> some View {
        let links = extractCitationLinks(from: text)

        if links.isEmpty {
            Text(text)
                .scaledFont(.footnote)
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(links.enumerated()), id: \.element.id) { index, link in
                    Button(action: {
                        openURLInSafari(link.url)
                    }) {
                        Text("\(index + 1). \(displayURL(link.url))")
                            .scaledFont(.footnote)
                            .foregroundColor(.accentColor)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .underline()
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func extractCitationLinks(from text: String) -> [CitationLink] {
        var extracted: [CitationLink] = []

        // First pass: prefer markdown links generated by citation formatter.
        if let markdownRegex = try? NSRegularExpression(pattern: #"\[[^\]]+\]\((https?://[^\s)]+)\)"#) {
            let nsRange = NSRange(text.startIndex..., in: text)
            let matches = markdownRegex.matches(in: text, range: nsRange)
            for match in matches {
                guard match.numberOfRanges > 1,
                      let range = Range(match.range(at: 1), in: text) else {
                    continue
                }
                let candidate = String(text[range])
                if let url = normalizedURL(from: candidate) {
                    extracted.append(CitationLink(url: url))
                }
            }
        }

        // Fallback: detect plain URLs when markdown parsing does not yield links.
        if extracted.isEmpty,
           let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) {
            let nsRange = NSRange(text.startIndex..., in: text)
            let matches = detector.matches(in: text, range: nsRange)
            for match in matches {
                guard let range = Range(match.range, in: text) else { continue }
                let candidate = String(text[range])
                if let url = normalizedURL(from: candidate) {
                    extracted.append(CitationLink(url: url))
                }
            }
        }

        // Keep first occurrence only to avoid duplicates when sources repeat.
        var seen = Set<String>()
        return extracted.filter { link in
            let key = link.url.absoluteString
            if seen.contains(key) {
                return false
            }
            seen.insert(key)
            return true
        }
    }

    private func normalizedURL(from candidate: String) -> URL? {
        let trimmed = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleaned = trimmed.trimmingCharacters(in: CharacterSet(charactersIn: ".,;:)]}"))
        return URL(string: cleaned)
    }

    private func displayURL(_ url: URL) -> String {
        let host = url.host ?? url.absoluteString
        let path = url.path == "/" ? "" : url.path
        return host + path
    }

    private struct CitationLink: Identifiable {
        let id = UUID()
        let url: URL
    }
    #endif

    private func debugLog(_ message: String) {
        #if DEBUG
        print("[SearchView] \(message)")
        #endif
    }

    // MARK: - Empty State View
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "magnifyingglass")
                .scaledSystemFont(size: 48)
                .foregroundColor(.secondary)
            Text(L.t("search.results.empty.title", language: settings.language))
                .scaledFont(.headline)
            Text(L.t("search.results.empty.subtitle", language: settings.language))
                .scaledFont(.subheadline)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    // MARK: - Actions
    /// Executes a web search then optionally triggers summary generation.
    private func performSearch(maxScrapingChars: Int? = nil, noAIOnly: Bool = false) {
        #if canImport(UIKit)
        dismissKeyboard()
        #endif

        let trimmedQuery = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else { return }
        let sendStartTime = Date()
        searchQuery = trimmedQuery
        hasAttemptedSearch = true

        // Immediately register the search in historic data so it appears in history even if canceled or in-flight
        registerSearchConversation(query: trimmedQuery, answer: "", citations: nil)

        let requestID = UUID()
        activeSearchRequestID = requestID

        let isFastWeb = settings.useDuckDuckGo && settings.isFastInternetSearchEnabled
        let resultsCount = settings.effectiveMaxSearchResults
        let scrapingChars = maxScrapingChars ?? defaultScrapingCharactersFromContextTokens

        // Clear previous results and state before starting new search
        searchResults = []
        matchingScoresByURL = [:]
        errorMessage = nil
        aiService.summary = ""
        aiService.citations = ""
        showingSummary = !noAIOnly
        isNoAIMode = noAIOnly
        summaryStartTime = sendStartTime
        summaryElapsedSeconds = nil
        searchService.isSearching = true
        #if DEBUG
        aiService.debugTimings = []
        aiService.debugNotes = []
        #endif

        let isModelAvailable = FoundationModelAvailability.check().isAvailable

        Task {
            do {
                let fetchedResults: [SearchResult]
                var generatedSubQueries: [String]? = nil
                var generatedWebQueries: [String]? = nil
                var generatedWikiQueries: [String]? = nil
                if !noAIOnly && isModelAvailable {
                    let isConcise = TokenBudgeting.outputProfile(forResponseTokens: settings.maxResponseTokens).kind == .concise
                    let generated = await SearchSourcesTool.generateQueries(
                        for: trimmedQuery,
                        language: settings.language,
                        maxResponseTokens: settings.maxResponseTokens,
                        useDuckDuckGo: settings.useDuckDuckGo,
                        useWikipedia: settings.useWikipedia,
                        wikipediaSource: settings.wikipediaSource
                    )
                    generatedWebQueries = generated.webQueries
                    generatedWikiQueries = generated.wikiQueries
                    var subQs = [trimmedQuery]
                    for q in generated.webQueries + generated.wikiQueries where !subQs.contains(q) {
                        subQs.append(q)
                    }
                    generatedSubQueries = subQs

                    // Re-prewarm the active searchSummary session on the Neural Engine / GPU
                    // concurrently while DuckDuckGo and Wikipedia network requests are in flight.
                    DynamicSessionCoordinator.shared.reprewarmActiveSession()

                    let ddgLimit: Int
                    if isFastWeb {
                        ddgLimit = 0 // Signals fast excerpts-only mode to WebSearchService
                    } else {
                        ddgLimit = isConcise ? min(6, settings.maxDuckDuckGoResults) : (settings.maxDuckDuckGoResults + Self.aiSummaryOverfetchResults)
                    }
                    let wikiLimit = isConcise ? min(2, settings.maxWikipediaResults) : settings.maxWikipediaResults
                    let mergedLimit = isConcise
                        ? max(resultsCount, min(8, resultsCount + 2))
                        : (resultsCount + (isFastWeb ? 0 : Self.aiSummaryOverfetchResults))

                    fetchedResults = try await searchService.search(
                        webQueries: generated.webQueries,
                        wikiQueries: generated.wikiQueries,
                        maxDuckDuckGoResults: ddgLimit,
                        maxWikipediaResults: wikiLimit,
                        mergedLimit: mergedLimit,
                        language: settings.language,
                        useDuckDuckGo: settings.useDuckDuckGo,
                        useWikipedia: settings.useWikipedia,
                        wikipediaSource: settings.wikipediaSource,
                        userQuery: trimmedQuery,
                        onPartialResults: { partial in
                            guard activeSearchRequestID == requestID else { return }
                            let incoming = Array(partial.prefix(resultsCount))
                            if !incoming.isEmpty {
                                searchResults = incoming
                            }
                        }
                    )
                } else {
                    fetchedResults = try await searchService.search(
                        query: trimmedQuery,
                        maxDuckDuckGoResults: isFastWeb ? 0 : (settings.maxDuckDuckGoResults + Self.aiSummaryOverfetchResults),
                        maxWikipediaResults: settings.maxWikipediaResults,
                        language: settings.language,
                        useDuckDuckGo: settings.useDuckDuckGo,
                        useWikipedia: settings.useWikipedia,
                        wikipediaSource: settings.wikipediaSource,
                        onPartialResults: { partial in
                            guard activeSearchRequestID == requestID else { return }
                            let incoming = Array(partial.prefix(resultsCount))
                            if !incoming.isEmpty {
                                searchResults = incoming
                            }
                        }
                    )
                }

                guard activeSearchRequestID == requestID else {
                    searchService.isSearching = false
                    return
                }
                searchResults = Array(fetchedResults.prefix(resultsCount))
                errorMessage = nil

                // Auto-generate summary only when AI mode is enabled
                if !noAIOnly && isModelAvailable {
                    showingSummary = true
                    if searchResults.isEmpty {
                        aiService.isSummarizing = true
                    }
                    searchService.isSearching = false
                    let isConcise = TokenBudgeting.outputProfile(forResponseTokens: settings.maxResponseTokens).kind == .concise
                    let ddgScrapeCap = settings.useDuckDuckGo ? settings.maxDuckDuckGoResults : 0
                    let targetScrapeResults = isConcise ? min(ddgScrapeCap, settings.useWikipedia ? 2 : 3) : ddgScrapeCap
                    let targetScrapeChars = isConcise ? min(scrapingChars, 2_500) : scrapingChars
                    await generateSummary(
                        maxScrapingResults: targetScrapeResults,
                        maxScrapingChars: targetScrapeChars,
                        summaryResults: fetchedResults,
                        subQueries: generatedSubQueries,
                        webQueries: generatedWebQueries,
                        wikiQueries: generatedWikiQueries,
                        requestStartTime: sendStartTime,
                        requestID: requestID
                    )
                } else {
                    searchService.isSearching = false
                    let topSnippet = fetchedResults.first?.snippet ?? ""
                    let topURL = fetchedResults.first?.url
                    registerSearchConversation(
                        query: trimmedQuery,
                        answer: topSnippet,
                        citations: topURL
                    )
                }
            } catch {
                guard activeSearchRequestID == requestID else {
                    searchService.isSearching = false
                    return
                }
                searchService.isSearching = false
                errorMessage = error.localizedDescription
                searchResults = []

                #if DEBUG
                debugLog("performSearch failed: \(error.localizedDescription)")
                #endif

                if !noAIOnly && isModelAvailable {
                    showingSummary = true
                    await generateSummary(
                        maxScrapingResults: resultsCount,
                        maxScrapingChars: scrapingChars,
                        summaryResults: [],
                        requestStartTime: sendStartTime,
                        requestID: requestID
                    )
                }
            }
        }
    }

    /// Toggles summary visibility and lazily generates it when first opened.
    private func toggleSummary() {
        guard !isNoAIMode else { return }
        showingSummary.toggle()
        if showingSummary && aiService.summary.isEmpty {
            Task {
                await generateSummary(summaryResults: searchResults)
            }
        }
    }

    /// Generates a synthesized answer from current search results.
    private func generateSummary(
        maxScrapingResults: Int? = nil,
        maxScrapingChars: Int? = nil,
        summaryResults: [SearchResult]? = nil,
        subQueries: [String]? = nil,
        webQueries: [String]? = nil,
        wikiQueries: [String]? = nil,
        requestStartTime: Date? = nil,
        requestID: UUID? = nil
    ) async {
        let effectiveStartTime = requestStartTime ?? Date()
        summaryStartTime = effectiveStartTime
        summaryElapsedSeconds = nil
        let isModelAvailable = FoundationModelAvailability.check().isAvailable
        let isConcise = TokenBudgeting.outputProfile(forResponseTokens: settings.maxResponseTokens).kind == .concise
        let ddgScrapeCap = settings.useDuckDuckGo ? settings.maxDuckDuckGoResults : 0
        let defaultScrapeResults = isConcise ? min(ddgScrapeCap, settings.useWikipedia ? 2 : 3) : ddgScrapeCap
        let defaultScrapeChars = isConcise ? min(defaultScrapingCharactersFromContextTokens, 2_500) : defaultScrapingCharactersFromContextTokens
        _ = await aiService.summarize(
            query: searchQuery,
            results: summaryResults ?? searchResults,
            maxScrapingResults: maxScrapingResults ?? defaultScrapeResults,
            maxScrapingChars: maxScrapingChars ?? defaultScrapeChars,
            temperature: settings.temperature,
            maxTokens: settings.maxResponseTokens,
            language: settings.language,
            maxDuckDuckGoResults: settings.maxDuckDuckGoResults,
            maxWikipediaResults: settings.maxWikipediaResults,
            useDuckDuckGo: settings.useDuckDuckGo,
            useWikipedia: settings.useWikipedia,
            subQueries: subQueries,
            webQueries: webQueries,
            wikiQueries: wikiQueries,
            generateAnswer: isModelAvailable,
            onSummaryPartialUpdate: { partial in
                if let requestID, activeSearchRequestID != requestID { return }
                if summaryElapsedSeconds == nil,
                   !partial.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    summaryElapsedSeconds = Date().timeIntervalSince(effectiveStartTime)
                }
            },
            onMatchingScores: { scores in
                Task { @MainActor in
                    if let requestID, activeSearchRequestID != requestID { return }
                    // AIService chunks the full overfetched `fetchedResults`
                    // array — wider than the displayed `searchResults` (capped
                    // at `resultsCount`). Without filtering, the overfetched
                    // URLs eat percentage points that never reach a visible
                    // card, so badges add up to less than 100%. Restrict to
                    // displayed URLs and renormalize so the visible total is
                    // always 100%, with largest-remainder rounding so the
                    // integer badges sum to exactly 100% too.
                    matchingScoresByURL = Self.rebalanceScores(
                        scores,
                        displayedURLs: Set(searchResults.map(\.url))
                    )
                }
            },
            onValidSourcesUpdated: { validSources in
                Task { @MainActor in
                    if let requestID, activeSearchRequestID != requestID { return }
                    searchResults = Array(validSources.prefix(settings.effectiveMaxSearchResults))
                }
            }
        )

        #if DEBUG
        if !aiService.summary.isEmpty {
            debugLog("Generated summary: \(aiService.summary)")
        }
        for metric in aiService.debugTimings {
            debugLog("\(metric.name): \(String(format: "%.3f s", metric.seconds))")
        }
        for note in aiService.debugNotes {
            debugLog(note)
        }
        #endif

        if let requestID, activeSearchRequestID != requestID { return }
        if summaryElapsedSeconds == nil,
           !aiService.summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            summaryElapsedSeconds = Date().timeIntervalSince(effectiveStartTime)
        }

        let trimmedSummary = aiService.summary.trimmingCharacters(in: .whitespacesAndNewlines)
        let citations = aiService.citations.trimmingCharacters(in: .whitespacesAndNewlines)
        registerSearchConversation(
            query: searchQuery,
            answer: trimmedSummary,
            citations: citations.isEmpty ? nil : citations
        )
    }

    private func registerSearchConversation(query: String, answer: String, citations: String? = nil) {
        let trimmedQuery = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedQuery.isEmpty else { return }
        chatService.modelContext = modelContext
        chatService.startConversationFromSearch(
            query: trimmedQuery,
            answer: answer,
            citations: citations
        )
    }

    /// Resets all search and summary state to the initial home screen.
    /// Cancels every in-flight search phase: rotates the request ID so
    /// pending RAG / summary tasks stop publishing, clears
    /// the busy flags, and tears down the AIService streaming state so a
    /// fresh search starts cleanly.
    private func cancelCurrentSearch() {
        activeSearchRequestID = UUID()
        // Flip the published flags so the UI swaps the stop button back to
        // send immediately. The discarded tasks will see the request-ID
        // mismatch and exit without touching state.
        aiService.isSummarizing = false
        searchService.isSearching = false
        summaryStartTime = nil
        summaryElapsedSeconds = nil
    }

    private func goHome() {
        activeSearchRequestID = UUID()
        searchQuery = ""
        searchResults = []
        hasAttemptedSearch = false
        matchingScoresByURL = [:]
        showingSummary = false
        isNoAIMode = false
        aiService.summary = ""
        aiService.citations = ""
        errorMessage = nil
        summaryStartTime = nil
        summaryElapsedSeconds = nil
        searchService.isSearching = false
        #if DEBUG
        aiService.debugTimings = []
        aiService.debugNotes = []
        #endif
    }

    private func consumeInitialQueryIfNeeded() {
        guard let initialQuery else { return }
        let trimmed = initialQuery.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            onInitialQueryHandled?()
            return
        }
        if searchQuery == trimmed && (searchService.isSearching || !searchResults.isEmpty) {
            onInitialQueryHandled?()
            return
        }
        searchQuery = trimmed
        onInitialQueryHandled?()
        performSearch()
    }

    // MARK: - Drag-and-drop

    private static let textFileExtensions: Set<String> = [
        "txt", "md", "markdown", "text"
    ]

    /// Persists dropped documents (PDF, Markdown, text) and images, then hands them to the host view
    /// (typically `ContentView`) via `onAttachmentsDropped`. That callback is
    /// responsible for switching to the Chat tab and seeding shared inputs.
    private func handleAttachmentDrop(_ providers: [NSItemProvider]) -> Bool {
        let accepted = providers.filter {
            $0.hasItemConformingToTypeIdentifier(UTType.pdf.identifier)
            || $0.hasItemConformingToTypeIdentifier(UTType.plainText.identifier)
            || $0.hasItemConformingToTypeIdentifier(UTType.text.identifier)
            || $0.hasItemConformingToTypeIdentifier(UTType.image.identifier)
            || $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier)
        }
        guard !accepted.isEmpty else { return false }

        for provider in accepted {
            if provider.hasItemConformingToTypeIdentifier(UTType.pdf.identifier) {
                loadDroppedPDF(from: provider)
                continue
            }
            if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier)
                || provider.hasItemConformingToTypeIdentifier(UTType.text.identifier) {
                loadDroppedTextFile(from: provider)
                continue
            }
            if provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) {
                loadDroppedImage(from: provider)
                continue
            }
            loadDroppedFileURL(from: provider)
        }

        return true
    }

    private func loadDroppedPDF(from provider: NSItemProvider) {
        provider.loadFileRepresentation(forTypeIdentifier: UTType.pdf.identifier) { url, _ in
            guard let url,
                  let persisted = DroppedPDFStore.persist(url, preferredFileName: provider.suggestedName) else {
                return
            }
            Task { @MainActor in
                onAttachmentsDropped?([persisted], [])
            }
        }
    }

    private func loadDroppedTextFile(from provider: NSItemProvider) {
        let typeIdentifier = provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier)
            ? UTType.plainText.identifier
            : UTType.text.identifier
        provider.loadFileRepresentation(forTypeIdentifier: typeIdentifier) { url, _ in
            guard let url,
                  let persisted = DroppedTextFileStore.persist(url, preferredFileName: provider.suggestedName) else {
                return
            }
            Task { @MainActor in
                onAttachmentsDropped?([persisted], [])
            }
        }
    }

    private func loadDroppedImage(from provider: NSItemProvider) {
        provider.loadFileRepresentation(forTypeIdentifier: UTType.image.identifier) { url, _ in
            guard let url,
                  let persisted = DroppedImageStore.persist(
                    url,
                    preferredFileName: provider.suggestedName ?? url.lastPathComponent
                  ) else {
                return
            }
            Task { @MainActor in
                onAttachmentsDropped?([], [persisted])
            }
        }
    }

    private func loadDroppedFileURL(from provider: NSItemProvider) {
        _ = provider.loadObject(ofClass: URL.self) { url, _ in
            guard let fileURL = url else { return }
            let ext = fileURL.pathExtension.lowercased()
            if ext == "pdf" {
                guard let persisted = DroppedPDFStore.persist(fileURL) else { return }
                Task { @MainActor in
                    onAttachmentsDropped?([persisted], [])
                }
            } else if Self.textFileExtensions.contains(ext) {
                guard let persisted = DroppedTextFileStore.persist(fileURL) else { return }
                Task { @MainActor in
                    onAttachmentsDropped?([persisted], [])
                }
            } else if Self.imageFileExtensions.contains(ext) {
                guard let persisted = DroppedImageStore.persist(fileURL) else { return }
                Task { @MainActor in
                    onAttachmentsDropped?([], [persisted])
                }
            }
        }
    }
}

// MARK: - Search Result Card
/// Displays one search result row with link, source host, and snippet preview.
struct SearchResultCard: View {
    let result: SearchResult
    /// RAG match-score percentage in `[0, 100]`, or `nil` while RAG scoring is pending.
    var matchingScore: Double? = 0
    /// UI language for accessibility-label localisation. Defaults to English.
    var accessibilityLanguage: ModelLanguage = .english
    var isReaderViewAndSummaryEnabled: Bool = false
    var isWebSummariesEnabled: Bool {
        get { isReaderViewAndSummaryEnabled }
        set { isReaderViewAndSummaryEnabled = newValue }
    }
    var onRequestSummary: ((SearchResult) -> Void)? = nil
    @Environment(\.appFontScale) private var appFontScale

    private var badgeSize: CGFloat { max(26, (34 * appFontScale).rounded()) }
    private var badgeTrailingReserve: CGFloat { badgeSize + 12 }

    #if canImport(UIKit)
    private func openURLInSafari(_ url: URL) {
        DispatchQueue.main.async {
            let safariViewController = SFSafariViewController(url: url)
            safariViewController.modalPresentationStyle = .fullScreen

            if let windowScene = UIApplication.shared.connectedScenes.first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
               let rootViewController = windowScene.windows.first?.rootViewController {
                rootViewController.present(safariViewController, animated: true, completion: nil)
            } else {
                // Fallback to UIApplication.open if SFSafariViewController presentation fails
                UIApplication.shared.open(url, options: [:], completionHandler: nil)
            }
        }
    }
    #endif

    private func handleTitleTap() {
        if isReaderViewAndSummaryEnabled, let onRequestSummary {
            onRequestSummary(result)
            return
        }
        guard let url = URL(string: result.url) else { return }
        #if os(macOS)
        NSWorkspace.shared.open(url)
        #elseif canImport(UIKit)
        openURLInSafari(url)
        #endif
    }

    /// Renders one result card with title link, host, and snippet.
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Title and URL sit in the same horizontal band as the
            // top-right MatchScoreBadge overlay (34pt + 8pt padding ≈ 44pt),
            // so they reserve trailing space to keep text from running
            // under the ring.
            Button(action: handleTitleTap) {
                Text(result.title)
                    .scaledFont(.headline)
                    .foregroundColor(.accentColor)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .buttonStyle(.plain)
            .padding(.trailing, badgeTrailingReserve)

            // URL
            Text(formatURL(result.url))
                .scaledFont(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
                .padding(.trailing, badgeTrailingReserve)

            // Snippet (starts below the badge band; full width OK)
            Text(result.snippet)
                .scaledFont(.body)
                .foregroundColor(.primary)
                .lineLimit(5)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .subtleTile(cornerRadius: 12)
        .contentShape(Rectangle())
        .overlay(alignment: .topTrailing) {
            if let matchingScore {
                MatchScoreBadge(percent: matchingScore, language: accessibilityLanguage)
                    .padding(8)
            } else {
                ZStack {
                    Circle()
                        .stroke(Color.secondary.opacity(0.25), lineWidth: 3)
                    ProgressView()
                        .controlSize(.mini)
                }
                .frame(width: badgeSize, height: badgeSize)
                .padding(8)
                .accessibilityLabel(L.t("search.results.scoring", language: accessibilityLanguage))
            }
        }
        .onTapGesture {
            handleTitleTap()
        }
    }

    /// Extracts a readable host from a URL string.
    private func formatURL(_ urlString: String) -> String {
        guard let url = URL(string: urlString),
              let host = url.host else {
            return urlString
        }
        return host
    }
}

// MARK: - Placeholders
/// Skeleton placeholder matching `SearchResultCard` while search sources are idle or being fetched.
struct SearchResultPlaceholderCard: View {
    var isAnimating: Bool = true
    @State private var pulse = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color.primary.opacity(0.12))
                .frame(height: 16)
                .padding(.trailing, 52)

            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(Color.primary.opacity(0.08))
                .frame(width: 140, height: 11)

            VStack(alignment: .leading, spacing: 6) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.primary.opacity(0.09))
                    .frame(height: 12)
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.primary.opacity(0.09))
                    .frame(maxWidth: 240)
                    .frame(height: 12)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .subtleTile(cornerRadius: 12)
        .overlay(alignment: .topTrailing) {
            Circle()
                .stroke(Color.primary.opacity(0.12), lineWidth: 3)
                .frame(width: 34, height: 34)
                .padding(8)
        }
        .opacity(isAnimating ? (pulse ? 0.45 : 0.95) : 0.65)
        .animation(
            isAnimating ? .easeInOut(duration: 0.9).repeatForever(autoreverses: true) : nil,
            value: pulse
        )
        .onAppear {
            if isAnimating {
                pulse = true
            }
        }
        .accessibilityHidden(true)
    }
}

/// Skeleton placeholder inside `summaryCard` while awaiting the first AI Summary token.
struct SummaryAnswerPlaceholder: View {
    @State private var pulse = false

    var body: some View {
        GeometryReader { geo in
            let w = max(0, geo.size.width)
            VStack(alignment: .leading, spacing: 8) {
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.primary.opacity(0.12))
                    .frame(width: w, height: 13)
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.primary.opacity(0.10))
                    .frame(width: w * 0.96, height: 13)
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.primary.opacity(0.10))
                    .frame(width: w * 0.88, height: 13)
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(Color.primary.opacity(0.08))
                    .frame(width: w * 0.62, height: 13)
            }
        }
        .frame(height: 76)
        .opacity(pulse ? 0.45 : 0.95)
        .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: pulse)
        .onAppear { pulse = true }
        .accessibilityHidden(true)
    }
}

// MARK: - Feature Row
/// Displays one feature line in the search welcome screen.
struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String

    /// Renders one welcome-screen feature row with icon and text.
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .scaledFont(.title2)
                .foregroundColor(.accentColor)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .scaledFont(.subheadline)
                    .fontWeight(.semibold)
                Text(description)
                    .scaledFont(.caption)
                    .foregroundColor(.secondary)
            }
        }
    }
}

// MARK: - Reader HTML WebView
/// Renders Reeeed's styled Reader HTML inside a WKWebView, dynamically sizing to document height
/// and forwarding scroll events to the enclosing unified SwiftUI ScrollView.
struct ReaderHTMLWebView: View {
    let html: String
    let baseURL: URL?
    @Binding var contentHeight: CGFloat
    var onLinkClicked: ((URL) -> Void)? = nil
    @Environment(\.appFontScale) private var appFontScale

    var body: some View {
        ReaderHTMLWebViewRepresentable(
            html: html,
            baseURL: baseURL,
            fontScale: appFontScale,
            contentHeight: $contentHeight,
            onLinkClicked: onLinkClicked
        )
    }

    /// Injects or updates root `font-size` percentage styling in Reader HTML so articles follow `appFontScale`.
    nonisolated static func applyingFontScale(_ scale: CGFloat, to html: String) -> String {
        let percent = max(50, Int((scale * 100).rounded()))
        let styleTag = "<style id=\"silicia-font-scale\">html { font-size: \(percent)% !important; } body { font-size: 1rem !important; }</style>"
        if let headCloseRange = html.range(of: "</head>", options: .caseInsensitive) {
            var modified = html
            modified.insert(contentsOf: "\n" + styleTag + "\n", at: headCloseRange.lowerBound)
            return modified
        }
        return styleTag + "\n" + html
    }
}

#if os(macOS)
private final class NonScrollingWKWebView: WKWebView {
    override func scrollWheel(with event: NSEvent) {
        // Forward trackpad and mouse scroll wheel events directly to the enclosing SwiftUI ScrollView
        nextResponder?.scrollWheel(with: event)
    }
}

private struct ReaderHTMLWebViewRepresentable: NSViewRepresentable {
    let html: String
    let baseURL: URL?
    let fontScale: CGFloat
    @Binding var contentHeight: CGFloat
    let onLinkClicked: ((URL) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(contentHeight: $contentHeight, onLinkClicked: onLinkClicked)
    }

    func makeNSView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let userContentController = WKUserContentController()
        userContentController.add(context.coordinator, name: "heightChange")
        config.userContentController = userContentController

        let webView = NonScrollingWKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.setValue(false, forKey: "drawsBackground")
        context.coordinator.loadIfNeeded(html: html, baseURL: baseURL, fontScale: fontScale, into: webView)
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {
        context.coordinator.onLinkClicked = onLinkClicked
        context.coordinator.loadIfNeeded(html: html, baseURL: baseURL, fontScale: fontScale, into: webView)
    }

    static func dismantleNSView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "heightChange")
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        @Binding var contentHeight: CGFloat
        var onLinkClicked: ((URL) -> Void)?
        private var lastLoadedHTML: String = ""
        private var lastLoadedBaseURL: URL? = nil
        private var lastAppliedFontScale: CGFloat = 1.0

        init(contentHeight: Binding<CGFloat>, onLinkClicked: ((URL) -> Void)?) {
            self._contentHeight = contentHeight
            self.onLinkClicked = onLinkClicked
        }

        func loadIfNeeded(html: String, baseURL: URL?, fontScale: CGFloat, into webView: WKWebView) {
            if html != lastLoadedHTML || baseURL != lastLoadedBaseURL {
                lastLoadedHTML = html
                lastLoadedBaseURL = baseURL
                lastAppliedFontScale = fontScale
                let htmlWithMathJax = WebScrapingService.injectMathJax(into: html)
                let scaledHTML = ReaderHTMLWebView.applyingFontScale(fontScale, to: htmlWithMathJax)
                webView.loadHTMLString(scaledHTML, baseURL: baseURL)
            } else if abs(fontScale - lastAppliedFontScale) > 0.001 {
                lastAppliedFontScale = fontScale
                let percent = max(50, Int((fontScale * 100).rounded()))
                let js = """
                (function() {
                    document.documentElement.style.setProperty('font-size', '\(percent)%', 'important');
                    var h = Math.max(document.body.scrollHeight, document.documentElement.scrollHeight);
                    if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.heightChange) {
                        window.webkit.messageHandlers.heightChange.postMessage(h);
                    }
                })();
                """
                webView.evaluateJavaScript(js, completionHandler: nil)
            }
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "heightChange", let height = message.body as? CGFloat, height > 100 {
                DispatchQueue.main.async {
                    if abs(self.contentHeight - height) > 5 {
                        self.contentHeight = height
                    }
                }
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            let script = """
            (function() {
                function report() {
                    var h = Math.max(document.body.scrollHeight, document.documentElement.scrollHeight);
                    if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.heightChange) {
                        window.webkit.messageHandlers.heightChange.postMessage(h);
                    }
                }
                report();
                if (window.ResizeObserver) {
                    new ResizeObserver(report).observe(document.body);
                }
                if (window.MathJax && window.MathJax.typesetPromise) {
                    window.MathJax.typesetPromise().then(report);
                }
                window.addEventListener('load', report);
                setTimeout(report, 300);
                setTimeout(report, 1000);
            })();
            """
            webView.evaluateJavaScript(script, completionHandler: nil)
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            if navigationAction.navigationType == .linkActivated,
               let url = navigationAction.request.url {
                onLinkClicked?(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}
#elseif canImport(UIKit)
private struct ReaderHTMLWebViewRepresentable: UIViewRepresentable {
    let html: String
    let baseURL: URL?
    let fontScale: CGFloat
    @Binding var contentHeight: CGFloat
    let onLinkClicked: ((URL) -> Void)?

    func makeCoordinator() -> Coordinator {
        Coordinator(contentHeight: $contentHeight, onLinkClicked: onLinkClicked)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        let userContentController = WKUserContentController()
        userContentController.add(context.coordinator, name: "heightChange")
        config.userContentController = userContentController

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        context.coordinator.loadIfNeeded(html: html, baseURL: baseURL, fontScale: fontScale, into: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.onLinkClicked = onLinkClicked
        context.coordinator.loadIfNeeded(html: html, baseURL: baseURL, fontScale: fontScale, into: webView)
    }

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "heightChange")
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler {
        @Binding var contentHeight: CGFloat
        var onLinkClicked: ((URL) -> Void)?
        private var lastLoadedHTML: String = ""
        private var lastLoadedBaseURL: URL? = nil
        private var lastAppliedFontScale: CGFloat = 1.0

        init(contentHeight: Binding<CGFloat>, onLinkClicked: ((URL) -> Void)?) {
            self._contentHeight = contentHeight
            self.onLinkClicked = onLinkClicked
        }

        func loadIfNeeded(html: String, baseURL: URL?, fontScale: CGFloat, into webView: WKWebView) {
            if html != lastLoadedHTML || baseURL != lastLoadedBaseURL {
                lastLoadedHTML = html
                lastLoadedBaseURL = baseURL
                lastAppliedFontScale = fontScale
                let htmlWithMathJax = WebScrapingService.injectMathJax(into: html)
                let scaledHTML = ReaderHTMLWebView.applyingFontScale(fontScale, to: htmlWithMathJax)
                webView.loadHTMLString(scaledHTML, baseURL: baseURL)
            } else if abs(fontScale - lastAppliedFontScale) > 0.001 {
                lastAppliedFontScale = fontScale
                let percent = max(50, Int((fontScale * 100).rounded()))
                let js = """
                (function() {
                    document.documentElement.style.setProperty('font-size', '\(percent)%', 'important');
                    var h = Math.max(document.body.scrollHeight, document.documentElement.scrollHeight);
                    if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.heightChange) {
                        window.webkit.messageHandlers.heightChange.postMessage(h);
                    }
                })();
                """
                webView.evaluateJavaScript(js, completionHandler: nil)
            }
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "heightChange", let height = message.body as? CGFloat, height > 100 {
                DispatchQueue.main.async {
                    if abs(self.contentHeight - height) > 5 {
                        self.contentHeight = height
                    }
                }
            }
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            let script = """
            (function() {
                function report() {
                    var h = Math.max(document.body.scrollHeight, document.documentElement.scrollHeight);
                    if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.heightChange) {
                        window.webkit.messageHandlers.heightChange.postMessage(h);
                    }
                }
                report();
                if (window.ResizeObserver) {
                    new ResizeObserver(report).observe(document.body);
                }
                if (window.MathJax && window.MathJax.typesetPromise) {
                    window.MathJax.typesetPromise().then(report);
                }
                window.addEventListener('load', report);
                setTimeout(report, 300);
                setTimeout(report, 1000);
            })();
            """
            webView.evaluateJavaScript(script, completionHandler: nil)
        }

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            if navigationAction.navigationType == .linkActivated,
               let url = navigationAction.request.url {
                onLinkClicked?(url)
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }
    }
}
#endif

#Preview {
    SearchView(chatService: ChatService())
        .frame(width: 800, height: 600)
}
