//
//  test_graph_gen.swift
//  TestRAG
//
//  Standalone local benchmark & PDF visualizer for Apple FoundationModels
//  @Generable knowledge-graph triplet extraction from a Markdown page.
//
//  Compile & run:
//    swiftc -parse-as-library -O TestRAG/test_graph_gen.swift -o TestRAG/test_graph_gen
//    ./TestRAG/test_graph_gen
//

import AppKit
import CoreGraphics
import Foundation
import FoundationModels
import NaturalLanguage
import os

// MARK: - Generable Schema (Token-Optimized)

@Generable
struct ExtractedTriple {
    @Guide(description: "Canonical name of the source entity, 1 to 4 words, e.g. 'Euclidean distance'")
    var subject: String

    @Guide(description: "Terse active verb phrase of 1 to 3 words, e.g. 'uses', 'generalizes', 'defined by'")
    var predicate: String

    @Guide(description: "Canonical name of the target entity or concise concept, 1 to 4 words")
    var object: String
}

@Generable
struct ChunkGraph {
    @Guide(description: "Up to 5 highest-signal factual relationships explicitly stated in the text", .maximumCount(5))
    var triples: [ExtractedTriple]
}

// MARK: - Graph Data Structures

struct GraphEdge: Hashable, Sendable {
    let subject: String
    let predicate: String
    let object: String
    let sourceURL: URL
}

struct MarkdownChunk: Sendable {
    let index: Int
    let sectionHeading: String
    let text: String
    let namedEntityCount: Int
    let nounCount: Int
    let wordCount: Int
}

struct ChunkExtractionReport: Sendable {
    let chunk: MarkdownChunk
    let edges: [GraphEdge]
    let durationSeconds: Double
    let timedOut: Bool
    let reusedSession: Bool
    let errorDescription: String?
}

struct BenchmarkSummary: Sendable {
    let pageTitle: String
    let markdownFileName: String
    let rawParagraphCount: Int
    let keptChunkCount: Int
    let filteredOutCount: Int
    let chunkAndFilterSeconds: Double
    let prewarmSeconds: Double
    let totalExtractionSeconds: Double
    let totalWallSeconds: Double
    let chunkReports: [ChunkExtractionReport]
    let mergedEdges: [GraphEdge]
}

// MARK: - NaturalLanguage Paragraph Chunker & Deterministic Pre-Filter

enum MarkdownNLChunker {
    struct Result {
        let rawParagraphCount: Int
        let keptChunks: [MarkdownChunk]
        let discardedReasons: [String: Int]
    }

