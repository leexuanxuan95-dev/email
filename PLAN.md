# Brevity — Phase 0 Plan

> Multi-account email client with on-device AI summarization. Subscription-only. Zero backend. Apple frameworks only.

---

## 1. App Identity

| Field | Value |
|---|---|
| App name | **Brevity** |
| Bundle ID | `com.atrium.brevity` |
| Tagline | Three-sentence email. All your accounts. Nothing in the cloud. |
| Primary category | Productivity |
| Secondary category | Business |
| Age rating | 4+ |
| Languages (v1) | English (en-US) only |
| Min iOS | 17.0 (AI summary/reply gated to iOS 18.1+; iOS 17 falls back to NLEmbedding classifier + extractive summary) |
| Devices | iPhone (primary), iPad (universal), Apple Watch (v1.3), Mac Catalyst (v2.0) |
| Developer | Zhang Jiahao · jasperabundant@gmail.com · +60 177023664 |
| GitHub Pages | `https://leexuanxuan95-dev.github.io/brevity/` |

---

## 2. 6-Week Build Milestones

Scoped tight for App Store ship in ~6 weeks. CONCEPT §13's 12-week MVP is decomposed and the v1.1 features that make Brevity competitive vs Apple Mail (Snooze / Send Later / tracking-pixel block / AI reply) are pulled into v1.0 — without them the differentiation collapses to "Apple Mail + summary," which won't convert subscribers.

| Week | Phase | Deliverable |
|---|---|---|
| 1 | Phase 1 — Scaffold | Xcode project, folder layout per BRIEF §3, StoreKit config, Info.plist, capabilities, `--review-mode` arg, Hello World build |
| 2 | Phase 2 — Engine (1/2) | IMAP4rev1 client (`Network.framework` + TLS), SMTP client, RFC 5322 parser, MIME multipart decoder, Message-ID dedup, IMAP IDLE, OAuth 2.0 (Gmail) |
| 3 | Phase 2 — Engine (2/2) | Foundation Models summary/reply pipeline (iOS 18.1+ branch), NLEmbedding classifier (iOS 17 fallback), HTML tracking-pixel stripper (`WKContentRuleListStore` + pre-parse), tests with fixtures |
| 4 | Phase 3 — Features (1/2) | Onboarding, account-add flows (Gmail OAuth + iCloud app-password + generic IMAP), unified inbox, mail list, mail viewer, compose, reply, search, settings |
| 5 | Phase 3 — Features (2/2) | Snooze, Send Later, smart gestures, templates, AI summary UI, AI reply UI, tracking-pixel banner, Widget (unread count), pull-to-refresh, offline queue |
| 6 | Phase 4 + 5 — Paywall + Submit | 5 paywall placements, StoreKit sandbox test, anti-dark-pattern build hook, TestFlight upload, App Store Connect metadata, GitHub Pages, Submit |

Post-launch (after Apple approval):
- **v1.1** (+3w): Outlook/O365 OAuth, Apple Watch app, mail rules engine, Spotlight indexing
- **v1.2** (+3w): RSVP/EventKit, attachment OCR (Vision), phishing-keyword flag, Live Activity for Send Later queue
- **v2.0** (+6w): Exchange ActiveSync, iPad three-pane, Mac Catalyst, CloudKit family sharing of templates/rules
- **v2.1** (+4w): Vision Pro, additional locales (zh-Hans, ja, ko, es)

---

## 3. StoreKit Product IDs

Four product IDs, subscription-only, per BRIEF §1.4. Free tier remains genuinely usable per CONCEPT §11 anti-watermark posture.

| Product ID | Tier | Price | Trial | Subscription group |
|---|---|---|---|---|
| `com.atrium.brevity.pro.monthly` | Pro | $4.99 / month | 7 days | `brevity_main` |
| `com.atrium.brevity.pro.annual` | Pro | $29.99 / year | 7 days | `brevity_main` |
| `com.atrium.brevity.proplus.monthly` | Pro+ | $9.99 / month | 14 days | `brevity_main` |
| `com.atrium.brevity.proplus.annual` | Pro+ | $59.99 / year | 14 days | `brevity_main` |

All four in one subscription group so Pro ↔ Pro+ is a proper upgrade/downgrade via Apple's group-switching (no double-billing, no re-trial gaming).

### Tier feature split

