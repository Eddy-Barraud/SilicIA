# Graph Report - SilicIA  (2026-12-05)

## Corpus Check
- 122 files · ~121,781 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 16 file(s) not represented in the graph (top: (none) 6, .entitlements 3, .plist 2)

## Summary
- 1585 nodes · 3932 edges · 93 communities (58 shown, 35 thin omitted)
- Extraction: 94% EXTRACTED · 6% INFERRED · 0% AMBIGUOUS · INFERRED: 226 edges (avg confidence: 0.85)
- Token cost: 28,277 input · 3,500 output

## Graph Freshness
- Built from commit: `9994f95d`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- String
- ChatService
- DynamicSessionMode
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
- SilicIADynamicProfile
- CodingKeys
- ModelLanguage
- .check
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
- URL
- SearchResult
- bug_report.md
- github-helper.sh
- pull_request_template.md
- AppSettingsStoreTests
- MessageBubbleGlass
- .testToolKitAssemblyAndSourceActivationMatrix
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
- Coordinator
- WebScrapingService.swift
- ToolError
- .assemble
- Local Processing Guarantee
- ChatViewMode
- run_graph_gen.sh

## God Nodes (most connected - your core abstractions)
1. `ChatService` - 88 edges
2. `ModelLanguage` - 88 edges
3. `ChatView` - 71 edges
4. `SearchView` - 66 edges
5. `WebSearchService` - 56 edges
6. `RAGContextService` - 51 edges
7. `AppSettings` - 46 edges
8. `WebScrapingService` - 40 edges
9. `AIService` - 39 edges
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

## Communities (93 total, 35 thin omitted)

### Community 0 - "String"
Cohesion: 0.09
Nodes (15): Accelerate, RAG Retrieval Pipeline, MarkdownSegment, prose, table, QueryTermData, RAGChunk, RAGChunker (+7 more)

### Community 1 - "ChatService"
Cohesion: 0.06
Nodes (14): SwiftData Chat Persistence, .body, Conversation, Message, Search Tool Calling Definition, ChatMessage, ChatService, PDFPageBatch (+6 more)

### Community 2 - "DynamicSessionMode"
Cohesion: 0.33
Nodes (6): DynamicSessionMode, chat, chatFallback, searchQueryGeneration, searchSummary, webPageSummary

### Community 4 - "ChatView"
Cohesion: 0.09
Nodes (19): ChatView, .attachmentMenu, .body, .chatHeaderView, .composerView, .effectiveIsWebSearchEnabled, .effectiveUseDuckDuckGo, .effectiveUseWikipedia (+11 more)

### Community 5 - "WebScrapingService"
Cohesion: 0.08
Nodes (13): HTMLSanitizer, HTMLConversionError, conversionFailed, emptyContent, .errorDescription, excessiveDOMDepth, excessiveElementCount, inputTooLarge (+5 more)

### Community 6 - "Sendable"
Cohesion: 0.08
Nodes (14): ImageIO, ArticleRowProjection, ImageAnalysisResult, .isEmpty, ImageAnalysisService, LayoutObservation, PDFPageAnalysisResult, .isEmpty (+6 more)

### Community 7 - "ContentView"
Cohesion: 0.10
Nodes (17): FoundationModelAvailability, Reason, deviceNotEligible, .isUserFixable, modelNotReady, notEnabled, other, .stringValue (+9 more)

### Community 8 - "SearchView"
Cohesion: 0.10
Nodes (17): Search Prompt Instructions, SearchView, .body, .chatButtonTitle, .defaultScrapingCharactersFromContextTokens, .effectiveContextTokens, .emptyStateView, .exampleQueryChips (+9 more)

### Community 9 - "ModelOutputLaTeXSanitizer"
Cohesion: 0.20
Nodes (3): LaTeXStreamSegmenter, ModelOutputLaTeXSanitizer, .body

### Community 10 - "MarkdownContentView"
Cohesion: 0.29
Nodes (3): MarkdownBlockParser, MarkdownContentView, .body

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
Cohesion: 0.23
Nodes (8): Decision, allow, .description, duplicate, .refusalMessage, toolBudgetReached, totalBudgetReached, ToolCallGovernor

### Community 19 - "steps"
Cohesion: 0.08
Nodes (23): env, runs-on, steps, CODE_SIGN_IDENTITY, CODE_SIGNING_ALLOWED, CODE_SIGNING_REQUIRED, DEVELOPMENT_TEAM, jobs (+15 more)

