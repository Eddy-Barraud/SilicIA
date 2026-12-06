# Graph Report - SilicIA  (2026-12-06)

## Corpus Check
- 122 files · ~124,899 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 15 file(s) not represented in the graph (top: (none) 5, .entitlements 3, .plist 2)

## Summary
- 1656 nodes · 4063 edges · 109 communities (62 shown, 47 thin omitted)
- Extraction: 94% EXTRACTED · 6% INFERRED · 0% AMBIGUOUS · INFERRED: 248 edges (avg confidence: 0.85)
- Token cost: 28,277 input · 3,500 output

## Graph Freshness
- Built from commit: `87722c7c`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- String
- ChatService
- TokenBudgeting
- ReaderHTMLWebViewRepresentable
- ChatView
- WebScrapingService
- Sendable
- ContentView
- SearchView
- ModelOutputLaTeXSanitizer
- MarkdownContentView
- generate_slides_ipad.py
- ShareViewController
- steps
- SourceFunnel
- env
- steps
- Coordinator
- ToolCallGovernor
- steps
- CalculatorTool
- Foundation
- .acquireSession
- SilicIA
- SearchView.swift
- ConversationsListView
- PurchaseManager
- Sendable
- .loadPrompt
- LocalizationService
- AppSettings
- ModelLanguage
- CodingKeys
- .testMainViewsRenderWithoutCrashing
- DynamicSessionCoordinator
- OpenSilicIASearchIntent
- GraphEdge
- .acquireSession
- WebSearchService
- DateTimeTool
- ToolTranscriptRecorder
- SwiftUI
- MarkdownBlock
- AIService
- RAGSearchTool
- SharedTopBarView
- ContextSourceKind
- SwiftUI
- DebugRAGStorage
- MonetizationTests
- AppSettingsStoreTests
- bug_report.md
- github-helper.sh
- pull_request_template.md
- SilicIAApp.swift
- StreamingLaTeXText
- WebScrapingService.swift
- feature_request.md
- NSItemProvider
- SearchView.swift
- Local Processing Guarantee
- convert.sh
- build.sh
- build-and-run.sh
- run.sh
- Offline Chat Mode
- Token Budgeting Engine
- Dynamic workflows with `run_workflow`
- View
- ChatService.swift
- Entitlements
- test.swift
- SilicIAApp
- DroppedFileStore
- URL
- AppDelegate
- String
- WebSearchService.swift
- SearchError
- .persist
- .persist
- run_graph_gen.sh
- SharedSettingsView

## God Nodes (most connected - your core abstractions)
1. `ChatService` - 90 edges
2. `ModelLanguage` - 88 edges
3. `SearchView` - 73 edges
4. `ChatView` - 71 edges
5. `WebSearchService` - 57 edges
6. `RAGContextService` - 52 edges
7. `AppSettings` - 52 edges
8. `AIService` - 42 edges
9. `WebScrapingService` - 41 edges
10. `SearchResult` - 37 edges

## Surprising Connections (you probably didn't know these)
- `Calling tools from the script` --references--> `ToolError`  [INFERRED]
  skills/system/run-workflow/SKILL.md → SilicIA/Services/Tools/ToolCallGovernor.swift
- `Multi-Language UI & Prompts` --implements--> `ModelLanguage`  [EXTRACTED]
  README.md → SilicIA/Models/AppSettings.swift
- `SilicIATests Suite` --references--> `WebSearchServiceTests`  [INFERRED]
  BUILDING.md → SilicIATests/WebSearchServiceTests.swift
- `Local Processing Guarantee` --rationale_for--> `AIService`  [INFERRED]
  Privacy.md → SilicIA/Services/AIService.swift
- `SilicIA Brand Identity & Icon Assets` --references--> `SilicIA Assistant`  [INFERRED]
  logo/appicon_big.png → README.md

## Import Cycles
- None detected.

## Communities (109 total, 47 thin omitted)