| Capability | Free | Pro | Pro+ |
|---|---|---|---|
| Mail accounts | 1 | 3 | Unlimited |
| Unified inbox | ✓ | ✓ | ✓ |
| Read / Archive / Delete / Star | ✓ | ✓ | ✓ |
| Compose / Reply / Forward | ✓ | ✓ | ✓ |
| Search (single account) | ✓ | ✓ | ✓ |
| Search (cross-account) | — | ✓ | ✓ |
| AI 3-sentence summary | — | ✓ | ✓ |
| AI reply suggestions (3 tones) | — | ✓ | ✓ |
| Snooze | — | ✓ | ✓ |
| Send Later | — | ✓ | ✓ |
| Tracking-pixel block | — | ✓ | ✓ |
| Templates | — | ✓ | ✓ |
| Smart gestures (custom) | — | ✓ | ✓ |
| Auto-classification (7 categories) | — | ✓ | ✓ |
| Unread-count widget | ✓ | ✓ | ✓ |
| Mail rules engine (local) | — | — | ✓ |
| Apple Watch quick reply | — | — | ✓ |
| Live Activity (Send Later queue) | — | — | ✓ |
| Attachment OCR (Vision) | — | — | ✓ |
| RSVP / EventKit auto-add | — | — | ✓ |
| CloudKit sync of templates / rules | — | — | ✓ |
| Phishing-keyword flag | — | — | ✓ |

The free tier is **fully functional as a mail client for one account**. No watermark, no banner, no inbox-size cap. The pitch for Pro is "summarize / triage / time-shift"; for Pro+ it's "everything, on every device, automated."

---

## 4. Apple Developer Capabilities

To enable in Xcode "Signing & Capabilities" pane before Phase 1 build:

