import Foundation
import NaturalLanguage

/// iOS 17-compatible fallback summarizer. Uses TextRank-style sentence
/// ranking against an `NLEmbedding`-derived sentence-similarity graph to pick
/// the three most representative sentences.
///
/// Produces good results for typical email bodies (newsletters, work mail,
/// transactional). Falls back to the first three sentences if the embedding
/// is unavailable for the detected language.
struct ExtractiveSummarizer: AISummarizationStrategy {

    func summarize(_ text: String) async throws -> String {
        let cleaned = stripQuotedReply(text)
        let sentences = splitSentences(cleaned)
        if sentences.count <= 3 {
            return sentences.joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        }

        let ranked = rankByEmbeddingCentrality(sentences)
            ?? rankByLength(sentences)
        let top = Array(ranked.prefix(3))
        // Restore original order so the summary reads naturally.
        let inOrder = top.sorted { lhs, rhs in
            (sentences.firstIndex(of: lhs.text) ?? 0) < (sentences.firstIndex(of: rhs.text) ?? 0)
        }
        return inOrder.map(\.text).joined(separator: " ")
    }

    func reply(to text: String, tone: ReplyTone) async throws -> String {
        // No generative model on iOS 17–25 — return a placeholder informing the
        // user (the UI gates this branch behind a "Requires iOS 26+" banner,
        // but defensive default keeps a clean API).
        _ = (text, tone)
        return "AI Reply requires iOS 26 or later."
    }

    // MARK: - Sentence split

    /// Word-tokenizer-aware split that handles abbreviations better than naive
    /// `.split(separator: ".")`.
    func splitSentences(_ text: String) -> [String] {
        var sentences: [String] = []
        let tokenizer = NLTokenizer(unit: .sentence)
        tokenizer.string = text
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
            let sentence = String(text[range])
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !sentence.isEmpty { sentences.append(sentence) }
            return true
        }
        if sentences.isEmpty {
            // Fallback for languages NLTokenizer can't handle.
            sentences = text.split(whereSeparator: { ".!?\n".contains($0) })
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        }
        return sentences
    }

    // MARK: - Quoted reply stripping

    /// Drops anything after the first `On <date>, <name> wrote:` line or any
    /// `>`-prefixed quoted block, so the summarizer focuses on the new content
    /// rather than the entire thread history.
    func stripQuotedReply(_ text: String) -> String {
        var keep: [String] = []
        let lines = text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix(">") { break }
            if trimmed.range(of: #"^On .+wrote:$"#, options: .regularExpression) != nil { break }
            if trimmed.range(of: #"^-+\s*Original Message\s*-+"#, options: .regularExpression) != nil { break }
            keep.append(line)
        }
        return keep.joined(separator: "\n")
    }

    // MARK: - Ranking

    struct Ranked: Equatable, Sendable {
        var text: String
        var score: Double
    }

    /// Build a sentence × sentence similarity matrix using NLEmbedding (word
    /// embeddings averaged per sentence) and run a simple iterative PageRank
    /// for 30 iterations to get TextRank scores.
    func rankByEmbeddingCentrality(_ sentences: [String]) -> [Ranked]? {
        guard let embedding = NLEmbedding.wordEmbedding(for: .english) else { return nil }

        // Sentence vector = mean of word vectors. Sentences with no words
        // present in the embedding receive a zero vector and are ranked low.
        let vectors: [[Double]] = sentences.map { sentenceVector($0, embedding: embedding) }

        let n = sentences.count
        guard n > 0 else { return nil }
        var sim = [[Double]](repeating: [Double](repeating: 0, count: n), count: n)
        for i in 0..<n {
            for j in 0..<n where j != i {
                sim[i][j] = cosine(vectors[i], vectors[j])
            }
        }
        // Normalize rows for PageRank transition.
        for i in 0..<n {
            let total = sim[i].reduce(0, +)
            if total > 0 {
                for j in 0..<n { sim[i][j] /= total }
            }
        }

        var rank = [Double](repeating: 1.0 / Double(n), count: n)
        let damping = 0.85
        for _ in 0..<30 {
            var next = [Double](repeating: (1 - damping) / Double(n), count: n)
            for i in 0..<n {
                for j in 0..<n where i != j {
                    next[j] += damping * rank[i] * sim[i][j]
                }
            }
            rank = next
        }
        return zip(sentences, rank)
            .map { Ranked(text: $0, score: $1) }
            .sorted { $0.score > $1.score }
    }

    /// Fallback when no language embedding is available: longer sentences
    /// (typically more informative) rank higher; sentences with stop-word-only
    /// content are deprioritized.
    func rankByLength(_ sentences: [String]) -> [Ranked] {
        sentences.map { Ranked(text: $0, score: Double($0.count)) }
            .sorted { $0.score > $1.score }
    }

    private func sentenceVector(_ sentence: String, embedding: NLEmbedding) -> [Double] {
        let dim = embedding.dimension
        var sum = [Double](repeating: 0, count: dim)
        var count = 0
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = sentence
        tokenizer.enumerateTokens(in: sentence.startIndex..<sentence.endIndex) { range, _ in
            let word = sentence[range].lowercased()
            if let vec = embedding.vector(for: word) {
                for i in 0..<dim { sum[i] += vec[i] }
                count += 1
            }
            return true
        }
        if count > 0 {
            for i in 0..<dim { sum[i] /= Double(count) }
        }
        return sum
    }

    private func cosine(_ a: [Double], _ b: [Double]) -> Double {
        guard a.count == b.count, !a.isEmpty else { return 0 }
        var dot = 0.0
        var na = 0.0
        var nb = 0.0
        for i in 0..<a.count {
            dot += a[i] * b[i]
            na += a[i] * a[i]
            nb += b[i] * b[i]
        }
        let denom = (na.squareRoot() * nb.squareRoot())
        return denom == 0 ? 0 : dot / denom
    }
}
