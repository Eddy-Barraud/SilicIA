# Graph Report - SilicIA  (2026-12-06)

## Corpus Check
- 121 files · ~123,596 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 15 file(s) not represented in the graph (top: (none) 5, .entitlements 3, .plist 2)

## Summary
- 1615 nodes · 3972 edges · 110 communities (61 shown, 49 thin omitted)
- Extraction: 94% EXTRACTED · 6% INFERRED · 0% AMBIGUOUS · INFERRED: 242 edges (avg confidence: 0.85)
- Token cost: 28,277 input · 3,500 output

## Graph Freshness
- Built from commit: `917beb03`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- String
- ChatService
- AIService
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
- DroppedFileStore
- PurchaseManager
- Sendable
- .loadPrompt
- LocalizationService
- AppSettings
- OutputProfileKind
- CodingKeys
- .testMainViewsRenderWithoutCrashing
- DynamicSessionCoordinator
- OpenSilicIASearchIntent
- GraphEdge
- .acquireSession
- ModelLanguage
- WebSearchService
- DateTimeTool
- ToolTranscriptRecorder
- SearchView.swift
- MarkdownBlock
- MonetizationTests
- RAGSearchTool
- SharedTopBarView
- ContextSourceKind
- SwiftUI
- DebugRAGStorage
- AppSettingsStoreTests
- bug_report.md
- github-helper.sh
- pull_request_template.md
- SwiftUI
- MessageBubbleGlass
- Entitlements
- feature_request.md
- NSItemProvider
- StreamingLaTeXText
- .assemble
- convert.sh
- build.sh
- build-and-run.sh
- run.sh
- Offline Chat Mode
- Token Budgeting Engine
- Dynamic workflows with `run_workflow`
- View
- ChatService.swift
- ContentView
- String
- XCTestCase
- TokenBudgetSliderView
- run_graph_gen.sh
- ContextSourceKind
- SilicIAApp
- AppDelegate
- .loadPrompt
- SharedSettingsView

## God Nodes (most connected - your core abstractions)
1. `ChatService` - 89 edges
2. `ModelLanguage` - 88 edges
3. `SearchView` - 73 edges
4. `ChatView` - 71 edges
5. `WebSearchService` - 57 edges
6. `RAGContextService` - 52 edges
7. `AppSettings` - 47 edges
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
- `SilicIA Brand Identity & Icon Assets` --references--> `SilicIA Assistant`  [INFERRED]
  logo/appicon_big.png → README.md
- `Math & Factorial UI Rendering` --conceptually_related_to--> `SilicIA Assistant`  [INFERRED]
  Screenshots/Factorial.png → README.md

## Import Cycles
- None detected.

## Communities (110 total, 49 thin omitted)

### Community 0 - "String"
Cohesion: 0.09
Nodes (14): Accelerate, MarkdownSegment, prose, table, QueryTermData, RAGChunk, RAGChunker, RAGCitationFormatter (+6 more)

### Community 1 - "ChatService"
Cohesion: 0.07
Nodes (12): SwiftData Chat Persistence, .body, Conversation, Message, Search Tool Calling Definition, ChatMessage, ChatService, PDFPageBatch (+4 more)

### Community 2 - "AIService"
Cohesion: 0.07
Nodes (13): Local Processing Guarantee, SilicIA Privacy Policy, On-Device LLM (Apple Intelligence), RAG Retrieval Pipeline, Local LLM Chat Showcase, Privacy Feature Showcase, SearchResponse, SearchResult (+5 more)

### Community 3 - "ReaderHTMLWebViewRepresentable"
Cohesion: 0.12
Nodes (3): NonScrollingWKWebView, ReaderHTMLWebViewRepresentable, Coordinator

### Community 4 - "ChatView"
Cohesion: 0.08
Nodes (19): ChatView, .attachmentMenu, .body, .chatHeaderView, .composerView, .effectiveIsWebSearchEnabled, .effectiveUseDuckDuckGo, .effectiveUseWikipedia (+11 more)

### Community 5 - "WebScrapingService"
Cohesion: 0.08
Nodes (13): HTMLSanitizer, HTMLConversionError, conversionFailed, emptyContent, .errorDescription, excessiveDOMDepth, excessiveElementCount, inputTooLarge (+5 more)

