import Foundation
import NaturalLanguage

/// Email category classifier. The naive bag-of-keywords pass catches obvious
/// patterns (e.g. "verification code", "tracking number", "boarding pass");
/// ambiguous mail falls through to an NLEmbedding cosine vs hand-picked
/// category centroid keywords.
///
/// The classifier intentionally does NOT call Foundation Models — even on
/// iOS 18.1+ — because classifying every incoming email through an LLM would
/// burn battery for no quality gain on the easy 80% of email. The Foundation
/// Models pipeline is reserved for summary + reply, where it adds value.
struct MailClassifier: Sendable {

    func classify(subject: String, body: String, from address: String) -> MailCategory {
        let blob = (subject + "\n" + body + "\n" + address).lowercased()

        if let cat = keywordHit(blob) { return cat }
        return embeddingFallback(blob)
    }

    // MARK: - Keyword rules

    private func keywordHit(_ blob: String) -> MailCategory? {
        // Order matters: more specific patterns checked first. Travel must
        // beat Receipt for "Your boarding pass receipt" mails.

        // Travel: airline / hotel / rideshare cues, plus airport-code patterns
        if containsAny(blob, of: [
            "boarding pass", "itinerary", "flight booking", "reservation confirmed",
            "reservation confirmation", "hotel booking", "your stay", "airbnb",
            "rental confirmation", "departure", "arrival", "gate change",
            "check-in opens", "check-in is now open", "flight number",
        ]) { return .travel }

        // Receipt: invoices, payment notifications, order confirmations
        if containsAny(blob, of: [
            "your receipt", "your invoice", "payment received", "payment of $",
            "order #", "order confirmation", "thanks for your purchase",
            "thank you for your order", "your statement is ready",
            "transaction details", "charged $", "amount charged", "refund issued",
            "subtotal:", "total: $", "billing summary",
        ]) { return .receipt }

        // Notification: system / utility / security mail
        if containsAny(blob, of: [
            "verification code", "verify your", "reset your password",
            "password was reset", "we noticed a new sign-in", "alert:",
            "security alert", "your code is", "two-factor", "2fa",
            "sign-in attempt", "magic link", "one-time code", "your otp",
            "system status", "scheduled maintenance",
        ]) { return .notification }

        // Promotion: marketing keywords (broader than the notification set)
        if containsAny(blob, of: [
            "% off", "% discount", "save up to", "limited time", "sale ends",
            "exclusive offer", "promo code", "best deals", "free shipping",
            "ends tonight", "while supplies last", "shop now", "new collection",
            "extra 10%", "extra 15%", "extra 20%", "for a limited time",
        ]) || (blob.contains("unsubscribe") && blob.contains("sale")) {
            return .promotion
        }

        // Social: known social/network mentions
        if containsAny(blob, of: [
            "tagged you in", "mentioned you", "sent you a message",
            "wants to connect", "new follower", "started following",
            "liked your", "commented on your", "@facebook.com",
            "@linkedin.com", "@twitter.com", "@x.com", "@instagram.com",
            "@meta.com", "@threads.net", "@reddit.com",
        ]) { return .social }

        // Communication: explicit reply / forward markers and meeting-prep cues
        if containsAny(blob, of: ["re: ", "fw: ", "fwd: "]) ||
           (blob.contains("agenda") && blob.contains("meeting")) {
            return .communication
        }
        return nil
    }

    private func containsAny(_ haystack: String, of needles: [String]) -> Bool {
        for n in needles { if haystack.contains(n) { return true } }
        return false
    }

    // MARK: - Embedding fallback

    /// Score the email's average sentence vector against handpicked centroid
    /// keywords for each category. Whichever centroid has the highest cosine
    /// wins. Falls back to `.other` if no embedding is available for the
    /// detected language.
    private func embeddingFallback(_ blob: String) -> MailCategory {
        guard let embedding = NLEmbedding.wordEmbedding(for: .english) else {
            return .other
        }
        let vector = textVector(blob, embedding: embedding)
        guard !vector.allSatisfy({ $0 == 0 }) else { return .other }

        var best: (category: MailCategory, score: Double) = (.other, -1)
        for category in MailCategory.allCases {
            let centroid = centroidVector(for: category, embedding: embedding)
            let score = cosine(vector, centroid)
            if score > best.score { best = (category, score) }
        }
        // Threshold: don't claim a category if cosine is too low.
        return best.score < 0.25 ? .other : best.category
    }

    private func centroidVector(for category: MailCategory, embedding: NLEmbedding) -> [Double] {
        let keywords: [String]
        switch category {
        case .communication: keywords = ["meeting", "agenda", "discuss", "reply", "follow up", "question", "thanks", "team", "schedule"]
        case .notification: keywords = ["alert", "security", "code", "password", "verification", "notification", "update"]
        case .promotion: keywords = ["sale", "discount", "offer", "deal", "save", "exclusive", "free shipping", "limited"]
        case .receipt: keywords = ["receipt", "invoice", "payment", "order", "purchase", "total", "amount", "charged"]
        case .travel: keywords = ["flight", "hotel", "reservation", "booking", "itinerary", "departure", "arrival", "trip"]
        case .social: keywords = ["friend", "follow", "follower", "post", "tagged", "mention", "comment", "like", "share"]
        case .other: keywords = ["newsletter", "weekly", "digest", "update", "monthly"]
        }
        let dim = embedding.dimension
        var sum = [Double](repeating: 0, count: dim)
        var hits = 0
        for word in keywords {
            if let vec = embedding.vector(for: word) {
                for i in 0..<dim { sum[i] += vec[i] }
                hits += 1
            }
        }
        if hits > 0 {
            for i in 0..<dim { sum[i] /= Double(hits) }
        }
        return sum
    }

    private func textVector(_ text: String, embedding: NLEmbedding) -> [Double] {
        let dim = embedding.dimension
        var sum = [Double](repeating: 0, count: dim)
        var count = 0
        let tokenizer = NLTokenizer(unit: .word)
        tokenizer.string = text
        tokenizer.enumerateTokens(in: text.startIndex..<text.endIndex) { range, _ in
            let word = text[range].lowercased()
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
