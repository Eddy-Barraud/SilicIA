# Graph Report - SilicIA  (2026-12-05)

## Corpus Check
- 121 files · ~122,737 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 15 file(s) not represented in the graph (top: (none) 5, .entitlements 3, .plist 2)

## Summary
- 1599 nodes · 3934 edges · 105 communities (62 shown, 43 thin omitted)
- Extraction: 94% EXTRACTED · 6% INFERRED · 0% AMBIGUOUS · INFERRED: 235 edges (avg confidence: 0.85)
- Token cost: 28,277 input · 3,500 output

## Graph Freshness
- Built from commit: `52ebe96f`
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
- AIService
- SilicIA
- SearchView.swift
- DroppedFileStore
- PurchaseManager
- Sendable
- .loadPrompt
- LocalizationService
- AppSettings
- WikipediaSource
- CodingKeys
- ModelLanguage
- DynamicSessionCoordinator
- OpenSilicIASearchIntent
- GraphEdge
- .acquireSession
- XCTestCase
- WebSearchService
- DateTimeTool
- ToolTranscriptRecorder
- .check
- SilicIA Assistant
- MarkdownBlock
- RAGSearchTool
- SharedTopBarView
- ContextSourceKind
- StreamingLaTeXText
- DebugRAGStorage
- SearchResult
- bug_report.md
- github-helper.sh
- pull_request_template.md
- AppSettingsStoreTests
- MessageBubbleGlass
- WebSearchService.swift
- feature_request.md
- ChatService.swift
- TokenBudgetSliderView
- .testMainViewsRenderWithoutCrashing
- convert.sh
- build.sh
- build-and-run.sh
- run.sh
- Offline Chat Mode
- Token Budgeting Engine
- Dynamic workflows with `run_workflow`
- View
- SwiftUI
- ModelLanguage
- ContentView
- Coordinator
- WebScrapingService.swift
- SourceToggleButtons
- ModelAvailabilityNotice
- Local Processing Guarantee
- SharedSettingsView
- run_graph_gen.sh
- WebSearchServiceTests
- Duration

## God Nodes (most connected - your core abstractions)
1. `ModelLanguage` - 88 edges
2. `ChatService` - 88 edges
3. `ChatView` - 71 edges
4. `SearchView` - 66 edges
5. `WebSearchService` - 57 edges
6. `RAGContextService` - 52 edges
7. `AppSettings` - 47 edges
8. `AIService` - 42 edges
9. `WebScrapingService` - 41 edges
10. `SearchResult` - 35 edges

## Surprising Connections (you probably didn't know these)
- `Calling tools from the script` --references--> `ToolError`  [INFERRED]
  skills/system/run-workflow/SKILL.md → SilicIA/Services/Tools/ToolCallGovernor.swift
- `Multi-Language UI & Prompts` --implements--> `ModelLanguage`  [EXTRACTED]
  README.md → SilicIA/Models/AppSettings.swift
- `Local Processing Guarantee` --rationale_for--> `AIService`  [INFERRED]
  Privacy.md → SilicIA/Services/AIService.swift
- `SilicIATests Suite` --references--> `WebSearchServiceTests`  [INFERRED]
  BUILDING.md → SilicIATests/WebSearchServiceTests.swift
- `SilicIA Brand Identity & Icon Assets` --references--> `SilicIA Assistant`  [INFERRED]
  logo/appicon_big.png → README.md

## Import Cycles
- None detected.

## Communities (105 total, 43 thin omitted)

### Community 0 - "String"
Cohesion: 0.09
Nodes (15): Accelerate, RAG Retrieval Pipeline, MarkdownSegment, prose, table, QueryTermData, RAGChunk, RAGChunker (+7 more)

### Community 1 - "ChatService"
Cohesion: 0.07
Nodes (12): SwiftData Chat Persistence, .body, Conversation, Message, Search Tool Calling Definition, ChatMessage, ChatService, PDFPageBatch (+4 more)

### Community 3 - "ReaderHTMLWebViewRepresentable"
Cohesion: 0.21
Nodes (3): NonScrollingWKWebView, .body, ReaderHTMLWebViewRepresentable

### Community 4 - "ChatView"
Cohesion: 0.08
Nodes (19): ChatView, .attachmentMenu, .body, .chatHeaderView, .composerView, .effectiveIsWebSearchEnabled, .effectiveUseDuckDuckGo, .effectiveUseWikipedia (+11 more)