### Community 21 - "Foundation"
Cohesion: 0.17
Nodes (6): Combine, Foundation, FoundationModels, Observation, NetworkConstants, StoreKit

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
Cohesion: 0.09
Nodes (15): WikipediaQueryCleaner, BenchmarkSummary, ChunkExtractionReport, ChunkGraph, Duration, .secondsValue, ExtractedTriple, GraphEdge (+7 more)

### Community 28 - ".loadPrompt"
Cohesion: 0.17
Nodes (8): System Prompt Framework, BundleToken, PromptLoader, ToolCallingTone, chat, search, ToolKit, PromptLoaderTests

### Community 29 - "LocalizationService"
Cohesion: 0.18
Nodes (4): Multi-Language UI & Prompts, LocalizationService, LocalizationTests, .service

### Community 30 - "AppSettings"
Cohesion: 0.10
Nodes (14): AppSettings, .contextSourceKind, .isReaderViewAndSummaryEnabled, .isWebSummariesEnabled, .maxDuckDuckGoResults, .maxSearchResults, .maxWikipediaResults, .outputProfileKind (+6 more)

### Community 31 - "SilicIADynamicProfile"
Cohesion: 0.28
Nodes (5): os, SilicIADynamicInstructions, .body, SilicIADynamicProfile, .body

### Community 32 - "CodingKeys"
Cohesion: 0.11
Nodes (17): CodingKeys, isReaderViewAndSummaryEnabled, isWebSummariesEnabled, language, maxContextTokens, maxDuckDuckGoResults, maxResponseTokens, maxWikipediaResults (+9 more)

### Community 33 - "ModelLanguage"
Cohesion: 0.12
Nodes (17): ModelLanguage, .code, english, french, .nlLanguage, spanish, OutputProfile, .reasoningLevel (+9 more)

### Community 35 - "OpenSilicIASearchIntent"
Cohesion: 0.17
Nodes (4): AppIntents, SilicIAAppShortcuts, .appShortcuts, OpenSilicIASearchIntent

### Community 36 - "GraphEdge"
Cohesion: 0.19
Nodes (8): FilePickerKind, .allowedContentTypes, image, pdf, ChunkGraph, ExtractedTriple, GraphEdge, KnowledgeGraphBuilder

### Community 37 - ".acquireSession"
Cohesion: 0.18
Nodes (6): DynamicSessionCoordinator, .currentSnapshot, DynamicSessionStateStore, .current, PrewarmKey, Snapshot

### Community 38 - "XCTestCase"
Cohesion: 0.25
Nodes (3): DocumentContextTests, ModelAnsweringTests, SanitizerTests

### Community 39 - "WebSearchService"
Cohesion: 0.07
Nodes (20): SilicIATests Suite, Dual Web Search Architecture, Dual Web Search Showcase, WikipediaSource, online, wikiFast, SearchError, botChallengeDetected (+12 more)

### Community 40 - "DateTimeTool"
Cohesion: 0.29
Nodes (6): Arguments, DateTimeTool, Mode, both, dateOnly, timeOnly

### Community 42 - ".check"
Cohesion: 0.24
Nodes (3): PlatformClipboard, .searchBarView, .summaryCard

### Community 43 - "SilicIA Assistant"
Cohesion: 0.25
Nodes (7): App Store Short Description, Build & Tooling Configuration, Build Scripts (scripts/build.sh), Contributing Guidelines, SilicIA Brand Identity & Icon Assets, SilicIA Assistant, Math & Factorial UI Rendering

### Community 44 - "MarkdownBlock"
Cohesion: 0.18
Nodes (10): MarkdownBlock, code, heading, horizontalRule, .id, orderedList, paragraph, quote (+2 more)

### Community 46 - "SharedTopBarView"
Cohesion: 0.23
Nodes (6): SharedTopBarView, .body, .settings, SourceToggleButtons, .body, .isCompact

### Community 47 - "ContextSourceKind"
Cohesion: 0.15
Nodes (11): AppTab, chat, .id, searchAssist, ContextSourceKind, .displayName, .id, offline (+3 more)

### Community 48 - "StreamingLaTeXText"
Cohesion: 0.25
Nodes (5): LaTeXSwiftUI, Color, .platformWindowBackground, StreamingLaTeXText, .foreground

### Community 49 - "DebugRAGStorage"
Cohesion: 0.20
Nodes (5): DebugRAGStorage, .debugRootDirectory, .promptsDirectory, .rankedChunksDirectory, .webpagesDirectory