| Capability | Identifier | Reason |
|---|---|---|
| App Groups | `group.com.atrium.brevity` | Share Keychain, mail DB, and `.eml` body files between app, widget, watch app |
| iCloud / CloudKit | `iCloud.com.atrium.brevity` | Pro+ sync of templates, rules, gesture prefs (NOT mail content — mail stays per-account in user's own provider) |
| Background Modes | `fetch`, `remote-notification`, `processing` | `BGAppRefreshTask` for incremental sync, `BGProcessingTask` for Send Later wake & Snooze return, remote-notification for APNs silent push from Gmail |
| Push Notifications | APNs | New-mail notifications for accounts that support push (Gmail Cloud Console-mediated; iCloud Mail push; Outlook push) |
| Keychain Sharing | `com.atrium.brevity.keychain` | OAuth tokens + IMAP app-passwords shared between app and widget/watch |
| Sign in with Apple | — | NOT enabled — app does not require account creation |
| Associated Domains | `applinks:leexuanxuan95-dev.github.io` | OAuth deep-link callback for Gmail (avoids custom URL scheme race) |

### Info.plist permission strings (final wording, ≤ 2 sentences each, plain English)

| Key | String |
|---|---|
| `NSContactsUsageDescription` | Brevity matches email addresses to your contacts so the sender names and avatars in your inbox look familiar. Your contacts are never sent off your device. |
| `NSCameraUsageDescription` | Used only when you attach a photo or scan a document into a draft. The camera is never opened in the background. |
| `NSPhotoLibraryAddUsageDescription` | Save email attachments to your Photos library when you tap "Save to Photos". |
| `NSPhotoLibraryUsageDescription` | Pick a photo to attach to your draft. Brevity only reads photos you explicitly select. |
| `NSCalendarsUsageDescription` | When you accept a meeting invite (.ics) attached to an email, Brevity adds it to your calendar. No automatic scans of your calendar take place. |
| `NSFaceIDUsageDescription` | Unlock Brevity with Face ID so your inbox stays private if your phone is unlocked by someone else. |
| `NSUserNotificationUsageDescription` | (alert/sound/badge requested via `UNUserNotificationCenter`, no Info.plist key needed past iOS 12) |

`ITSAppUsesNonExemptEncryption` = `NO` (we use only Apple TLS / Keychain crypto, all exempt under BIS 740.17(b)).

---

## 5. Critical Architectural Decisions

### 5.1 IMAP / SMTP without third-party SDKs

`MailCore2` is GPL-licensed (cannot bundle in a closed-source App Store app without violating GPL). Apple's `MailKit` (iOS 18.4+) is for mail-handler extensions, not for an IMAP client. Therefore:

> **Brevity ships a hand-written, minimal IMAP4rev1 + SMTP client on `Network.framework` with `NWConnection` + `tls`.**

This is the only feasible $0-cost, Apple-only path. Scope is bounded:
- IMAP4rev1 commands: LOGIN/AUTHENTICATE XOAUTH2, SELECT, EXAMINE, LIST, LSUB, FETCH (BODY.PEEK[HEADER], BODY.PEEK[]), UID FETCH, UID STORE (flags), UID COPY, UID MOVE, EXPUNGE, IDLE, NOOP, LOGOUT
- SMTP commands: EHLO, STARTTLS, AUTH PLAIN / AUTH XOAUTH2, MAIL FROM, RCPT TO, DATA, QUIT
- No POP3 (deprecated, marginal user base)
- RFC 5322 message format, RFC 2045 MIME multipart decoding, RFC 2047 encoded-word header decoding (UTF-8/Latin-1), RFC 2231 continuation parameters

Engine module: ~3,000 LOC Swift. Fixture-tested against Dovecot dump captures (public-domain Postfix dumps for SMTP).

### 5.2 Gmail push without backend

Gmail's official push API requires a Google Cloud Pub/Sub topic (= backend). Out of scope. **Fallback:** IMAP IDLE while app is foregrounded; `BGAppRefreshTask` every ~15min when backgrounded; APNs only used for OS-mediated wake (not for actual mail content).

User-visible effect: Gmail account on Brevity may show new mail 0-15min later than the official Gmail app. Documented in Settings → "About push" + onboarding.

### 5.3 AI gating

| iOS version | AI summary | AI reply (3 tones) | Classifier |
|---|---|---|---|
| iOS 17.0 – 18.0 | Extractive (first-sentence + TextRank) | — (locked, banner "Requires iOS 18.1+") | NLEmbedding cosine to category centroids |
| iOS 18.1+ | Foundation Models (`LanguageModelSession`) | Foundation Models with 3 tone prompts | Foundation Models with NLEmbedding pre-filter for cost |

Engine exposes `AISummarizer.summarize(_:) async throws -> String` and `AISummarizer.reply(to:tone:) async throws -> String` — concrete impl chosen at runtime via `#available` check. Tests cover both branches.

### 5.4 Mail storage

- Headers + metadata: SwiftData `MailMessageCache` in App Group container, `NSFileProtectionComplete`.
- Bodies (HTML + plaintext + raw `.eml`): individual files in `App Group/Mail/{accountID}/{messageID}.eml`, `NSFileProtectionComplete`. SwiftData only stores the relative path. Rationale: mail bodies are often multi-MB; cramming them into SQLite blobs causes WAL bloat and slow VACUUM. Filesystem files are mmap'd and instantly evictable.
- OAuth tokens, IMAP passwords: Keychain (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`).
- Send Later draft queue: `.eml` files in `App Group/Outbox/`, processed by `BGProcessingTaskRequest`.
- Snooze queue: SwiftData `SnoozeQueueItem` rows + `BGAppRefreshTaskRequest` wake.

### 5.5 Tracking-pixel block (implementation choice)

Two strategies, both implemented:
1. **Default**: pre-parse HTML at fetch-time, replace `<img src="http://...">` whose host matches a bundled tracker domain list (~200 entries from EasyPrivacy public list, public-domain CC0 — bundled at submission time, refreshed via app update) with a placeholder `<img src="data:image/svg+xml;…">` showing a tiny "blocked" icon. Counter shown to user.
2. **Belt-and-suspenders**: render via `WKWebView` configured with a `WKContentRuleList` that blocks all loads from the same tracker domain set. Catches edge cases the pre-parser missed (CSS `background-image`, `<picture>` srcset).

User can switch to "load all images" or "ask each time" in Settings.

### 5.6 Anti-feature enforcement (build-time check)

Phase 4 deliverable includes a Run Script Build Phase that fails the build if any of these strings appear in the codebase:
- `Mixpanel`, `Amplitude`, `Sentry`, `Firebase`, `FBSDK`, `GoogleAnalytics`, `Adjust`
- `Countdown`, `CountdownTimer` inside any file in `Features/Paywall/`
- `URLSession.shared` calls to hosts outside an allowlist (`googleapis.com`, `outlook.office.com`, Apple's push gateways, GitHub Pages)
- Any `print()` of mail body content (catches accidental logging of PII)

---

## 6. Open Questions

| # | Question | Required by | My default if no answer |
|---|---|---|---|
| 1 | Gmail Cloud Console OAuth client ID (free to create under your Google account, not a paid API) | Phase 5 | I'll scaffold with `BREVITY_GMAIL_CLIENT_ID` placeholder; you create the client in Google Cloud Console before TestFlight upload |
| 2 | Apple Developer team ID for capability provisioning | Phase 1 | Use Xcode "personal team" stub; switch to real team at Phase 5 |
| 3 | App Store Connect app record (do you want me to draft the description for you to paste, or do you want me to use App Store Connect API?) | Phase 5 | I'll draft and you paste manually — API requires App Store Connect API key generation which is fine but adds a setup step |
| 4 | Should I include a built-in "Spark settings import" tool (parse a Spark export file and pre-fill account fields)? CONCEPT §14 mentions Spark migration as a key risk. | Phase 3 | Defer to v1.1 — Spark's export format is undocumented and unstable. v1.0 ships a one-screen "Switch from Spark" guide instead. |

Defaults applied unless you override. None block Phase 1.

---

## 7. App Review Notes (Drafted from CONCEPT §11 + §4 + §7 + §14)

This will go into App Store Connect "App Review Information → Notes" at Phase 5. Drafted now so the Phase 1 `--review-mode` scaffold matches.

```
Brevity is a multi-account email client with on-device AI summarization. All
mail processing is local; nothing leaves the device except mail-protocol
traffic (IMAP/SMTP/Gmail OAuth) directly to the user's chosen mail provider.
We operate no backend. We collect no analytics. We have no third-party SDKs.

To test:

1. Launch the app. Tap "Skip" on the welcome screen to enter the demo
   account that ships with --review-mode.
2. The demo account is loaded with 12 mock emails covering all 7
   categories (communication, notification, promotion, receipt, travel,
   social, other) and includes 2 emails with tracking pixels, 1 meeting
   invite (.ics), and 1 HTML email exceeding 1 MB.
3. Tap any email to see the AI 3-sentence summary appear at the top.
   (On iOS 18.1+ this uses Foundation Models on-device; on iOS 17 it
   uses extractive summarization via NaturalLanguage.framework.)
4. Tap "Reply" → "Suggest with AI" to see 3 tone variants (short /
   standard / detailed). Tap one to insert into the compose view.
5. Tap-and-hold an email to see "Snooze until tomorrow 9am" and
   "Send Later".
6. Tap the gear icon → "Tracking pixels" to see the per-email
   counter ("N pixels blocked").
7. Subscription paywall is accessible from Settings → "Brevity Pro" or
   any locked feature surface (e.g. tapping AI Reply on free tier). The
   close X is always visible top-right at t=0. Restore Purchases is
   always visible.

To launch demo mode without TestFlight:
   xcrun simctl launch booted com.atrium.brevity --review-mode

No login is required. No personal data is collected. No mail is uploaded
anywhere except the user's own mail provider via standard IMAP/SMTP.

Disclaimer language: Brevity's AI summary is a convenience feature. It
is not a substitute for reading the original email. Critical decisions
(legal, medical, financial) should always be based on the original
message, not the summary. Brevity does not "predict," "diagnose," or
"guarantee" anything about email content.

Contact: jasperabundant@gmail.com · +60 177023664 · Zhang Jiahao.
```

---

## 8. Risks Tracked from Phase 0

| Risk | Where it bites | Mitigation now |
|---|---|---|
| Hand-rolled IMAP client missing edge-case servers (Yahoo strict, some hosted Exchange) | Phase 2 fixtures pass but real-world account fails | Phase 2 includes a "BYO IMAP" test harness; v1.0 ships with only Gmail + iCloud + a "Generic IMAP" path; problematic servers reported via in-app feedback |
| Foundation Models API surface still maturing | Phase 2 AI branch | Wrap behind a protocol `AISummarizationStrategy`; both branches (FM and extractive) implement same interface; can swap without touching call sites |
| Apple may reject "AI" framing as predictive | Phase 5 review | Settings copy and onboarding both say "Brevity uses on-device language models to summarize emails for convenience. The summary is not a substitute for reading the message." Paywall copy says "Three-sentence summary." Not "AI does your email." |
| Subscription rejection ("paywall too aggressive") | Phase 4-5 | Free tier is 1 account with full mail-client function. No locked surfaces until user opts into AI / Snooze / Send Later / multi-account. Paywall close X at t=0, 44×44 pt. |
| Privacy nutrition label | Phase 5 | Default Not Collected. Even crashes go through Apple MetricKit (Apple-mediated, opt-in via system Settings). |
| Gmail OAuth deep-link race | Phase 3 | Use Associated Domains + `applinks:` instead of custom URL scheme. Falls back to Safari View Controller with PKCE. |

---

## 9. Folder Layout (Confirmed)

Will be created at Phase 1 per BRIEF §3, modified for email specifics:

```
Brevity/
├── README.md
├── PLAN.md                                   # this file
├── CONCEPT.md                                # copy of 61_EMAIL.md
├── EXECUTION_BRIEF.md                        # copy of v2 brief
├── Brevity.xcodeproj/
├── Products.storekit
├── Brevity/
│   ├── App/
│   │   ├── BrevityApp.swift                  # @main, parses --review-mode
│   │   ├── AppRouter.swift
│   │   ├── ReviewMode.swift                  # 12-mail demo dataset
│   │   └── Info.plist
│   ├── Features/
│   │   ├── Onboarding/
│   │   ├── Accounts/                         # add / list / edit accounts
│   │   ├── Inbox/                            # unified + per-account list
│   │   ├── Message/                          # mail viewer + AI summary
│   │   ├── Compose/                          # compose + reply + AI suggest
│   │   ├── Snooze/
│   │   ├── SendLater/
│   │   ├── Search/
│   │   ├── Templates/
│   │   ├── Gestures/                         # settings for custom gestures
│   │   ├── TrackingShield/
│   │   ├── Paywall/                          # 5 placements
│   │   └── Settings/
│   ├── Engine/
│   │   ├── IMAP/
│   │   │   ├── IMAPConnection.swift          # NWConnection wrapper
│   │   │   ├── IMAPCommands.swift            # command builders
│   │   │   ├── IMAPResponseParser.swift      # parser
│   │   │   └── IMAPClient.swift              # high-level API
│   │   ├── SMTP/
│   │   │   ├── SMTPConnection.swift
│   │   │   └── SMTPClient.swift
│   │   ├── RFC5322/
│   │   │   ├── MessageParser.swift
│   │   │   ├── MIMEDecoder.swift
│   │   │   └── EncodedWord.swift
│   │   ├── OAuth/
│   │   │   ├── GmailOAuth.swift              # PKCE flow
│   │   │   └── TokenStore.swift              # Keychain
│   │   ├── AI/
│   │   │   ├── AISummarizationStrategy.swift # protocol
│   │   │   ├── FoundationModelSummarizer.swift  # iOS 18.1+
│   │   │   ├── ExtractiveSummarizer.swift    # iOS 17 fallback
│   │   │   ├── ReplyGenerator.swift
│   │   │   └── Classifier.swift              # NLEmbedding-based
│   │   ├── Tracking/
│   │   │   ├── TrackerDomainList.swift       # bundled EasyPrivacy subset
│   │   │   ├── HTMLSanitizer.swift
│   │   │   └── WebKitRuleList.swift
│   │   └── Background/
│   │       ├── SnoozeScheduler.swift
│   │       └── SendLaterScheduler.swift
│   ├── Subscription/
│   │   ├── StoreKitController.swift
│   │   ├── EntitlementsStore.swift
│   │   └── PaywallComponents.swift
│   ├── Storage/
│   │   ├── Models.swift                      # SwiftData @Model
│   │   ├── PersistenceController.swift
│   │   ├── AppGroup.swift                    # FileManager helpers
│   │   └── MailBodyStore.swift               # .eml files on disk
│   ├── Resources/
│   │   ├── Assets.xcassets
│   │   ├── Localizable.xcstrings             # en-US only for v1
│   │   ├── Fonts/                            # SF only — no custom fonts
│   │   └── BundledData/
│   │       ├── TrackerDomains.json
│   │       ├── DemoEmails.json               # 12 mails for --review-mode
│   │       └── CategoryCentroids.mlmodel     # NLEmbedding centroids
│   └── Widgets/
│       ├── UnreadCountWidget.swift
│       └── BrevityWidgetBundle.swift
├── Tests/
│   ├── EngineTests.swift
│   ├── IMAPParserTests.swift
│   ├── RFC5322Tests.swift
│   ├── AITests.swift
│   ├── TrackingShieldTests.swift
│   ├── StoreKitTests.swift
│   └── ReviewModeTests.swift
├── AppStoreConnect/
│   ├── description-en.md
│   ├── keywords-en.txt
│   ├── promotional-text-en.md
│   ├── what-is-new-en.md
│   ├── review-notes.md                       # synthesized notes verbatim
│   └── screenshots/
│       └── 6.7-inch/
└── github-pages/
    ├── index.html
    ├── privacy.html
    ├── eula.html
    └── support.html
```

---

## 10. Phase 0 Gate

See terminal output. Ready for Phase 1 on "go".
