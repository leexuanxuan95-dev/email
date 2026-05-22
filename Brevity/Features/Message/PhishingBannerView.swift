import SwiftUI

/// Pro+ phishing detector: pure-heuristic, on-device, no network. We never
/// quarantine — only flag. Apple App Review rejects apps that filter / move
/// mail without user consent.
enum PhishingDetector {

    static let suspiciousKeywords: [String] = [
        "verify your account",
        "verify your identity",
        "your account has been suspended",
        "click here to reactivate",
        "unusual sign-in",
        "we have detected suspicious activity",
        "your payment was declined",
        "claim your prize",
        "you have won",
        "your package is held",
        "update your billing information",
        "tax refund pending",
    ]

    /// Returns true if the message looks phishy enough to warrant a non-
    /// blocking warning banner. False positives are OK — we don't take any
    /// action without user input.
    static func likelyPhishing(subject: String, body: String, from address: String) -> Bool {
        // Pro+ feature only; we still let everyone see the banner if it
        // matches (the check is cheap and the warning is universally helpful),
        // but the marketed-as-Pro+ "phishing flag" is the more aggressive
        // pattern set we'll add post-launch.
        let blob = (subject + "\n" + body).lowercased()
        for keyword in suspiciousKeywords {
            if blob.contains(keyword) {
                return true
            }
        }
        // Generic free-mail domains pretending to be financial services
        let trustedFinancePatterns = ["bofa", "chase", "wellsfargo", "amex", "paypal", "stripe", "venmo"]
        let isFreeMail = ["@gmail.com", "@yahoo.com", "@hotmail.com", "@outlook.com", "@protonmail.com"]
            .contains(where: { address.lowercased().hasSuffix($0) })
        if isFreeMail {
            for brand in trustedFinancePatterns {
                if blob.contains(brand) && blob.contains("verify") {
                    return true
                }
            }
        }
        return false
    }
}

struct PhishingBannerView: View {
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.body)
                .foregroundStyle(.red)
            VStack(alignment: .leading, spacing: 2) {
                Text("Looks like it might be phishing")
                    .font(.callout.weight(.semibold))
                Text("Don't tap any links or share any codes until you verify the sender through another channel.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(12)
        .background(Color.red.opacity(0.10), in: RoundedRectangle(cornerRadius: 12))
    }
}
