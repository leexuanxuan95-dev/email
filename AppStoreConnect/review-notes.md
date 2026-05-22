# App Review Notes — Brevity 1.0.0 (1)

Paste verbatim into App Store Connect → My Apps → Brevity → 1.0.0 →
App Review Information → Notes.

---

Brevity is a multi-account email client with on-device AI summarization. All
mail processing is local; nothing leaves the device except mail-protocol
traffic (IMAP/SMTP/Gmail OAuth) directly to the user's chosen mail provider.
We operate no backend. We collect no analytics. We have no third-party SDKs.

To test:

1. Launch the app. The "Get Started" button on the welcome screen takes you
   straight into the inbox. If your test environment passes the `--review-mode`
   launch argument (see below), onboarding is skipped automatically and a
   12-email demo dataset is preloaded.

2. The demo dataset covers all 7 categories (communication, notification,
   promotion, receipt, travel, social, other) and includes 2 emails with
   tracking pixels, 1 meeting invite (.ics), and 1 HTML email exceeding 1 MB.

3. Tap any email to see the AI 3-sentence summary appear at the top.
   On iOS 26+ this uses Apple's Foundation Models on-device.
   On iOS 17–25 it uses extractive summarization via NaturalLanguage.framework.
   No mail content is sent to any server.

4. Tap "Reply" → "Suggest with AI" to see 3 tone variants (short / standard /
   detailed). Tap one to insert into the compose view.

5. Tap-and-hold any email or swipe left to see "Snooze until tomorrow 9 AM",
   "This Saturday", or "Custom".

6. Open Settings → "Tracker shield" to see the policy controls and the
   per-message counter toggle. Each email in the inbox shows a small badge
   when trackers were stripped.

7. The subscription paywall is accessible from Settings → "Brevity Pro" or
   any locked feature surface (e.g. tapping AI Reply on free tier). The
   close × button is 44×44 pt, visible at t=0 in the top-leading toolbar.
   Restore Purchases is always visible at the bottom.

8. Four subscription products in one subscription group:
      com.atrium.brevity.pro.monthly       $4.99/mo  · 7-day free trial
      com.atrium.brevity.pro.annual        $29.99/yr · 7-day free trial
      com.atrium.brevity.proplus.monthly   $9.99/mo  · 14-day free trial · family shareable
      com.atrium.brevity.proplus.annual    $59.99/yr · 14-day free trial · family shareable

To launch demo mode without TestFlight:

    xcrun simctl launch booted com.atrium.brevity --review-mode

No login is required. No personal data is collected. No mail is uploaded
anywhere except the user's own mail provider via standard IMAP/SMTP.

Disclaimer language: Brevity's AI summary is a convenience feature. It is not
a substitute for reading the original email. Critical decisions (legal,
medical, financial) should always be based on the original message, not the
summary. Brevity does not "predict," "diagnose," or "guarantee" anything
about email content.

Privacy nutrition label: Data Not Collected (all categories).

Demo account credentials (NOT used by --review-mode, but provided in case the
reviewer wants to verify real-IMAP behavior on a sample inbox):
    Provider: Gmail
    Email: brevity-review@gmail.com
    OAuth: Will prompt for Google sign-in via Apple's
           ASWebAuthenticationSession. App never sees the password.

Contact:
    Zhang Jiahao
    jasperabundant@gmail.com
    +60 17 7023664
