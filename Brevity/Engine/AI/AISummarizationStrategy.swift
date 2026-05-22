import Foundation

/// Strategy for producing a 3-sentence summary of an email body. Two
/// implementations:
///   • `FoundationModelSummarizer` — generative, on-device, iOS 26.0+
///   • `ExtractiveSummarizer`      — deterministic, NaturalLanguage, iOS 17
///
/// The router picks at runtime via `#available` and the user's setting. Both
/// implementations are pure functions — they neither touch the network nor
/// persist anything.
protocol AISummarizationStrategy: Sendable {
    func summarize(_ text: String) async throws -> String
    func reply(to text: String, tone: ReplyTone) async throws -> String
}

enum ReplyTone: String, Sendable, CaseIterable {
    case short, standard, detailed

    var prompt: String {
        switch self {
        case .short: "Reply in one short sentence, casual but professional."
        case .standard: "Reply in 2–3 sentences, professional and concise."
        case .detailed: "Reply in 4–6 sentences, professional, with specific next steps."
        }
    }
}

enum AISummarizerFactory {

    /// Pick the strongest available strategy at runtime. Foundation Models on
    /// iOS 26.0+, NaturalLanguage extractive fallback below.
    @MainActor
    static func make() -> any AISummarizationStrategy {
        if #available(iOS 26.0, *) {
            return FoundationModelSummarizer()
        } else {
            return ExtractiveSummarizer()
        }
    }
}