### Community 0 - "String"
Cohesion: 0.09
Nodes (14): Accelerate, MarkdownSegment, prose, table, QueryTermData, RAGChunk, RAGChunker, RAGCitationFormatter (+6 more)

### Community 1 - "ChatService"
Cohesion: 0.07
Nodes (14): SwiftData Chat Persistence, .body, Conversation, Message, Search Tool Calling Definition, ChatMessage, ChatService, PDFPageBatch (+6 more)

### Community 2 - "TokenBudgeting"
Cohesion: 0.14
Nodes (9): RAG Retrieval Pipeline, TokenBudgeting, TokenBudgetSliderView, .body, .estimatedContextWords, .estimatedOutputWords, .outputProfile, .profileBadgeColor (+1 more)

### Community 3 - "ReaderHTMLWebViewRepresentable"
Cohesion: 0.12
Nodes (5): NonScrollingWKWebView, ReaderHTMLWebView, .body, ReaderHTMLWebViewRepresentable, Coordinator

### Community 4 - "ChatView"
Cohesion: 0.08
Nodes (19): ChatView, .attachmentMenu, .body, .chatHeaderView, CitationLink, .composerView, .effectiveIsWebSearchEnabled, .effectiveUseDuckDuckGo (+11 more)

### Community 5 - "WebScrapingService"
Cohesion: 0.07
Nodes (17): SilicIATests Suite, HTMLSanitizer, HTMLConversionError, conversionFailed, emptyContent, .errorDescription, excessiveDOMDepth, excessiveElementCount (+9 more)

### Community 6 - "Sendable"
Cohesion: 0.11
Nodes (9): ImageIO, ArticleRowProjection, ImageAnalysisResult, .isEmpty, ImageAnalysisService, LayoutObservation, PDFPageAnalysisResult, .isEmpty (+1 more)

### Community 7 - "ContentView"
Cohesion: 0.09
Nodes (18): FoundationModelAvailability, Reason, deviceNotEligible, .isUserFixable, modelNotReady, notEnabled, other, .stringValue (+10 more)

### Community 8 - "SearchView"
Cohesion: 0.08
Nodes (22): Search Prompt Instructions, SearchView, .body, .chatButtonTitle, .defaultScrapingCharactersFromContextTokens, .effectiveContextTokens, .emptyStateView, .exampleQueryChips (+14 more)

### Community 9 - "ModelOutputLaTeXSanitizer"
Cohesion: 0.20
Nodes (3): LaTeXStreamSegmenter, ModelOutputLaTeXSanitizer, .body

### Community 10 - "MarkdownContentView"
Cohesion: 0.23
Nodes (4): MarkdownBlockParser, MarkdownContentView, .body, .scaleID

### Community 11 - "generate_slides_ipad.py"
Cohesion: 0.10
Nodes (16): draw_text_wrapped(), load_font(), main(), make_phone_mockup(), pill_badge(), radial_glow(), render_slide(), vertical_gradient() (+8 more)

### Community 13 - "steps"
Cohesion: 0.07
Nodes (26): GitHub Automation & CI, env, runs-on, steps, CODE_SIGN_IDENTITY, CODE_SIGNING_ALLOWED, CODE_SIGNING_REQUIRED, DEVELOPMENT_TEAM (+18 more)

### Community 14 - "SourceFunnel"
Cohesion: 0.12
Nodes (14): Arguments, SearchSourcesTool, SingleQueryArguments, WebOnlyArguments, WebOnlySingleQueryArguments, WebSourcesTool, WikiFastArguments, WikiFastOnlyArguments (+6 more)

### Community 15 - "env"
Cohesion: 0.08
Nodes (25): APPLE_APP_SPECIFIC_PASSWORD, APPLE_ID, APPLE_TEAM_ID, BUILD_CERTIFICATE_BASE64, GITHUB_TOKEN, P12_PASSWORD, jobs, release (+17 more)

### Community 16 - "steps"
Cohesion: 0.08
Nodes (25): CODE_SIGN_IDENTITY, CODE_SIGNING_ALLOWED, CODE_SIGNING_REQUIRED, DEVELOPMENT_TEAM, jobs, test, name, on (+17 more)