### Community 5 - "WebScrapingService"
Cohesion: 0.08
Nodes (13): HTMLSanitizer, HTMLConversionError, conversionFailed, emptyContent, .errorDescription, excessiveDOMDepth, excessiveElementCount, inputTooLarge (+5 more)

### Community 6 - "Sendable"
Cohesion: 0.07
Nodes (14): ArticleRowProjection, ImageAnalysisResult, .isEmpty, ImageAnalysisService, LayoutObservation, PDFPageAnalysisResult, .isEmpty, WikipediaQueryCleaner (+6 more)

### Community 7 - "ContentView"
Cohesion: 0.13
Nodes (14): FoundationModelAvailability, Reason, deviceNotEligible, .isUserFixable, modelNotReady, notEnabled, other, .stringValue (+6 more)

### Community 8 - "SearchView"
Cohesion: 0.09
Nodes (18): Search Prompt Instructions, SearchView, .body, .chatButtonTitle, .defaultScrapingCharactersFromContextTokens, .effectiveContextTokens, .emptyStateView, .exampleQueryChips (+10 more)

### Community 9 - "ModelOutputLaTeXSanitizer"
Cohesion: 0.21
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
Cohesion: 0.15
Nodes (3): Coordinator, KeyboardDismissTapOverlay, WindowTrackingView

### Community 18 - "ToolCallGovernor"
Cohesion: 0.15
Nodes (13): Decision, allow, .description, duplicate, .refusalMessage, toolBudgetReached, totalBudgetReached, ToolCallGovernor (+5 more)

### Community 19 - "steps"
Cohesion: 0.08
Nodes (23): env, runs-on, steps, CODE_SIGN_IDENTITY, CODE_SIGNING_ALLOWED, CODE_SIGNING_REQUIRED, DEVELOPMENT_TEAM, jobs (+15 more)

### Community 21 - "Foundation"
Cohesion: 0.18
Nodes (5): Combine, Foundation, FoundationModels, Observation, StoreKit

### Community 24 - "SearchView.swift"
Cohesion: 0.31
Nodes (4): SearchResultCard, .body, .isWebSummariesEnabled, .resultsView

### Community 25 - "DroppedFileStore"
Cohesion: 0.06
Nodes (13): PDF Analysis & Grounding, PDF Context & Citation Showcase, DroppedFileStore, .storageDirectory, DroppedImageStore, .storageDirectory, DroppedPDFStore, .storageDirectory (+5 more)

### Community 26 - "PurchaseManager"
Cohesion: 0.05
Nodes (11): Entitlements, .canAttachDocuments, .canExceedFreeOutputTokens, .canUseMultipleWebSourcesPerProvider, .hasPremiumAccess, FoundingUserStore, PurchaseManager, AppDelegate (+3 more)

### Community 27 - "Sendable"
Cohesion: 0.12
Nodes (13): os, BenchmarkSummary, ChunkExtractionReport, ChunkGraph, ExtractedTriple, GraphEdge, GraphGenBenchmarkMain, GraphPDFRenderer (+5 more)

### Community 28 - ".loadPrompt"
Cohesion: 0.14
Nodes (9): System Prompt Framework, BundleToken, PromptLoader, Configuration, ToolCallingTone, chat, search, ToolKit (+1 more)

### Community 29 - "LocalizationService"
Cohesion: 0.18
Nodes (4): Multi-Language UI & Prompts, LocalizationService, LocalizationTests, .service

### Community 30 - "AppSettings"
Cohesion: 0.10
Nodes (13): AppSettings, .effectiveMaxSearchResults, .isFastInternetSearchEnabled, .isOffline, .isReaderViewAndSummaryEnabled, .isWebSummariesEnabled, .maxDuckDuckGoResults, .maxSearchResults (+5 more)

### Community 31 - "WikipediaSource"
Cohesion: 0.34
Nodes (3): WikipediaSource, online, wikiFast

### Community 32 - "CodingKeys"
Cohesion: 0.11
Nodes (17): CodingKeys, isReaderViewAndSummaryEnabled, isWebSummariesEnabled, language, maxContextTokens, maxDuckDuckGoResults, maxResponseTokens, maxWikipediaResults (+9 more)

### Community 33 - "ModelLanguage"
Cohesion: 0.16
Nodes (11): OutputProfile, .reasoningLevel, OutputProfileKind, concise, detailed, .implicitContextCharacters, .implicitContextTokens, .implicitResponseTokens (+3 more)

