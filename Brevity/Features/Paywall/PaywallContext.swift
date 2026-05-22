import Foundation

/// Why the paywall is being shown. Drives the headline copy and which feature
/// is highlighted at the top of the sheet. Identifiable so SwiftUI's
/// `.sheet(item:)` deduplicates by value when the user re-taps a locked
/// surface.
enum PaywallContext: Identifiable, Equatable {
    case settings
    case lockedFeature(EntitlementsStore.Capability)
    case accountLimit

    var id: String {
        switch self {
        case .settings: return "settings"
        case .lockedFeature(let cap): return "feature.\(String(describing: cap))"
        case .accountLimit: return "accountLimit"
        }
    }

    var headline: String {
        switch self {
        case .settings:
            return "Brevity Pro"
        case .accountLimit:
            return "Add more accounts"
        case .lockedFeature(let cap):
            switch cap {
            case .aiSummary:    return "Summarize in 3 sentences"
            case .aiReply:      return "Reply with AI"
            case .snooze:       return "Snooze for later"
            case .sendLater:    return "Send Later"
            case .trackingShield: return "Block tracker pixels"
            case .templates:    return "Save replies as templates"
            case .smartGestures: return "Customize swipe gestures"
            case .crossAccountSearch: return "Search across accounts"
            case .multipleAccounts: return "Add more accounts"
            case .watchApp:     return "Apple Watch reply"
            case .mailRules:    return "Automate with rules"
            case .liveActivity: return "Live Activity for queued mail"
            case .attachmentOCR: return "OCR scanned attachments"
            case .rsvpEventKit: return "Auto-add invites to Calendar"
            case .cloudKitFamilySync: return "Sync templates across devices"
            case .phishingFlag: return "Phishing keyword flag"
            }
        }
    }

    var requiredTier: EntitlementsStore.Tier {
        if case .lockedFeature(let cap) = self {
            switch cap {
            case .watchApp, .mailRules, .liveActivity, .attachmentOCR,
                 .rsvpEventKit, .cloudKitFamilySync, .phishingFlag:
                return .proPlus
            default:
                return .pro
            }
        }
        return .pro
    }
}