### Community 17 - "Coordinator"
Cohesion: 0.15
Nodes (3): Coordinator, KeyboardDismissTapOverlay, WindowTrackingView

### Community 18 - "ToolCallGovernor"
Cohesion: 0.15
Nodes (13): Decision, allow, .description, duplicate, .refusalMessage, toolBudgetReached, totalBudgetReached, ToolCallGovernor (+5 more)

### Community 19 - "steps"
Cohesion: 0.08
Nodes (23): env, runs-on, steps, CODE_SIGN_IDENTITY, CODE_SIGNING_ALLOWED, CODE_SIGNING_REQUIRED, DEVELOPMENT_TEAM, jobs (+15 more)

### Community 21 - "Foundation"
Cohesion: 0.26
Nodes (3): Foundation, FoundationModels, Observation

### Community 22 - ".acquireSession"
Cohesion: 0.28
Nodes (4): DynamicSessionStateStore, .current, PrewarmKey, Snapshot

### Community 24 - "SearchView.swift"
Cohesion: 0.36
Nodes (5): SearchResultCard, .badgeSize, .badgeTrailingReserve, .body, .isWebSummariesEnabled

### Community 25 - "ConversationsListView"
Cohesion: 0.16
Nodes (3): ConversationsListView, .body, .language

### Community 27 - "Sendable"
Cohesion: 0.13
Nodes (10): BenchmarkSummary, ChunkExtractionReport, GraphEdge, GraphGenBenchmarkMain, GraphPDFRenderer, BubbleNode, KnowledgeGraphBuilder, MarkdownChunk (+2 more)

### Community 28 - ".loadPrompt"
Cohesion: 0.11
Nodes (15): ModelLanguage, .code, english, french, .nlLanguage, spanish, System Prompt Framework, BundleToken (+7 more)

### Community 29 - "LocalizationService"
Cohesion: 0.22
Nodes (4): Multi-Language UI & Prompts, LocalizationService, LocalizationTests, .service

### Community 30 - "AppSettings"
Cohesion: 0.08
Nodes (17): AppSettings, .effectiveMaxSearchResults, .fontScaleFactor, .fontSizeAdjustmentPercent, .formattedFontSizeAdjustment, .isFastInternetSearchEnabled, .isOffline, .isReaderViewAndSummaryEnabled (+9 more)

### Community 31 - "ModelLanguage"
Cohesion: 0.11
Nodes (16): AppTab, chat, .id, searchAssist, .selectedTab, OutputProfile, .reasoningLevel, OutputProfileKind (+8 more)

### Community 32 - "CodingKeys"
Cohesion: 0.11
Nodes (18): CodingKeys, fontSizeAdjustmentPercent, isReaderViewAndSummaryEnabled, isWebSummariesEnabled, language, maxContextTokens, maxDuckDuckGoResults, maxResponseTokens (+10 more)

### Community 33 - ".testMainViewsRenderWithoutCrashing"
Cohesion: 0.21
Nodes (4): ContentView, .language, .selectedTabBinding, ViewRenderingTests

### Community 34 - "DynamicSessionCoordinator"
Cohesion: 0.16
Nodes (8): DynamicSessionCoordinator, .currentSnapshot, DynamicSessionMode, chat, chatFallback, searchQueryGeneration, searchSummary, webPageSummary

### Community 35 - "OpenSilicIASearchIntent"
Cohesion: 0.17
Nodes (4): AppIntents, SilicIAAppShortcuts, .appShortcuts, OpenSilicIASearchIntent

### Community 36 - "GraphEdge"
Cohesion: 0.19
Nodes (8): FilePickerKind, .allowedContentTypes, image, pdf, ChunkGraph, ExtractedTriple, GraphEdge, KnowledgeGraphBuilder

### Community 37 - ".acquireSession"
Cohesion: 0.29
Nodes (4): SilicIADynamicInstructions, .body, SilicIADynamicProfile, .body