### Community 6 - "Sendable"
Cohesion: 0.09
Nodes (10): ImageIO, ArticleRowProjection, ImageAnalysisResult, .isEmpty, ImageAnalysisService, LayoutObservation, PDFPageAnalysisResult, .isEmpty (+2 more)

### Community 7 - "ContentView"
Cohesion: 0.10
Nodes (17): FoundationModelAvailability, Reason, deviceNotEligible, .isUserFixable, modelNotReady, notEnabled, other, .stringValue (+9 more)

### Community 8 - "SearchView"
Cohesion: 0.09
Nodes (20): Search Prompt Instructions, SearchView, .body, .chatButtonTitle, .defaultScrapingCharactersFromContextTokens, .effectiveContextTokens, .emptyStateView, .exampleQueryChips (+12 more)

### Community 9 - "ModelOutputLaTeXSanitizer"
Cohesion: 0.20
Nodes (3): LaTeXStreamSegmenter, ModelOutputLaTeXSanitizer, .body

### Community 11 - "generate_slides_ipad.py"
Cohesion: 0.10
Nodes (16): draw_text_wrapped(), load_font(), main(), make_phone_mockup(), pill_badge(), radial_glow(), render_slide(), vertical_gradient() (+8 more)

### Community 13 - "steps"
Cohesion: 0.07
Nodes (26): GitHub Automation & CI, env, runs-on, steps, CODE_SIGN_IDENTITY, CODE_SIGNING_ALLOWED, CODE_SIGNING_REQUIRED, DEVELOPMENT_TEAM (+18 more)

### Community 14 - "SourceFunnel"
Cohesion: 0.10
Nodes (16): Arguments, SearchSourcesTool, SingleQueryArguments, WebOnlyArguments, WebOnlySingleQueryArguments, WebSourcesTool, WikiFastArguments, WikiFastOnlyArguments (+8 more)

### Community 15 - "env"
Cohesion: 0.08
Nodes (25): APPLE_APP_SPECIFIC_PASSWORD, APPLE_ID, APPLE_TEAM_ID, BUILD_CERTIFICATE_BASE64, GITHUB_TOKEN, P12_PASSWORD, jobs, release (+17 more)

### Community 16 - "steps"
Cohesion: 0.08
Nodes (25): CODE_SIGN_IDENTITY, CODE_SIGNING_ALLOWED, CODE_SIGNING_REQUIRED, DEVELOPMENT_TEAM, jobs, test, name, on (+17 more)

### Community 17 - "Coordinator"
Cohesion: 0.14
Nodes (3): Coordinator, KeyboardDismissTapOverlay, WindowTrackingView

### Community 18 - "ToolCallGovernor"
Cohesion: 0.15
Nodes (13): Decision, allow, .description, duplicate, .refusalMessage, toolBudgetReached, totalBudgetReached, ToolCallGovernor (+5 more)

### Community 19 - "steps"
Cohesion: 0.08
Nodes (23): env, runs-on, steps, CODE_SIGN_IDENTITY, CODE_SIGNING_ALLOWED, CODE_SIGNING_REQUIRED, DEVELOPMENT_TEAM, jobs (+15 more)

### Community 21 - "Foundation"
Cohesion: 0.24
Nodes (4): Combine, Foundation, FoundationModels, StoreKit

### Community 22 - ".acquireSession"
Cohesion: 0.25
Nodes (8): DynamicSessionMode, chat, chatFallback, searchQueryGeneration, searchSummary, webPageSummary, PrewarmKey, Snapshot

### Community 24 - "SearchView.swift"
Cohesion: 0.36
Nodes (4): SearchResultCard, .body, .isWebSummariesEnabled, .searchResultCardsContent

### Community 25 - "DroppedFileStore"
Cohesion: 0.08
Nodes (9): PDF Analysis & Grounding, PDF Context & Citation Showcase, DroppedFileStore, .storageDirectory, DroppedPDFStore, .storageDirectory, ConversationsListView, .body (+1 more)

### Community 27 - "Sendable"
Cohesion: 0.11
Nodes (15): os, BenchmarkSummary, ChunkExtractionReport, ChunkGraph, Duration, .secondsValue, ExtractedTriple, GraphEdge (+7 more)

### Community 28 - ".loadPrompt"
Cohesion: 0.36
Nodes (4): ToolCallingTone, chat, search, ToolKit

