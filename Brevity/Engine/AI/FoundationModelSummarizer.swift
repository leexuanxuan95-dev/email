import Foundation

#if canImport(FoundationModels)
import FoundationModels
#endif

/// iOS 26.0+ on-device generative summarizer + reply suggester. Uses Apple's
/// `FoundationModels` framework — runs entirely on-device on Apple-silicon
/// iPhones with sufficient memory. Older OS versions fall back to
/// `ExtractiveSummarizer`.
///
/// All prompts are deterministic and contain no user PII other than the
/// message body itself, which never leaves the device.
struct FoundationModelSummarizer: AISummarizationStrategy {

    func summarize(_ text: String) async throws -> String {
        let body = clipBody(text)
#if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            do {
                let session = LanguageModelSession(instructions: Self.summaryInstructions)
                let response = try await session.respond(to: "Summarize this email:\n\n\(body)")
                return response.content.trimmingCharacters(in: .whitespacesAndNewlines)
            } catch {
                // Fall through to extractive
            }
        }
#endif
        return try await ExtractiveSummarizer().summarize(body)
    }

    func reply(to text: String, tone: ReplyTone) async throws -> String {
        let body = clipBody(text)
#if canImport(FoundationModels)
        if #available(iOS 26.0, *) {
            do {
                let instructions = """
                You are drafting an email reply on the user's behalf. \(tone.prompt)
                Output only the reply body — no greeting line, no signature, no quotes.
                Never invent facts (dates, amounts, names) not in the original message.
                """
                let session = LanguageModelSession(instructions: instructions)
                let response = try await session.respond(to: "Original message:\n\n\(body)\n\nReply:")
                return response.content.trimmingCharacters(in: .whitespacesAndNewlines)
            } catch {
                return "AI Reply is currently unavailable. Please try again."
            }
        }
#endif
        return "AI Reply requires iOS 26 or later."
    }

    private func clipBody(_ text: String) -> String {
        let max = 6000
        if text.count <= max { return text }
        let truncated = text.prefix(max)
        return String(truncated) + "\n\n[…message truncated for length]"
    }

    private static let summaryInstructions = """
    You summarize emails in exactly 3 short sentences. The first sentence states the
    sender's main point or request. The second sentence captures the key supporting
    detail (date, amount, action). The third sentence states what (if anything) the
    user needs to do.

    Rules:
    - No greeting, no sign-off, no preamble like "this email is about".
    - No invented facts. If a fact isn't in the message, omit it.
    - English only.
    - If the email is a one-line notification, return that line as the summary
      followed by two empty placeholders so the user understands there was
      nothing else to summarize.
    """
}