### Community 39 - "WebSearchService"
Cohesion: 0.06
Nodes (13): Dual Web Search Architecture, Dual Web Search Showcase, WikipediaSource, online, wikiFast, SearchResponse, SearchResult, WebSearchService (+5 more)

### Community 40 - "DateTimeTool"
Cohesion: 0.29
Nodes (6): Arguments, DateTimeTool, Mode, both, dateOnly, timeOnly

### Community 42 - "SwiftUI"
Cohesion: 0.15
Nodes (6): AppKit, NetworkConstants, PlatformClipboard, SwiftUI, UIKit, UniformTypeIdentifiers

### Community 43 - "MarkdownBlock"
Cohesion: 0.20
Nodes (10): MarkdownBlock, code, heading, horizontalRule, .id, orderedList, paragraph, quote (+2 more)

### Community 44 - "AIService"
Cohesion: 0.20
Nodes (4): AIService, TimingMetric, Duration, .secondsValue

### Community 45 - "RAGSearchTool"
Cohesion: 0.28
Nodes (3): Arguments, RAGSearchTool, ToolKitTests

### Community 46 - "SharedTopBarView"
Cohesion: 0.31
Nodes (3): SharedTopBarView, .body, .settings

### Community 47 - "ContextSourceKind"
Cohesion: 0.18
Nodes (11): ContextSourceKind, .displayName, .id, offline, .systemImage, web, wiki, AppSettingsStore (+3 more)

### Community 48 - "SwiftUI"
Cohesion: 0.20
Nodes (6): MatchScoreBadge, .badgeDimension, .body, .clampedPercent, .displayPercent, .progress

### Community 49 - "DebugRAGStorage"
Cohesion: 0.20
Nodes (5): DebugRAGStorage, .debugRootDirectory, .promptsDirectory, .rankedChunksDirectory, .webpagesDirectory

### Community 52 - "bug_report.md"
Cohesion: 0.22
Nodes (8): Actual Behavior, Additional Context, Describe the Bug, Environment, Error Logs, Expected Behavior, Screenshots, Steps to Reproduce

### Community 53 - "github-helper.sh"
Cohesion: 0.52
Nodes (6): check_build_status(), check_repo_stats(), create_feature_branch(), print_menu(), github-helper.sh script, view_recent_commits()

### Community 54 - "pull_request_template.md"
Cohesion: 0.22
Nodes (8): Additional Notes, Changes Made, Checklist, Description, Related Issues, Screenshots (if applicable), Testing, Type of Change

### Community 55 - "SilicIAApp.swift"
Cohesion: 0.18
Nodes (8): App Store Short Description, Build & Tooling Configuration, Build Scripts (scripts/build.sh), Contributing Guidelines, SilicIA Brand Identity & Icon Assets, SilicIA Assistant, Math & Factorial UI Rendering, SwiftData

### Community 56 - "StreamingLaTeXText"
Cohesion: 0.25
Nodes (4): LaTeXSwiftUI, StreamingLaTeXText, .foreground, .scaleID

### Community 57 - "WebScrapingService.swift"
Cohesion: 0.40
Nodes (4): HTMLToMarkdown, URL Context Extraction, Reeeed, Multi-Context Chat Showcase

### Community 58 - "feature_request.md"
Cohesion: 0.40
Nodes (4): Additional Context, Describe Alternatives You've Considered, Describe the Solution You'd Like, Is Your Feature Request Related to a Problem?

### Community 61 - "SearchView.swift"
Cohesion: 0.17
Nodes (9): SafariServices, FeatureRow, .body, SearchResultPlaceholderCard, .body, .summaryCard, SummaryAnswerPlaceholder, .body (+1 more)

### Community 62 - "Local Processing Guarantee"
Cohesion: 0.40
Nodes (5): Local Processing Guarantee, SilicIA Privacy Policy, On-Device LLM (Apple Intelligence), Local LLM Chat Showcase, Privacy Feature Showcase

