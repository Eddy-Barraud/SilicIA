import Foundation
import FoundationModels

@Generable
struct ExtractedTriple {
    @Guide(description: "Canonical name of the source entity, e.g. 'SwiftUI'")
    var subject: String

    @Guide(description: "Short active verb phrase, e.g. 'uses', 'created by', 'replaces'")
    var predicate: String

    @Guide(description: "Canonical name of the target entity or concise fact")
    var object: String
}

@Generable
struct ChunkGraph {
    @Guide(description: "Factual relationships explicitly stated in the text", .maximumCount(12))
    var triples: [ExtractedTriple]
}

struct GraphEdge: Hashable, Sendable {
    let subject: String
    let predicate: String
    let object: String
    let sourceURL: URL
}

actor KnowledgeGraphBuilder {
    private var canonicalNames: [String: String] = [:]
    private var edges: Set<GraphEdge> = []

    func ingest(markdownChunk: String, pageTitle: String, sourceURL: URL) async throws {
        // Fresh session per chunk keeps token usage bounded
        let session = LanguageModelSession(
            instructions: """
            Extract concise, factual entity-relationship triples from the Markdown excerpt.
            Use explicit entity names rather than pronouns like 'it' or 'they'.
            Only extract facts directly stated in the text.
            """
        )

        let prompt = """
        Page Title: \(pageTitle)
        Content:
        \(markdownChunk)
        """

        let response = try await session.respond(to: prompt, generating: ChunkGraph.self)

        for raw in response.content.triples {
            let s = canonicalize(raw.subject)
            let p = raw.predicate.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let o = canonicalize(raw.object)
            guard !s.isEmpty, !p.isEmpty, !o.isEmpty else { continue }
            edges.insert(GraphEdge(subject: s, predicate: p, object: o, sourceURL: sourceURL))
        }
    }

    private func canonicalize(_ entity: String) -> String {
        let cleaned = entity.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = cleaned.lowercased()
        if let existing = canonicalNames[key] {
            return existing
        }
        canonicalNames[key] = cleaned
        return cleaned
    }

    func allEdges() -> [GraphEdge] {
        Array(edges)
    }
}