### Community 50 - "URL"
Cohesion: 0.24
Nodes (4): CitationLink, ReaderHTMLWebView, .body, .webPageSummaryOverlay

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
Cohesion: 0.22
Nodes (4): MessageBubbleGlass, PlatformColors, .controlBackground, .textBackground

### Community 58 - "feature_request.md"
Cohesion: 0.40
Nodes (4): Additional Context, Describe Alternatives You've Considered, Describe the Solution You'd Like, Is Your Feature Request Related to a Problem?

### Community 59 - "ChatService.swift"
Cohesion: 0.38
Nodes (4): AppKit, NaturalLanguage, PDFKit, Vision

### Community 61 - "TokenBudgetSliderView"
Cohesion: 0.14
Nodes (10): SharedSettingsView, .body, .settings, .settingsPanel, TokenBudgetSliderView, .body, .estimatedContextWords, .estimatedOutputWords (+2 more)

### Community 62 - ".testMainViewsRenderWithoutCrashing"
Cohesion: 0.20
Nodes (5): ContentView, .language, .selectedTab, .selectedTabBinding, ViewRenderingTests

### Community 69 - "Dynamic workflows with `run_workflow`"
Cohesion: 0.22
Nodes (8): Agents that keep their context, Behavior to know, Dynamic workflows with `run_workflow`, Example, Primitives, Reading earlier conversation steps, Script rules, Steps

### Community 70 - "View"
Cohesion: 0.27
Nodes (3): View, FeatureRow, .body

### Community 71 - "SwiftUI"
Cohesion: 0.21
Nodes (6): SafariServices, SwiftData, SwiftUI, UIKit, UniformTypeIdentifiers, WebKit

### Community 78 - "WebScrapingService.swift"
Cohesion: 0.33
Nodes (5): CoreGraphics, HTMLToMarkdown, URL Context Extraction, Reeeed, Multi-Context Chat Showcase

### Community 88 - "ToolError"
Cohesion: 0.29
Nodes (6): ToolError, duplicate, .errorDescription, toolBudgetReached, totalBudgetReached, Calling tools from the script

### Community 90 - "Local Processing Guarantee"
Cohesion: 0.40
Nodes (5): Local Processing Guarantee, SilicIA Privacy Policy, On-Device LLM (Apple Intelligence), Local LLM Chat Showcase, Privacy Feature Showcase

### Community 91 - "ChatViewMode"
Cohesion: 0.67
Nodes (3): ChatViewMode, full, pdfTalkme

## Knowledge Gaps
- **193 isolated node(s):** `.secondsValue`, `Accelerate`, `prose`, `table`, `assistant` (+188 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 483 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **35 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `ChatService` connect `ChatService` to `String`, `ChatView`, `WebScrapingService`, `XCTestCase`, `WebSearchService`, `SearchView`, `Coordinator`, `DroppedFileStore`, `PurchaseManager`, `ChatService.swift`, `.testMainViewsRenderWithoutCrashing`?**
  _High betweenness centrality (0.135) - this node is a cross-community bridge._
- **Are the 9 inferred relationships involving `ChatService` (e.g. with `ContentView` and `Search Tool Calling Definition`) actually correct?**
  _`ChatService` has 9 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.secondsValue`, `Accelerate`, `prose` to the rest of the system?**
  _193 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `String` be split into smaller, more focused modules?**
  _Cohesion score 0.08508891928864569 - nodes in this community are weakly interconnected._
- **Why does `ModelLanguage` connect `ModelLanguage` to `String`, `ChatService`, `ChatView`, `Sendable`, `ContentView`, `SourceFunnel`, `AIService`, `SearchView.swift`, `DroppedFileStore`, `Sendable`, `.loadPrompt`, `LocalizationService`, `AppSettings`, `WebSearchService`, `DateTimeTool`, `RAGSearchTool`, `ContextSourceKind`, `SearchResult`, `ChatService.swift`, `TokenBudgetSliderView`, `.testMainViewsRenderWithoutCrashing`, `.assemble`?**
  _High betweenness centrality (0.127) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `ChatView` (e.g. with `.body` and `.testMainViewsRenderWithoutCrashing()`) actually correct?**
  _`ChatView` has 2 INFERRED edges - model-reasoned connections that need verification._
- **Should `ChatService` be split into smaller, more focused modules?**
  _Cohesion score 0.05707663334781979 - nodes in this community are weakly interconnected._