### Community 34 - "DynamicSessionCoordinator"
Cohesion: 0.20
Nodes (3): .settings, DynamicSessionCoordinator, .currentSnapshot

### Community 35 - "OpenSilicIASearchIntent"
Cohesion: 0.17
Nodes (4): AppIntents, SilicIAAppShortcuts, .appShortcuts, OpenSilicIASearchIntent

### Community 36 - "GraphEdge"
Cohesion: 0.19
Nodes (8): FilePickerKind, .allowedContentTypes, image, pdf, ChunkGraph, ExtractedTriple, GraphEdge, KnowledgeGraphBuilder

### Community 37 - ".acquireSession"
Cohesion: 0.13
Nodes (14): DynamicSessionMode, chat, chatFallback, searchQueryGeneration, searchSummary, webPageSummary, DynamicSessionStateStore, .current (+6 more)

### Community 38 - "XCTestCase"
Cohesion: 0.20
Nodes (4): DocumentContextTests, ModelAnsweringTests, SanitizerTests, ToolCallingPromptTests

### Community 39 - "WebSearchService"
Cohesion: 0.11
Nodes (4): Dual Web Search Architecture, Dual Web Search Showcase, WebSearchService, .userAgent

### Community 40 - "DateTimeTool"
Cohesion: 0.29
Nodes (6): Arguments, DateTimeTool, Mode, both, dateOnly, timeOnly

### Community 42 - ".check"
Cohesion: 0.18
Nodes (4): PlatformClipboard, CitationLink, .searchBarView, .summaryCard

### Community 43 - "SilicIA Assistant"
Cohesion: 0.25
Nodes (7): App Store Short Description, Build & Tooling Configuration, Build Scripts (scripts/build.sh), Contributing Guidelines, SilicIA Brand Identity & Icon Assets, SilicIA Assistant, Math & Factorial UI Rendering

### Community 44 - "MarkdownBlock"
Cohesion: 0.18
Nodes (10): MarkdownBlock, code, heading, horizontalRule, .id, orderedList, paragraph, quote (+2 more)

### Community 45 - "RAGSearchTool"
Cohesion: 0.28
Nodes (3): Arguments, RAGSearchTool, ToolKitTests

### Community 46 - "SharedTopBarView"
Cohesion: 0.32
Nodes (3): SharedTopBarView, .body, .settings

### Community 47 - "ContextSourceKind"
Cohesion: 0.20
Nodes (8): NaturalLanguage, ContextSourceKind, .displayName, .id, offline, .systemImage, web, wiki

### Community 48 - "StreamingLaTeXText"
Cohesion: 0.25
Nodes (4): LaTeXSwiftUI, MarkdownBlockParser, StreamingLaTeXText, .foreground

### Community 49 - "DebugRAGStorage"
Cohesion: 0.20
Nodes (5): DebugRAGStorage, .debugRootDirectory, .promptsDirectory, .rankedChunksDirectory, .webpagesDirectory

### Community 51 - "SearchResult"
Cohesion: 0.24
Nodes (3): SearchResponse, SearchResult, WikiFastArticle

### Community 52 - "bug_report.md"
Cohesion: 0.22
Nodes (8): Actual Behavior, Additional Context, Describe the Bug, Environment, Error Logs, Expected Behavior, Screenshots, Steps to Reproduce

### Community 53 - "github-helper.sh"
Cohesion: 0.52
Nodes (6): check_build_status(), check_repo_stats(), create_feature_branch(), print_menu(), github-helper.sh script, view_recent_commits()

### Community 54 - "pull_request_template.md"
Cohesion: 0.22
Nodes (8): Additional Notes, Changes Made, Checklist, Description, Related Issues, Screenshots (if applicable), Testing, Type of Change

### Community 56 - "MessageBubbleGlass"
Cohesion: 0.18
Nodes (6): MessageBubbleGlass, PlatformColors, .controlBackground, .textBackground, Color, .platformWindowBackground

### Community 57 - "WebSearchService.swift"
Cohesion: 0.19
Nodes (10): SearchError, botChallengeDetected, .errorDescription, invalidResponse, invalidURL, networkError, parsingFailed, WikipediaSearchFallbackPage (+2 more)