### Community 69 - "Dynamic workflows with `run_workflow`"
Cohesion: 0.20
Nodes (9): Agents that keep their context, Behavior to know, Calling tools from the script, Dynamic workflows with `run_workflow`, Example, Primitives, Reading earlier conversation steps, Script rules (+1 more)

### Community 70 - "View"
Cohesion: 0.08
Nodes (14): AppFont, AppFontScaleKey, EnvironmentValues, .appFontScale, ScaledFixedFontModifier, ScaledTextStyleModifier, View, MessageBubbleGlass (+6 more)

### Community 71 - "ChatService.swift"
Cohesion: 0.25
Nodes (7): CoreGraphics, NaturalLanguage, os, PDFKit, ChunkGraph, ExtractedTriple, Vision

### Community 72 - "Entitlements"
Cohesion: 0.21
Nodes (5): Entitlements, .canAttachDocuments, .canExceedFreeOutputTokens, .canUseMultipleWebSourcesPerProvider, .hasPremiumAccess

### Community 75 - "SilicIAApp"
Cohesion: 0.29
Nodes (3): SilicIAApp, .body, .rootWindowContent

### Community 82 - "WebSearchService.swift"
Cohesion: 0.32
Nodes (4): Combine, WikipediaSearchFallbackPage, WikipediaSearchFallbackResponse, StoreKit

### Community 87 - "SearchError"
Cohesion: 0.25
Nodes (7): SearchError, botChallengeDetected, .errorDescription, invalidResponse, invalidURL, networkError, parsingFailed

### Community 88 - ".persist"
Cohesion: 0.29
Nodes (4): PDF Analysis & Grounding, PDF Context & Citation Showcase, DroppedPDFStore, .storageDirectory

### Community 107 - "SharedSettingsView"
Cohesion: 0.25
Nodes (6): ChatViewMode, full, pdfTalkme, SharedSettingsView, .body, .settings

## Knowledge Gaps
- **204 isolated node(s):** `WebKit`, `.isRAGScorePending`, `.expectsExternalSources`, `.isEmptySearchState`, `.settings` (+199 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 509 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **47 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `ChatService` connect `ChatService` to `String`, `.testMainViewsRenderWithoutCrashing`, `TokenBudgeting`, `ReaderHTMLWebViewRepresentable`, `ChatView`, `WebScrapingService`, `ChatService.swift`, `Entitlements`, `WebSearchService`, `SearchView`, `DroppedFileStore`?**
  _High betweenness centrality (0.125) - this node is a cross-community bridge._
- **Are the 11 inferred relationships involving `ChatService` (e.g. with `ContentView` and `Search Tool Calling Definition`) actually correct?**
  _`ChatService` has 11 INFERRED edges - model-reasoned connections that need verification._
- **What connects `WebKit`, `.isRAGScorePending`, `.expectsExternalSources` to the rest of the system?**
  _204 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `String` be split into smaller, more focused modules?**
  _Cohesion score 0.08563611491108071 - nodes in this community are weakly interconnected._
- **Why does `ModelLanguage` connect `.loadPrompt` to `String`, `ChatService`, `TokenBudgeting`, `Sendable`, `ContentView`, `SourceFunnel`, `SearchView.swift`, `ConversationsListView`, `LocalizationService`, `AppSettings`, `ModelLanguage`, `.testMainViewsRenderWithoutCrashing`, `WebSearchService`, `DateTimeTool`, `AIService`, `RAGSearchTool`, `SwiftUI`, `ChatService.swift`, `String`?**
  _High betweenness centrality (0.116) - this node is a cross-community bridge._
- **Are the 5 inferred relationships involving `SearchView` (e.g. with `.body` and `Search Prompt Instructions`) actually correct?**
  _`SearchView` has 5 INFERRED edges - model-reasoned connections that need verification._
- **Should `ChatService` be split into smaller, more focused modules?**
  _Cohesion score 0.06585314538186408 - nodes in this community are weakly interconnected._