### Community 30 - "AppSettings"
Cohesion: 0.11
Nodes (13): AppSettings, .effectiveMaxSearchResults, .isFastInternetSearchEnabled, .isOffline, .isWebSummariesEnabled, .maxDuckDuckGoResults, .maxSearchResults, .maxWikipediaResults (+5 more)

### Community 31 - "OutputProfileKind"
Cohesion: 0.16
Nodes (11): OutputProfile, .reasoningLevel, OutputProfileKind, concise, detailed, .implicitContextCharacters, .implicitContextTokens, .implicitResponseTokens (+3 more)

### Community 32 - "CodingKeys"
Cohesion: 0.11
Nodes (17): CodingKeys, isReaderViewAndSummaryEnabled, isWebSummariesEnabled, language, maxContextTokens, maxDuckDuckGoResults, maxResponseTokens, maxWikipediaResults (+9 more)

### Community 33 - ".testMainViewsRenderWithoutCrashing"
Cohesion: 0.22
Nodes (3): SearchResultPlaceholderCard, .body, ViewRenderingTests

### Community 34 - "DynamicSessionCoordinator"
Cohesion: 0.17
Nodes (3): .isReaderViewAndSummaryEnabled, DynamicSessionCoordinator, .currentSnapshot

### Community 35 - "OpenSilicIASearchIntent"
Cohesion: 0.17
Nodes (4): AppIntents, SilicIAAppShortcuts, .appShortcuts, OpenSilicIASearchIntent

### Community 36 - "GraphEdge"
Cohesion: 0.19
Nodes (8): FilePickerKind, .allowedContentTypes, image, pdf, ChunkGraph, ExtractedTriple, GraphEdge, KnowledgeGraphBuilder

### Community 37 - ".acquireSession"
Cohesion: 0.21
Nodes (6): DynamicSessionStateStore, .current, SilicIADynamicInstructions, .body, SilicIADynamicProfile, .body

### Community 38 - "ModelLanguage"
Cohesion: 0.29
Nodes (6): ModelLanguage, .code, english, french, .nlLanguage, spanish

### Community 39 - "WebSearchService"
Cohesion: 0.07
Nodes (20): SilicIATests Suite, Dual Web Search Architecture, Dual Web Search Showcase, WikipediaSource, online, wikiFast, SearchError, botChallengeDetected (+12 more)

### Community 40 - "DateTimeTool"
Cohesion: 0.29
Nodes (6): Arguments, DateTimeTool, Mode, both, dateOnly, timeOnly

### Community 42 - "SearchView.swift"
Cohesion: 0.17
Nodes (7): AppKit, SafariServices, NetworkConstants, PlatformClipboard, UIKit, UniformTypeIdentifiers, WebKit

### Community 43 - "MarkdownBlock"
Cohesion: 0.18
Nodes (10): MarkdownBlock, code, heading, horizontalRule, .id, orderedList, paragraph, quote (+2 more)

### Community 45 - "RAGSearchTool"
Cohesion: 0.28
Nodes (3): Arguments, RAGSearchTool, ToolKitTests

### Community 46 - "SharedTopBarView"
Cohesion: 0.32
Nodes (3): SharedTopBarView, .body, .settings

### Community 47 - "ContextSourceKind"
Cohesion: 0.29
Nodes (5): Observation, AppSettingsStore, SourceToggleButtons, .body, .isCompact

### Community 48 - "SwiftUI"
Cohesion: 0.25
Nodes (5): MatchScoreBadge, .body, .clampedPercent, .displayPercent, .progress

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

### Community 55 - "SwiftUI"
Cohesion: 0.13
Nodes (11): App Store Short Description, Build & Tooling Configuration, Build Scripts (scripts/build.sh), Contributing Guidelines, LaTeXSwiftUI, SilicIA Brand Identity & Icon Assets, SilicIA Assistant, Math & Factorial UI Rendering (+3 more)

### Community 56 - "MessageBubbleGlass"
Cohesion: 0.18
Nodes (6): MessageBubbleGlass, PlatformColors, .controlBackground, .textBackground, Color, .platformWindowBackground

### Community 57 - "Entitlements"
Cohesion: 0.21
Nodes (5): Entitlements, .canAttachDocuments, .canExceedFreeOutputTokens, .canUseMultipleWebSourcesPerProvider, .hasPremiumAccess