    /// Splits Markdown into paragraphs using `NLTokenizer(unit: .paragraph)` and applies
    /// a deterministic `NLTagger` pre-filter to discard low-entity / non-factual chunks
    /// before touching the LLM.
    static func chunkAndFilter(markdown: String) -> Result {
        // 1. Cut off trailing bibliography / reference sections that add zero graph value.
        let body = stripTrailingReferenceSections(markdown)

        // 2. Paragraph segmentation via NaturalLanguage's NLTokenizer.
        let tokenizer = NLTokenizer(unit: .paragraph)
        tokenizer.string = body

        var rawParagraphs: [String] = []
        tokenizer.enumerateTokens(in: body.startIndex..<body.endIndex) { range, _ in
            let piece = String(body[range]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !piece.isEmpty {
                rawParagraphs.append(piece)
            }
            return true
        }

        // 3. Track section headings, clean markdown noise, and pre-filter with NLTagger.
        var currentHeading = "Introduction"
        var kept: [MarkdownChunk] = []
        var discarded: [String: Int] = [:]

        let tagger = NLTagger(tagSchemes: [.nameType, .lexicalClass])

        for raw in rawParagraphs {
            // Track Markdown headings (don't send bare headings to the LLM)
            if raw.hasPrefix("#") {
                let headingText = raw
                    .drop(while: { $0 == "#" || $0 == " " })
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                if !headingText.isEmpty {
                    currentHeading = headingText
                }
                discarded["heading", default: 0] += 1
                continue
            }

            // Skip image-only markdown lines
            if raw.hasPrefix("![") || raw.hasPrefix("[![") {
                discarded["image", default: 0] += 1
                continue
            }

            let cleaned = cleanMarkdownSyntax(raw)
            if cleaned.count < 85 {
                discarded["too_short_or_formula", default: 0] += 1
                continue
            }

            // Analyze entities & lexical density with NaturalLanguage
            tagger.string = cleaned
            let fullRange = cleaned.startIndex..<cleaned.endIndex

            var namedEntities = 0
            tagger.enumerateTags(
                in: fullRange,
                unit: .word,
                scheme: .nameType,
                options: [.omitWhitespace, .omitPunctuation, .joinNames]
            ) { tag, _ in
                if let tag, tag == .personalName || tag == .placeName || tag == .organizationName {
                    namedEntities += 1
                }
                return true
            }

            var words = 0
            var nouns = 0
            var verbs = 0
            tagger.enumerateTags(
                in: fullRange,
                unit: .word,
                scheme: .lexicalClass,
                options: [.omitWhitespace, .omitPunctuation]
            ) { tag, _ in
                words += 1
                if tag == .noun { nouns += 1 }
                if tag == .verb { verbs += 1 }
                return true
            }

            // Discard pure equations, short captions, or low-information filler
            guard words >= 15 else {
                discarded["low_word_count", default: 0] += 1
                continue
            }
            guard verbs >= 1 && (namedEntities >= 1 || nouns >= 6) else {
                discarded["low_entity_density", default: 0] += 1
                continue
            }

            // Merge very short consecutive bullet/paragraph items? Here we keep each
            // qualifying paragraph as an independent chunk for clean per-paragraph benchmarking.
            kept.append(
                MarkdownChunk(
                    index: kept.count + 1,
                    sectionHeading: currentHeading,
                    text: cleaned,
                    namedEntityCount: namedEntities,
                    nounCount: nouns,
                    wordCount: words
                )
            )
        }

        return Result(
            rawParagraphCount: rawParagraphs.count,
            keptChunks: kept,
            discardedReasons: discarded
        )
    }

    private static func stripTrailingReferenceSections(_ markdown: String) -> String {
        let stopHeadings = ["\n## References", "\n## External links", "\n## See also", "\n## Notes", "\n## Bibliography"]
        var cutoff = markdown.endIndex
        for marker in stopHeadings {
            if let range = markdown.range(of: marker, options: .caseInsensitive), range.lowerBound < cutoff {
                cutoff = range.lowerBound
            }
        }
        return String(markdown[..<cutoff])
    }

    private static func cleanMarkdownSyntax(_ text: String) -> String {
        var s = text
        // Remove <sup>...</sup> footnote markers
        s = s.replacingOccurrences(of: #"<sup[^>]*>.*?</sup>"#, with: "", options: .regularExpression)
        // Remove HTML tags
        s = s.replacingOccurrences(of: #"<[^>]+>"#, with: "", options: .regularExpression)
        // Replace Markdown links [label](url "optional (title)") -> label
        s = s.replacingOccurrences(of: #"\[([^\]]+)\]\([^)\s]+(?:\s+"[^"]*")?\)"#, with: "$1", options: .regularExpression)
        // Remove bold/italic markers
        s = s.replacingOccurrences(of: #"\*\*([^*]+)\*\*"#, with: "$1", options: .regularExpression)
        s = s.replacingOccurrences(of: #"\*([^*]+)\*"#, with: "$1", options: .regularExpression)
        // Collapse repeated whitespace
        s = s.replacingOccurrences(of: #"[ \t]+"#, with: " ", options: .regularExpression)
        return s.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - KnowledgeGraphBuilder Actor (Optimized for Speed & Stability)

actor KnowledgeGraphBuilder {
    /// Byte-for-byte identical instructions across all sessions to maximize KV prefix cache hits.
    static let systemInstructions = """
    Extract at most 5 high-signal factual entity-relationship triples from the excerpt.
    Use concise canonical entity names (1 to 4 words) instead of pronouns like 'it' or 'they'.
    Use terse 1-to-3-word active verb predicates (e.g., 'defined by', 'uses', 'generalizes', 'named after').
    Only extract facts explicitly stated in the text.
    """

    private var canonicalNames: [String: String] = [:]
    private var edges: Set<GraphEdge> = []

    // Session reuse state: batch up to 2 small chunks per session, passing
    // includeSchemaInPrompt: false on the follow-up turn before resetting.
    private var activeSession: LanguageModelSession?
    private var turnsInActiveSession: Int = 0
    private var charsInActiveSession: Int = 0

    private let maxChunksPerSession = 2
    private let maxCharsForSessionReuse = 1800
    private let inactivityTimeout: Duration = .seconds(15)

    /// Prewarms the on-device model and caches the system prompt prefix.
    func prewarm(pageTitle: String) -> Double {
        let start = ContinuousClock.now
        let session = makeFreshSession()
        let prefix = Prompt("Page Title: \(pageTitle)\n")
        session.prewarm(promptPrefix: prefix)
        self.activeSession = session
        self.turnsInActiveSession = 0
        self.charsInActiveSession = 0
        return start.duration(to: .now).secondsValue
    }

    private func makeFreshSession() -> LanguageModelSession {
        LanguageModelSession(instructions: Self.systemInstructions)
    }

    /// Ingests a single paragraph chunk with streaming + inactivity timeout guard.
    func ingest(
        chunk: MarkdownChunk,
        pageTitle: String,
        sourceURL: URL
    ) async -> ChunkExtractionReport {
        let start = ContinuousClock.now

        let canReuse = activeSession != nil
            && turnsInActiveSession > 0
            && turnsInActiveSession < maxChunksPerSession
            && (charsInActiveSession + chunk.text.count) <= maxCharsForSessionReuse

        let session: LanguageModelSession
        let includeSchemaInPrompt: Bool
        let reusedSession: Bool

        if canReuse, let existing = activeSession {
            session = existing
            includeSchemaInPrompt = false
            reusedSession = true
        } else if let prewarmed = activeSession, turnsInActiveSession == 0 {
            session = prewarmed
            includeSchemaInPrompt = true
            reusedSession = false
        } else {
            session = makeFreshSession()
            activeSession = session
            turnsInActiveSession = 0
            charsInActiveSession = 0
            includeSchemaInPrompt = true
            reusedSession = false
        }

        let prompt = """
        Page Title: \(pageTitle)
        Section: \(chunk.sectionHeading)
        Content:
        \(chunk.text)
        """

        do {
            let (rawTriples, timedOut) = try await streamWithInactivityTimeout(
                session: session,
                prompt: prompt,
                includeSchemaInPrompt: includeSchemaInPrompt
            )

            turnsInActiveSession += 1
            charsInActiveSession += chunk.text.count

            // If we hit a timeout or reached the batch cap, reset session on next turn
            if timedOut || turnsInActiveSession >= maxChunksPerSession {
                activeSession = nil
                turnsInActiveSession = 0
                charsInActiveSession = 0
            }

            var chunkEdges: [GraphEdge] = []
            for (rawS, rawP, rawO) in rawTriples {
                let s = canonicalize(rawS)
                let p = normalizePredicate(rawP)
                let o = canonicalize(rawO)
                guard !s.isEmpty, !p.isEmpty, !o.isEmpty, s.lowercased() != o.lowercased() else {
                    continue
                }
                let edge = GraphEdge(subject: s, predicate: p, object: o, sourceURL: sourceURL)
                edges.insert(edge)
                if !chunkEdges.contains(edge) {
                    chunkEdges.append(edge)
                }
            }

            return ChunkExtractionReport(
                chunk: chunk,
                edges: chunkEdges,
                durationSeconds: start.duration(to: .now).secondsValue,
                timedOut: timedOut,
                reusedSession: reusedSession,
                errorDescription: timedOut ? "Inactivity timeout (\(inactivityTimeout))" : nil
            )
        } catch {
            // Reset session after any error so subsequent chunks start clean
            activeSession = nil
            turnsInActiveSession = 0
            charsInActiveSession = 0
            return ChunkExtractionReport(
                chunk: chunk,
                edges: [],
                durationSeconds: start.duration(to: .now).secondsValue,
                timedOut: false,
                reusedSession: reusedSession,
                errorDescription: error.localizedDescription
            )
        }
    }

    /// Consumes `streamResponse(to:generating:includeSchemaInPrompt:)` with a per-chunk
    /// inactivity watchdog to guard against runaway guided generation.
    private func streamWithInactivityTimeout(
        session: LanguageModelSession,
        prompt: String,
        includeSchemaInPrompt: Bool
    ) async throws -> (triples: [(String, String, String)], timedOut: Bool) {
        let timeout = self.inactivityTimeout
        let lastActivity = OSAllocatedUnfairLock<ContinuousClock.Instant>(initialState: .now)
        let didTimeout = OSAllocatedUnfairLock<Bool>(initialState: false)
        let latestTriples = OSAllocatedUnfairLock<[(String, String, String)]>(initialState: [])

        let streamTask = Task {
            let stream = session.streamResponse(
                to: prompt,
                generating: ChunkGraph.self,
                includeSchemaInPrompt: includeSchemaInPrompt
            )

            for try await snapshot in stream {
                lastActivity.withLock { $0 = .now }
                if let partialTriples = snapshot.content.triples {
                    let completed: [(String, String, String)] = partialTriples.compactMap { item in
                        guard let s = item.subject, let p = item.predicate, let o = item.object else {
                            return nil
                        }
                        return (s, p, o)
                    }
                    latestTriples.withLock { $0 = completed }
                }
            }
        }

        let watchdogTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                let idle = lastActivity.withLock { $0.duration(to: .now) }
                if idle >= timeout {
                    didTimeout.withLock { $0 = true }
                    streamTask.cancel()
                    break
                }
            }
        }

        do {
            try await streamTask.value
            watchdogTask.cancel()
            return (latestTriples.withLock { $0 }, false)
        } catch is CancellationError {
            watchdogTask.cancel()
            if didTimeout.withLock({ $0 }) {
                return (latestTriples.withLock { $0 }, true)
            }
            throw CancellationError()
        } catch {
            watchdogTask.cancel()
            if didTimeout.withLock({ $0 }) {
                return (latestTriples.withLock { $0 }, true)
            }
            throw error
        }
    }

    private func canonicalize(_ entity: String) -> String {
        let cleaned = entity
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        let key = cleaned.lowercased()
        if let existing = canonicalNames[key] {
            return existing
        }
        canonicalNames[key] = cleaned
        return cleaned
    }

    private func normalizePredicate(_ predicate: String) -> String {
        predicate
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
    }

    func allEdges() -> [GraphEdge] {
        Array(edges).sorted {
            if $0.subject != $1.subject { return $0.subject < $1.subject }
            if $0.predicate != $1.predicate { return $0.predicate < $1.predicate }
            return $0.object < $1.object
        }
    }
}

// MARK: - Force-Directed Bubble Graph Layout & PDF Renderer

enum GraphPDFRenderer {
    struct BubbleNode {
        let id: String
        var position: CGPoint
        var size: CGSize
        let degree: Int
    }

    /// Saves a multi-page vector PDF:
    /// - Page 1: Full merged knowledge graph with connected bubbles + timing summary banner.
    /// - Pages 2+: 2x2 grid of each chunk's obtained subgraph with per-chunk timing.
    static func render(summary: BenchmarkSummary, to pdfURL: URL) throws {
        var mediaBox = CGRect(x: 0, y: 0, width: 1440, height: 960)
        guard let consumer = CGDataConsumer(url: pdfURL as CFURL),
              let ctx = CGContext(consumer: consumer, mediaBox: &mediaBox, nil) else {
            throw NSError(
                domain: "GraphPDFRenderer",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Failed to create PDF CGContext at \(pdfURL.path)"]
            )
        }

        // Page 1: Full Merged Graph
        ctx.beginPDFPage(nil)
        drawBackground(in: ctx, rect: mediaBox)
        drawHeaderBanner(in: ctx, pageRect: mediaBox, summary: summary)

        let graphRect = CGRect(x: 36, y: 36, width: mediaBox.width - 72, height: mediaBox.height - 140)
        drawGraphCard(
            in: ctx,
            cardRect: graphRect,
            title: "Merged Knowledge Graph (\(uniqueNodeCount(summary.mergedEdges)) bubbles, \(summary.mergedEdges.count) edges)",
            subtitle: "Canonicalized across all \(summary.keptChunkCount) processed chunks",
            edges: summary.mergedEdges,
            isMini: false
        )
        ctx.endPDFPage()

        // Pages 2+: Per-Chunk Subgraphs (2x2 grid)
        let nonEmptyReports = summary.chunkReports.filter { !$0.edges.isEmpty }
        let cardsPerPage = 4
        let totalSubPages = max(0, (nonEmptyReports.count + cardsPerPage - 1) / cardsPerPage)

        for pageIdx in 0..<totalSubPages {
            ctx.beginPDFPage(nil)
            drawBackground(in: ctx, rect: mediaBox)

            drawSubpageHeader(
                in: ctx,
                pageRect: mediaBox,
                title: "\(summary.pageTitle) — Per-Chunk Extracted Subgraphs (Page \(pageIdx + 2) of \(totalSubPages + 1))",
                subtitle: "Each box shows the connected-bubble graph extracted from one paragraph chunk"
            )

            let cols = 2
            let rows = 2
            let outerMargin: CGFloat = 36
            let gap: CGFloat = 24
            let topReserved: CGFloat = 92
            let availW = mediaBox.width - outerMargin * 2 - gap * CGFloat(cols - 1)
            let availH = mediaBox.height - topReserved - outerMargin - gap * CGFloat(rows - 1)
            let cardW = availW / CGFloat(cols)
            let cardH = availH / CGFloat(rows)

            let startIdx = pageIdx * cardsPerPage
            let endIdx = min(nonEmptyReports.count, startIdx + cardsPerPage)

            for slot in 0..<(endIdx - startIdx) {
                let report = nonEmptyReports[startIdx + slot]
                let col = slot % cols
                let row = slot / cols
                let x = outerMargin + CGFloat(col) * (cardW + gap)
                // CoreGraphics y=0 is bottom
                let y = mediaBox.height - topReserved - CGFloat(row + 1) * cardH - CGFloat(row) * gap
                let cardRect = CGRect(x: x, y: y, width: cardW, height: cardH)

                let reuseTag = report.reusedSession ? " | KV-reused" : ""
                let timeoutTag = report.timedOut ? " | TIMED OUT" : ""
                let title = String(
                    format: "Chunk #%d [%@] — %.2fs (%d triples%@%@)",
                    report.chunk.index,
                    report.chunk.sectionHeading,
                    report.durationSeconds,
                    report.edges.count,
                    reuseTag,
                    timeoutTag
                )
                let preview = String(report.chunk.text.prefix(110)) + (report.chunk.text.count > 110 ? "…" : "")

                drawGraphCard(
                    in: ctx,
                    cardRect: cardRect,
                    title: title,
                    subtitle: preview,
                    edges: report.edges,
                    isMini: true
                )
            }

            ctx.endPDFPage()
        }

        ctx.closePDF()
    }

    // MARK: - Drawing Primitives

    private static func drawBackground(in ctx: CGContext, rect: CGRect) {
        ctx.saveGState()
        ctx.setFillColor(NSColor(calibratedRed: 0.965, green: 0.973, blue: 0.988, alpha: 1.0).cgColor)
        ctx.fill(rect)
        ctx.restoreGState()
    }

    private static func drawHeaderBanner(in ctx: CGContext, pageRect: CGRect, summary: BenchmarkSummary) {
        let bannerRect = CGRect(x: 36, y: pageRect.height - 92, width: pageRect.width - 72, height: 64)
        ctx.saveGState()
        let path = CGPath(roundedRect: bannerRect, cornerWidth: 12, cornerHeight: 12, transform: nil)
        ctx.setFillColor(NSColor(calibratedRed: 0.11, green: 0.15, blue: 0.25, alpha: 1.0).cgColor)
        ctx.addPath(path)
        ctx.fillPath()
        ctx.restoreGState()

        let title = "Knowledge Graph Benchmark — \(summary.pageTitle)"
        let avgTime = summary.keptChunkCount > 0 ? summary.totalExtractionSeconds / Double(summary.keptChunkCount) : 0
        let stats = String(
            format: "Source: %@  •  Paragraphs: %d raw → %d kept (%d filtered)  •  Prewarm: %.2fs  •  LLM Total: %.2fs (%.2fs/chunk)  •  Wall: %.2fs",
            summary.markdownFileName,
            summary.rawParagraphCount,
            summary.keptChunkCount,
            summary.filteredOutCount,
            summary.prewarmSeconds,
            summary.totalExtractionSeconds,
            avgTime,
            summary.totalWallSeconds
        )

        drawText(
            title,
            in: ctx,
            rect: CGRect(x: bannerRect.minX + 20, y: bannerRect.minY + 30, width: bannerRect.width - 40, height: 26),
            font: .boldSystemFont(ofSize: 18),
            color: .white,
            alignment: .left
        )
        drawText(
            stats,
            in: ctx,
            rect: CGRect(x: bannerRect.minX + 20, y: bannerRect.minY + 9, width: bannerRect.width - 40, height: 18),
            font: .systemFont(ofSize: 11.5, weight: .medium),
            color: NSColor(calibratedWhite: 0.85, alpha: 1.0),
            alignment: .left
        )
    }

    private static func drawSubpageHeader(in ctx: CGContext, pageRect: CGRect, title: String, subtitle: String) {
        let bannerRect = CGRect(x: 36, y: pageRect.height - 78, width: pageRect.width - 72, height: 50)
        ctx.saveGState()
        let path = CGPath(roundedRect: bannerRect, cornerWidth: 10, cornerHeight: 10, transform: nil)
        ctx.setFillColor(NSColor(calibratedRed: 0.11, green: 0.15, blue: 0.25, alpha: 1.0).cgColor)
        ctx.addPath(path)
        ctx.fillPath()
        ctx.restoreGState()

        drawText(
            title,
            in: ctx,
            rect: CGRect(x: bannerRect.minX + 18, y: bannerRect.minY + 22, width: bannerRect.width - 36, height: 22),
            font: .boldSystemFont(ofSize: 15),
            color: .white,
            alignment: .left
        )
        drawText(
            subtitle,
            in: ctx,
            rect: CGRect(x: bannerRect.minX + 18, y: bannerRect.minY + 6, width: bannerRect.width - 36, height: 16),
            font: .systemFont(ofSize: 10.5, weight: .regular),
            color: NSColor(calibratedWhite: 0.85, alpha: 1.0),
            alignment: .left
        )
    }

    private static func drawGraphCard(
        in ctx: CGContext,
        cardRect: CGRect,
        title: String,
        subtitle: String,
        edges: [GraphEdge],
        isMini: Bool
    ) {
        // Card container
        ctx.saveGState()
        let cardPath = CGPath(roundedRect: cardRect, cornerWidth: 14, cornerHeight: 14, transform: nil)
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.setShadow(offset: CGSize(width: 0, height: -2), blur: 8, color: NSColor(white: 0, alpha: 0.08).cgColor)
        ctx.addPath(cardPath)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.setStrokeColor(NSColor(calibratedRed: 0.85, green: 0.88, blue: 0.93, alpha: 1.0).cgColor)
        ctx.setLineWidth(1.0)
        ctx.addPath(cardPath)
        ctx.strokePath()
        ctx.restoreGState()

        // Card header
        let headerH: CGFloat = isMini ? 48 : 54
        drawText(
            title,
            in: ctx,
            rect: CGRect(x: cardRect.minX + 16, y: cardRect.maxY - (isMini ? 24 : 28), width: cardRect.width - 32, height: 20),
            font: .boldSystemFont(ofSize: isMini ? 12 : 14),
            color: NSColor(calibratedRed: 0.12, green: 0.16, blue: 0.24, alpha: 1.0),
            alignment: .left
        )
        drawText(
            subtitle,
            in: ctx,
            rect: CGRect(x: cardRect.minX + 16, y: cardRect.maxY - headerH + 6, width: cardRect.width - 32, height: 16),
            font: .systemFont(ofSize: isMini ? 9.5 : 11),
            color: NSColor(calibratedRed: 0.42, green: 0.47, blue: 0.56, alpha: 1.0),
            alignment: .left
        )

        // Divider line
        ctx.saveGState()
        ctx.setStrokeColor(NSColor(calibratedRed: 0.92, green: 0.94, blue: 0.97, alpha: 1.0).cgColor)
        ctx.setLineWidth(1.0)
        ctx.move(to: CGPoint(x: cardRect.minX + 12, y: cardRect.maxY - headerH))
        ctx.addLine(to: CGPoint(x: cardRect.maxX - 12, y: cardRect.maxY - headerH))
        ctx.strokePath()
        ctx.restoreGState()

        let canvasRect = CGRect(
            x: cardRect.minX + 16,
            y: cardRect.minY + 16,
            width: cardRect.width - 32,
            height: cardRect.height - headerH - 28
        )

        guard !edges.isEmpty else {
            drawText(
                "No triples extracted.",
                in: ctx,
                rect: CGRect(x: canvasRect.minX, y: canvasRect.midY - 10, width: canvasRect.width, height: 20),
                font: .systemFont(ofSize: 13),
                color: .secondaryLabelColor,
                alignment: .center
            )
            return
        }

        // Compute bubble layout
        let fontSize: CGFloat = isMini ? 9.5 : (uniqueNodeCount(edges) > 35 ? 9.5 : 11.0)
        let nodes = layoutBubbles(edges: edges, in: canvasRect, fontSize: fontSize)
        let nodeByID = Dictionary(uniqueKeysWithValues: nodes.map { ($0.id, $0) })

        // Group parallel edges between same unordered pair to curve them apart
        var pairCounts: [String: Int] = [:]
        var pairSeen: [String: Int] = [:]
        for e in edges {
            let key = e.subject < e.object ? "\(e.subject)||\(e.object)" : "\(e.object)||\(e.subject)"
            pairCounts[key, default: 0] += 1
        }

        // 1. Draw directed edges + predicate pill labels
        for e in edges {
            guard let src = nodeByID[e.subject], let dst = nodeByID[e.object] else { continue }
            let key = e.subject < e.object ? "\(e.subject)||\(e.object)" : "\(e.object)||\(e.subject)"
            let total = pairCounts[key] ?? 1
            let idx = pairSeen[key, default: 0]
            pairSeen[key] = idx + 1

            let curveOffset: CGFloat
            if total == 1 {
                curveOffset = 0
            } else {
                let step: CGFloat = isMini ? 22 : 28
                curveOffset = (CGFloat(idx) - CGFloat(total - 1) / 2.0) * step
            }

            drawDirectedEdge(
                in: ctx,
                from: src,
                to: dst,
                label: e.predicate,
                curveOffset: curveOffset,
                isMini: isMini
            )
        }

        // 2. Draw bubbles on top of edges
        let maxDegree = max(1, nodes.map(\.degree).max() ?? 1)
        for node in nodes {
            drawBubble(in: ctx, node: node, maxDegree: maxDegree, fontSize: fontSize)
        }
    }

    private static func layoutBubbles(edges: [GraphEdge], in rect: CGRect, fontSize: CGFloat) -> [BubbleNode] {
        var degrees: [String: Int] = [:]
        var orderedIDs: [String] = []
        var seen: Set<String> = []

        for e in edges {
            if seen.insert(e.subject).inserted { orderedIDs.append(e.subject) }
            if seen.insert(e.object).inserted { orderedIDs.append(e.object) }
            degrees[e.subject, default: 0] += 1
            degrees[e.object, default: 0] += 1
        }

        let font = NSFont.systemFont(ofSize: fontSize, weight: .semibold)
        let n = orderedIDs.count
        let idToIndex = Dictionary(uniqueKeysWithValues: orderedIDs.enumerated().map { ($1, $0) })

        // Measure bubble sizes to fit text neatly
        var sizes: [CGSize] = orderedIDs.map { label in
            let measured = (label as NSString).size(withAttributes: [.font: font])
            let w = min(max(measured.width + 22, 64), 190)
            let h = max(measured.height + 14, 28)
            return CGSize(width: w, height: h)
        }

        // Initial deterministic placement on an ellipse sorted by degree (hubs closer to center)
        var pos: [CGPoint] = []
        let cx = rect.midX
        let cy = rect.midY
        let rx = max(rect.width * 0.36, 40)
        let ry = max(rect.height * 0.36, 40)

        for i in 0..<n {
            let angle = (2.0 * CGFloat.pi * CGFloat(i)) / CGFloat(max(n, 1))
            let deg = degrees[orderedIDs[i]] ?? 1
            let radialScale: CGFloat = deg >= 4 ? 0.45 : (deg >= 2 ? 0.78 : 1.0)
            pos.append(CGPoint(
                x: cx + cos(angle) * rx * radialScale,
                y: cy + sin(angle) * ry * radialScale
            ))
        }

        // Fruchterman-Reingold force-directed iterations
        let area = max(rect.width * rect.height, 10_000)
        let k = sqrt(area / CGFloat(max(n, 1))) * 0.85
        let iterations = n > 25 ? 240 : 180
        var temperature = min(rect.width, rect.height) * 0.14

        for _ in 0..<iterations {
            var disp = Array(repeating: CGPoint.zero, count: n)

            // Pairwise repulsion + bubble bounding-box collision repulsion
            for i in 0..<n {
                for j in (i + 1)..<n {
                    var dx = pos[i].x - pos[j].x
                    var dy = pos[i].y - pos[j].y
                    var dist = hypot(dx, dy)
                    if dist < 0.01 {
                        dx = 0.5
                        dy = 0.5
                        dist = 0.7
                    }

                    // Standard repulsive force
                    var force = (k * k) / dist

                    // Extra overlap push when bubbles are closer than their combined radii + padding
                    let minSep = (sizes[i].width + sizes[j].width) * 0.52 + 18
                    if dist < minSep {
                        force += (minSep - dist) * 4.5
                    }

                    let fx = (dx / dist) * force
                    let fy = (dy / dist) * force
                    disp[i].x += fx
                    disp[i].y += fy
                    disp[j].x -= fx
                    disp[j].y -= fy
                }
            }

            // Spring attraction along edges
            for e in edges {
                guard let i = idToIndex[e.subject], let j = idToIndex[e.object], i != j else { continue }
                let dx = pos[i].x - pos[j].x
                let dy = pos[i].y - pos[j].y
                let dist = max(hypot(dx, dy), 0.01)
                let ideal = max(k * 0.9, (sizes[i].width + sizes[j].width) * 0.65 + 40)
                let force = (dist - ideal) * 0.35
                let fx = (dx / dist) * force
                let fy = (dy / dist) * force
                disp[i].x -= fx
                disp[i].y -= fy
                disp[j].x += fx
                disp[j].y += fy
            }

            // Gentle gravity toward center to keep disconnected components tidy
            let gravity: CGFloat = n > 25 ? 0.08 : 0.04
            for i in 0..<n {
                disp[i].x += (cx - pos[i].x) * gravity
                disp[i].y += (cy - pos[i].y) * gravity
            }

            // Apply clamped step displacements in unbounded space (final pass fits to canvas)
            for i in 0..<n {
                let len = max(hypot(disp[i].x, disp[i].y), 0.001)
                let step = min(len, temperature)
                pos[i].x += (disp[i].x / len) * step
                pos[i].y += (disp[i].y / len) * step
            }

            temperature *= 0.985
        }

        // Normalize & fit nicely into the canvas with breathing room
        var minX = CGFloat.greatestFiniteMagnitude
        var maxX = -CGFloat.greatestFiniteMagnitude
        var minY = CGFloat.greatestFiniteMagnitude
        var maxY = -CGFloat.greatestFiniteMagnitude
        for i in 0..<n {
            minX = min(minX, pos[i].x - sizes[i].width * 0.5)
            maxX = max(maxX, pos[i].x + sizes[i].width * 0.5)
            minY = min(minY, pos[i].y - sizes[i].height * 0.5)
            maxY = max(maxY, pos[i].y + sizes[i].height * 0.5)
        }

        let spanW = max(maxX - minX, 1)
        let spanH = max(maxY - minY, 1)
        let targetW = max(rect.width - 28, 40)
        let targetH = max(rect.height - 28, 40)
        let scale = min(1.0, min(targetW / spanW, targetH / spanH))
        let midX = (minX + maxX) * 0.5
        let midY = (minY + maxY) * 0.5

        for i in 0..<n {
            pos[i].x = rect.midX + (pos[i].x - midX) * scale
            pos[i].y = rect.midY + (pos[i].y - midY) * scale
            if scale < 0.85 {
                sizes[i].width *= max(scale, 0.78)
                sizes[i].height *= max(scale, 0.82)
            }
        }

        return (0..<n).map { i in
            BubbleNode(
                id: orderedIDs[i],
                position: pos[i],
                size: sizes[i],
                degree: degrees[orderedIDs[i]] ?? 1
            )
        }
    }

    private static func drawDirectedEdge(
        in ctx: CGContext,
        from src: BubbleNode,
        to dst: BubbleNode,
        label: String,
        curveOffset: CGFloat,
        isMini: Bool
    ) {
        let dx = dst.position.x - src.position.x
        let dy = dst.position.y - src.position.y
        let dist = max(hypot(dx, dy), 0.001)
        let ux = dx / dist
        let uy = dy / dist
        let nx = -uy
        let ny = ux

        // Control point for quadratic Bezier
        let mid = CGPoint(
            x: (src.position.x + dst.position.x) * 0.5 + nx * curveOffset,
            y: (src.position.y + dst.position.y) * 0.5 + ny * curveOffset
        )

        // Trim endpoint so arrowhead stops neatly at destination bubble border
        let targetTanX = dst.position.x - mid.x
        let targetTanY = dst.position.y - mid.y
        let targetTanLen = max(hypot(targetTanX, targetTanY), 0.001)
        let tx = targetTanX / targetTanLen
        let ty = targetTanY / targetTanLen

        let rx = dst.size.width * 0.5 + 3
        let ry = dst.size.height * 0.5 + 3
        let borderDist = (rx * ry) / max(hypot(ry * tx, rx * ty), 0.001)
        let arrowTip = CGPoint(x: dst.position.x - tx * borderDist, y: dst.position.y - ty * borderDist)

        // Stroke curve
        ctx.saveGState()
        ctx.setStrokeColor(NSColor(calibratedRed: 0.53, green: 0.60, blue: 0.71, alpha: 0.78).cgColor)
        ctx.setLineWidth(isMini ? 1.15 : 1.35)
        ctx.move(to: src.position)
        ctx.addQuadCurve(to: arrowTip, control: mid)
        ctx.strokePath()

        // Arrowhead
        let arrowLen: CGFloat = isMini ? 6.5 : 8.0
        let arrowHalfW: CGFloat = isMini ? 3.2 : 4.0
        let base = CGPoint(x: arrowTip.x - tx * arrowLen, y: arrowTip.y - ty * arrowLen)
        let left = CGPoint(x: base.x - ty * arrowHalfW, y: base.y + tx * arrowHalfW)
        let right = CGPoint(x: base.x + ty * arrowHalfW, y: base.y - tx * arrowHalfW)

        ctx.setFillColor(NSColor(calibratedRed: 0.39, green: 0.47, blue: 0.60, alpha: 0.92).cgColor)
        ctx.move(to: arrowTip)
        ctx.addLine(to: left)
        ctx.addLine(to: right)
        ctx.closePath()
        ctx.fillPath()
        ctx.restoreGState()

        // Predicate badge at quadratic midpoint (t = 0.5)
        let labelPoint = CGPoint(
            x: 0.25 * src.position.x + 0.5 * mid.x + 0.25 * arrowTip.x,
            y: 0.25 * src.position.y + 0.5 * mid.y + 0.25 * arrowTip.y
        )
        let predFont = NSFont.systemFont(ofSize: isMini ? 7.5 : 8.5, weight: .medium)
        let measured = (label as NSString).size(withAttributes: [.font: predFont])
        let pillRect = CGRect(
            x: labelPoint.x - (measured.width + 10) * 0.5,
            y: labelPoint.y - (measured.height + 4) * 0.5,
            width: measured.width + 10,
            height: measured.height + 4
        )

        ctx.saveGState()
        let pillPath = CGPath(roundedRect: pillRect, cornerWidth: pillRect.height * 0.5, cornerHeight: pillRect.height * 0.5, transform: nil)
        ctx.setFillColor(NSColor(calibratedRed: 0.97, green: 0.98, blue: 1.0, alpha: 0.92).cgColor)
        ctx.setStrokeColor(NSColor(calibratedRed: 0.80, green: 0.85, blue: 0.92, alpha: 0.9).cgColor)
        ctx.setLineWidth(0.75)
        ctx.addPath(pillPath)
        ctx.drawPath(using: .fillStroke)
        ctx.restoreGState()

        drawText(
            label,
            in: ctx,
            rect: CGRect(x: pillRect.minX + 3, y: pillRect.minY + 1, width: pillRect.width - 6, height: pillRect.height - 2),
            font: predFont,
            color: NSColor(calibratedRed: 0.24, green: 0.30, blue: 0.42, alpha: 1.0),
            alignment: .center
        )
    }

    private static func drawBubble(in ctx: CGContext, node: BubbleNode, maxDegree: Int, fontSize: CGFloat) {
        let rect = CGRect(
            x: node.position.x - node.size.width * 0.5,
            y: node.position.y - node.size.height * 0.5,
            width: node.size.width,
            height: node.size.height
        )
        let corner = rect.height * 0.5
        let path = CGPath(roundedRect: rect, cornerWidth: corner, cornerHeight: corner, transform: nil)

        // Color bubbles by centrality (degree)
        let ratio = CGFloat(node.degree) / CGFloat(max(maxDegree, 1))
        let fillColor: NSColor
        let strokeColor: NSColor
        let textColor: NSColor

        if node.degree >= 4 || ratio >= 0.65 {
            fillColor = NSColor(calibratedRed: 0.23, green: 0.36, blue: 0.78, alpha: 1.0)
            strokeColor = NSColor(calibratedRed: 0.14, green: 0.24, blue: 0.58, alpha: 1.0)
            textColor = .white
        } else if node.degree >= 2 {
            fillColor = NSColor(calibratedRed: 0.85, green: 0.92, blue: 0.99, alpha: 1.0)
            strokeColor = NSColor(calibratedRed: 0.32, green: 0.52, blue: 0.84, alpha: 1.0)
            textColor = NSColor(calibratedRed: 0.10, green: 0.18, blue: 0.36, alpha: 1.0)
        } else {
            fillColor = NSColor(calibratedRed: 0.93, green: 0.97, blue: 0.94, alpha: 1.0)
            strokeColor = NSColor(calibratedRed: 0.42, green: 0.68, blue: 0.54, alpha: 1.0)
            textColor = NSColor(calibratedRed: 0.12, green: 0.26, blue: 0.18, alpha: 1.0)
        }

        ctx.saveGState()
        ctx.setShadow(offset: CGSize(width: 0, height: -1.5), blur: 4, color: NSColor(white: 0, alpha: 0.14).cgColor)
        ctx.setFillColor(fillColor.cgColor)
        ctx.addPath(path)
        ctx.fillPath()
        ctx.restoreGState()

        ctx.saveGState()
        ctx.setStrokeColor(strokeColor.cgColor)
        ctx.setLineWidth(node.degree >= 4 ? 1.8 : 1.2)
        ctx.addPath(path)
        ctx.strokePath()
        ctx.restoreGState()

        let font = NSFont.systemFont(ofSize: fontSize, weight: node.degree >= 3 ? .bold : .semibold)
        let textH = font.ascender - font.descender + 2
        let textRect = CGRect(
            x: rect.minX + 8,
            y: rect.midY - textH * 0.5,
            width: rect.width - 16,
            height: textH
        )
        drawText(node.id, in: ctx, rect: textRect, font: font, color: textColor, alignment: .center)
    }

    private static func drawText(
        _ string: String,
        in ctx: CGContext,
        rect: CGRect,
        font: NSFont,
        color: NSColor,
        alignment: NSTextAlignment
    ) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = alignment
        paragraph.lineBreakMode = .byTruncatingTail

        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: paragraph
        ]
        let attrStr = NSAttributedString(string: string, attributes: attrs)

        NSGraphicsContext.saveGraphicsState()
        let nsCtx = NSGraphicsContext(cgContext: ctx, flipped: false)
        NSGraphicsContext.current = nsCtx
        attrStr.draw(in: rect)
        NSGraphicsContext.restoreGraphicsState()
    }

    private static func uniqueNodeCount(_ edges: [GraphEdge]) -> Int {
        var nodes: Set<String> = []
        for e in edges {
            nodes.insert(e.subject)
            nodes.insert(e.object)
        }
        return nodes.count
    }
}

// MARK: - Helpers

private extension Duration {
    var secondsValue: Double {
        let c = components
        return Double(c.seconds) + Double(c.attoseconds) * 1e-18
    }
}

// MARK: - CLI Entry Point

@main
struct GraphGenBenchmarkMain {
    static func main() async throws {
        let wallStart = ContinuousClock.now
        let args = Array(CommandLine.arguments.dropFirst())
        let folderURL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()

        var markdownURL = folderURL.appendingPathComponent("wiki_distance_euclidienne.md")
        var outputPDFURL = folderURL.appendingPathComponent("knowledge_graph_distance_euclidienne.pdf")
        var maxChunks: Int? = nil

        var idx = 0
        var positional: [String] = []
        while idx < args.count {
            if args[idx] == "--max-chunks", idx + 1 < args.count {
                maxChunks = Int(args[idx + 1])
                idx += 2
            } else {
                positional.append(args[idx])
                idx += 1
            }
        }
        if positional.count >= 1 {
            markdownURL = URL(fileURLWithPath: positional[0])
        }
        if positional.count >= 2 {
            outputPDFURL = URL(fileURLWithPath: positional[1])
        }

        print("🚀 Starting @Generable Knowledge Graph Extraction Benchmark")
        print("   Markdown: \(markdownURL.path)")
        print("   PDF Out : \(outputPDFURL.path)")

        // Check Apple Intelligence / FoundationModels availability
        let availability = SystemLanguageModel.default.availability
        guard case .available = availability else {
            print("❌ SystemLanguageModel is unavailable: \(availability)")
            exit(1)
        }

        let markdown = try String(contentsOf: markdownURL, encoding: .utf8)
        let pageTitle = markdownURL.deletingPathExtension().lastPathComponent
            .replacingOccurrences(of: "wiki_", with: "")
            .replacingOccurrences(of: "_", with: " ")
            .capitalized

        // 1. Chunk by paragraph with NaturalLanguage + deterministic pre-filter
        let chunkStart = ContinuousClock.now
        let chunkResult = MarkdownNLChunker.chunkAndFilter(markdown: markdown)
        let chunkSeconds = chunkStart.duration(to: .now).secondsValue

        var chunksToProcess = chunkResult.keptChunks
        if let maxChunks, chunksToProcess.count > maxChunks {
            chunksToProcess = Array(chunksToProcess.prefix(maxChunks))
        }

        let discardedCount = chunkResult.rawParagraphCount - chunkResult.keptChunks.count
        print(String(
            format: "\n🧩 NLTokenizer + NLTagger Pre-Filter: %.2f ms",
            chunkSeconds * 1000.0
        ))
        print("   Raw paragraphs : \(chunkResult.rawParagraphCount)")
        print("   Kept chunks    : \(chunkResult.keptChunks.count) (processing \(chunksToProcess.count))")
        print("   Discarded      : \(discardedCount) \(chunkResult.discardedReasons)")

        // 2. Prewarm model & KV prefix cache
        let builder = KnowledgeGraphBuilder()
        let prewarmSeconds = await builder.prewarm(pageTitle: pageTitle)
        print(String(format: "\n🔥 Model prewarm(promptPrefix:) queued in %.2f ms", prewarmSeconds * 1000.0))

        // 3. Extract graph triplets chunk-by-chunk via KnowledgeGraphBuilder actor
        print("\n⛏️  Extracting @Generable triples (max 5/chunk, 15s inactivity guard)...")
        let extractionStart = ContinuousClock.now
        var reports: [ChunkExtractionReport] = []

        for chunk in chunksToProcess {
            let report = await builder.ingest(
                chunk: chunk,
                pageTitle: pageTitle,
                sourceURL: markdownURL
            )
            reports.append(report)

            let flags = [
                report.reusedSession ? "KV-reused" : "fresh-session",
                report.timedOut ? "TIMEOUT" : nil,
                report.errorDescription != nil && !report.timedOut ? "ERR: \(report.errorDescription!)" : nil
            ].compactMap { $0 }.joined(separator: ", ")

            print(String(
                format: "   [Chunk %02d/%02d | %-26@] %.2fs | %d triples | %d chars | %@",
                chunk.index,
                chunksToProcess.count,
                String(chunk.sectionHeading.prefix(26)) as NSString,
                report.durationSeconds,
                report.edges.count,
                chunk.text.count,
                flags
            ))
            for edge in report.edges {
                print("      • (\(edge.subject)) —[\(edge.predicate)]→ (\(edge.object))")
            }
        }

        let totalExtractionSeconds = extractionStart.duration(to: .now).secondsValue
        let mergedEdges = await builder.allEdges()
        let totalWallSeconds = wallStart.duration(to: .now).secondsValue

        // 4. Render obtained graphs as connected bubbles into PDF
        let summary = BenchmarkSummary(
            pageTitle: pageTitle,
            markdownFileName: markdownURL.lastPathComponent,
            rawParagraphCount: chunkResult.rawParagraphCount,
            keptChunkCount: chunksToProcess.count,
            filteredOutCount: discardedCount,
            chunkAndFilterSeconds: chunkSeconds,
            prewarmSeconds: prewarmSeconds,
            totalExtractionSeconds: totalExtractionSeconds,
            totalWallSeconds: totalWallSeconds,
            chunkReports: reports,
            mergedEdges: mergedEdges
        )

        let pdfStart = ContinuousClock.now
        try GraphPDFRenderer.render(summary: summary, to: outputPDFURL)
        let pdfSeconds = pdfStart.duration(to: .now).secondsValue

        let uniqueNodes = Set(mergedEdges.flatMap { [$0.subject, $0.object] })
        let avgPerChunk = chunksToProcess.isEmpty ? 0 : totalExtractionSeconds / Double(chunksToProcess.count)

        print("\n========================================================================")
        print("📊 BENCHMARK SUMMARY")
        print("========================================================================")
        print(String(format: "  NL Chunk + Filter : %.3f s (%.1f ms)", chunkSeconds, chunkSeconds * 1000))
        print(String(format: "  Prewarm           : %.3f s", prewarmSeconds))
        print(String(format: "  LLM Extraction    : %.3f s (avg %.2f s/chunk across %d chunks)", totalExtractionSeconds, avgPerChunk, chunksToProcess.count))
        print(String(format: "  PDF Rendering     : %.3f s", pdfSeconds))
        print(String(format: "  Total Wall Time   : %.3f s", totalWallSeconds))
        print("  Unique Bubbles    : \(uniqueNodes.count)")
        print("  Merged Edges      : \(mergedEdges.count)")
        print("  Saved PDF         : \(outputPDFURL.path)")
        print("========================================================================")
    }
}