### Community 58 - "feature_request.md"
Cohesion: 0.40
Nodes (4): Additional Context, Describe Alternatives You've Considered, Describe the Solution You'd Like, Is Your Feature Request Related to a Problem?

### Community 59 - "ChatService.swift"
Cohesion: 0.43
Nodes (4): CoreGraphics, ImageIO, PDFKit, Vision

### Community 61 - "TokenBudgetSliderView"
Cohesion: 0.25
Nodes (6): TokenBudgetSliderView, .body, .estimatedContextWords, .estimatedOutputWords, .outputProfile, .profileBadgeColor

### Community 69 - "Dynamic workflows with `run_workflow`"
Cohesion: 0.20
Nodes (9): Agents that keep their context, Behavior to know, Calling tools from the script, Dynamic workflows with `run_workflow`, Example, Primitives, Reading earlier conversation steps, Script rules (+1 more)

### Community 70 - "View"
Cohesion: 0.27
Nodes (3): View, FeatureRow, .body

### Community 71 - "SwiftUI"
Cohesion: 0.21
Nodes (8): AppKit, SafariServices, NetworkConstants, SwiftData, SwiftUI, UIKit, UniformTypeIdentifiers, WebKit

### Community 74 - "ModelLanguage"
Cohesion: 0.22
Nodes (6): ModelLanguage, .code, english, french, .nlLanguage, spanish

### Community 75 - "ContentView"
Cohesion: 0.20
Nodes (8): ContentView, AppTab, chat, .id, searchAssist, .language, .selectedTab, .selectedTabBinding

### Community 78 - "WebScrapingService.swift"
Cohesion: 0.40
Nodes (4): HTMLToMarkdown, URL Context Extraction, Reeeed, Multi-Context Chat Showcase

### Community 88 - "SourceToggleButtons"
Cohesion: 0.33
Nodes (4): AppSettingsStore, SourceToggleButtons, .body, .isCompact

### Community 89 - "ModelAvailabilityNotice"
Cohesion: 0.33
Nodes (3): ModelAvailabilityNotice, .body, .iconName

### Community 90 - "Local Processing Guarantee"
Cohesion: 0.40
Nodes (5): Local Processing Guarantee, SilicIA Privacy Policy, On-Device LLM (Apple Intelligence), Local LLM Chat Showcase, Privacy Feature Showcase

### Community 91 - "SharedSettingsView"
Cohesion: 0.22
Nodes (7): ChatViewMode, full, pdfTalkme, SharedSettingsView, .body, .settings, .settingsPanel

## Knowledge Gaps
- **191 isolated node(s):** `searchAssist`, `chat`, `.id`, `.language`, `.selectedTabBinding` (+186 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 490 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **43 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `ModelLanguage` connect `ModelLanguage` to `String`, `ChatService`, `TokenBudgeting`, `ChatView`, `Sendable`, `ContentView`, `SourceFunnel`, `AIService`, `SearchView.swift`, `DroppedFileStore`, `.loadPrompt`, `LocalizationService`, `AppSettings`, `WikipediaSource`, `ModelLanguage`, `WebSearchService`, `DateTimeTool`, `RAGSearchTool`, `ContextSourceKind`, `SearchResult`, `TokenBudgetSliderView`, `ContentView`, `ModelAvailabilityNotice`?**
  _High betweenness centrality (0.149) - this node is a cross-community bridge._
- **Are the 9 inferred relationships involving `ChatService` (e.g. with `ContentView` and `Search Tool Calling Definition`) actually correct?**
  _`ChatService` has 9 INFERRED edges - model-reasoned connections that need verification._
- **What connects `searchAssist`, `chat`, `.id` to the rest of the system?**
  _191 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `String` be split into smaller, more focused modules?**
  _Cohesion score 0.08508891928864569 - nodes in this community are weakly interconnected._
- **Why does `ChatService` connect `ChatService` to `String`, `ChatView`, `WebScrapingService`, `XCTestCase`, `WebSearchService`, `SearchView`, `ContentView`, `Coordinator`, `PurchaseManager`, `ChatService.swift`, `.testMainViewsRenderWithoutCrashing`?**
  _High betweenness centrality (0.114) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `ChatView` (e.g. with `.body` and `.testMainViewsRenderWithoutCrashing()`) actually correct?**
  _`ChatView` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Should `ChatService` be split into smaller, more focused modules?**
  _Cohesion score 0.07069320521619767 - nodes in this community are weakly interconnected._