### Community 58 - "feature_request.md"
Cohesion: 0.40
Nodes (4): Additional Context, Describe Alternatives You've Considered, Describe the Solution You'd Like, Is Your Feature Request Related to a Problem?

### Community 60 - "NSItemProvider"
Cohesion: 0.15
Nodes (4): DroppedImageStore, .storageDirectory, DroppedTextFileStore, .storageDirectory

### Community 61 - "StreamingLaTeXText"
Cohesion: 0.20
Nodes (6): .summaryCard, .webPageSummaryOverlay, SummaryAnswerPlaceholder, .body, StreamingLaTeXText, .foreground

### Community 69 - "Dynamic workflows with `run_workflow`"
Cohesion: 0.20
Nodes (9): Agents that keep their context, Behavior to know, Calling tools from the script, Dynamic workflows with `run_workflow`, Example, Primitives, Reading earlier conversation steps, Script rules (+1 more)

### Community 70 - "View"
Cohesion: 0.27
Nodes (3): View, FeatureRow, .body

### Community 71 - "ChatService.swift"
Cohesion: 0.18
Nodes (8): CoreGraphics, HTMLToMarkdown, NaturalLanguage, PDFKit, URL Context Extraction, Reeeed, Multi-Context Chat Showcase, Vision

### Community 75 - "ContentView"
Cohesion: 0.18
Nodes (8): ContentView, AppTab, chat, .id, searchAssist, .language, .selectedTab, .selectedTabBinding

### Community 77 - "String"
Cohesion: 0.21
Nodes (4): ReaderHTMLWebView, .body, CitationLink, .webPageReaderContent

### Community 78 - "XCTestCase"
Cohesion: 0.12
Nodes (7): DocumentContextTests, LocalizationTests, .service, ModelAnsweringTests, PromptLoaderTests, SanitizerTests, ToolCallingPromptTests

### Community 88 - "TokenBudgetSliderView"
Cohesion: 0.29
Nodes (6): TokenBudgetSliderView, .body, .estimatedContextWords, .estimatedOutputWords, .outputProfile, .profileBadgeColor

### Community 93 - "ContextSourceKind"
Cohesion: 0.20
Nodes (7): ContextSourceKind, .displayName, .id, offline, .systemImage, web, wiki

### Community 106 - ".loadPrompt"
Cohesion: 0.33
Nodes (3): System Prompt Framework, BundleToken, PromptLoader

### Community 107 - "SharedSettingsView"
Cohesion: 0.22
Nodes (7): ChatViewMode, full, pdfTalkme, SharedSettingsView, .body, .settings, .settingsPanel

## Knowledge Gaps
- **195 isolated node(s):** `WebKit`, `.isRAGScorePending`, `.expectsExternalSources`, `.isEmptySearchState`, `.settings` (+190 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 499 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **49 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `ChatService` connect `ChatService` to `String`, `.testMainViewsRenderWithoutCrashing`, `AIService`, `ChatView`, `WebScrapingService`, `ChatService.swift`, `WebSearchService`, `SearchView`, `ContentView`, `String`, `XCTestCase`, `Entitlements`?**
  _High betweenness centrality (0.130) - this node is a cross-community bridge._
- **Are the 10 inferred relationships involving `ChatService` (e.g. with `ContentView` and `Search Tool Calling Definition`) actually correct?**
  _`ChatService` has 10 INFERRED edges - model-reasoned connections that need verification._
- **What connects `WebKit`, `.isRAGScorePending`, `.expectsExternalSources` to the rest of the system?**
  _195 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `String` be split into smaller, more focused modules?**
  _Cohesion score 0.08683473389355742 - nodes in this community are weakly interconnected._
- **Why does `SearchView` connect `SearchView` to `ChatService`, `AIService`, `.testMainViewsRenderWithoutCrashing`, `ChatView`, `View`, `WebSearchService`, `SearchView.swift`, `String`, `SearchView.swift`, `Sendable`, `NSItemProvider`, `StreamingLaTeXText`, `AppSettings`?**
  _High betweenness centrality (0.109) - this node is a cross-community bridge._
- **Are the 5 inferred relationships involving `SearchView` (e.g. with `.body` and `Search Prompt Instructions`) actually correct?**
  _`SearchView` has 5 INFERRED edges - model-reasoned connections that need verification._
- **Should `ChatService` be split into smaller, more focused modules?**
  _Cohesion score 0.07333970377448638 - nodes in this community are weakly interconnected._