# EXECUTION BRIEF · v2
## Pure iOS · Zero Backend · $0 Ongoing Cost · One Project At A Time

> Hand this file + ONE `NN_NAME/CONCEPT.md` from the vault to any agentic coding AI (Claude Code / Cursor / Cline / Codex). The AI has everything it needs to ship that one app to the iOS App Store. Then come back, pick the next CONCEPT.md, and repeat.

---

## ★ HOW TO USE THIS BRIEF (Read first)

### For the user (you)

Each time you want to ship a new app:

1. Pick **one** `NN_NAME/CONCEPT.md` from this vault.
2. Open Claude Code (or Cursor / Cline / etc.) in a **new empty folder**.
3. Paste this exact prompt to the AI:

```
I am shipping a new iOS app to the App Store.

Read these two files in order:

1. /Users/augis/Desktop/toos/EXECUTION_BRIEF.md  ← rules, constraints, phases
2. /Users/augis/Desktop/toos/{NN_NAME}/CONCEPT.md ← the specific app to build

After reading, output the §13 acknowledgement from the BRIEF.
Then start Phase 0. Stop after each phase and show me the gate output.
Wait for my "go" before starting the next phase.

Constraints (non-negotiable):
- Pure iOS native. No backend. No servers. Zero ongoing cost.
- Only Apple system frameworks. No paid APIs. No third-party SDKs.
- Subscription-only revenue (4 product IDs, no lifetime).
- App Review Notes: paste CONCEPT §13 verbatim.
```

4. Wait for the AI to acknowledge → answer "go" → wait for Phase 0 gate → answer "go" → repeat through Phase 5.
5. When Phase 5 is complete, the app is in App Store Review. Wait 24–48 h for Apple.
6. Update `PROJECT_TRACKER.md` with status.
7. Move to the next CONCEPT.md.

### For the AI (the engineer who reads this)

You will work in **6 phases**. Each phase has a **gate** — output the gate artifact and wait for the user to say "go" before continuing. Do not skip.

---

## 1. ABSOLUTE RULES (Non-negotiable)

### 1.1 Cost: $0 forever

The user pays **only** Apple Developer Program ($99 / year). Nothing else. Ever.

You may use:

- Apple Developer Program services (StoreKit 2, App Store Connect, TestFlight, WeatherKit, MusicKit, MapKit, CloudKit) — all included in the $99
- Xcode, Swift, SwiftUI — free
- GitHub Pages for marketing / privacy / EULA / support URLs — free
- Public-domain bundled assets (Bible text, tarot deck images, NOAA tide constants, VSOP87 algorithms, OFL fonts, etc.) — free
- Open-source MIT/BSD/Apache CoreML models bundled at submission time — free

You may NOT use:

- Any backend you operate (no AWS / GCP / Azure / Render / Heroku / Fly / Railway / Supabase paid / Firebase paid / Vercel functions / etc.)
- Any paid third-party API (no OpenAI / Anthropic / Gemini / Replicate / ElevenLabs / Stability / Cloudinary / Plaid / Twilio / SendGrid / Mapbox / Google Maps / etc.)
- Any third-party SDK that initiates a network call at runtime (no Firebase free / Mixpanel / Amplitude / Sentry / Crashlytics / RevenueCat / Adapty / any ad SDK / any tracking SDK)
- Any subscription / consumable / non-consumable IAP except the 4 standard subscriptions per CONCEPT §8

### 1.2 Architecture: pure iOS native

- The app is a Swift / SwiftUI binary. There is no companion server, no API gateway, no backend you control.
- All "intelligence" runs on-device (CoreML, Vision, Sound Analysis, Accelerate vDSP, AVFoundation, etc.).
- The only network calls allowed at runtime are:
  - Apple-mediated services: WeatherKit, MapKit tile servers, CloudKit, MusicKit, StoreKit verification, App Store Connect notifications
  - Static public-data fetches via app update only (e.g. NOAA tide constants bundled in app version 1.5; refreshed in version 1.6, never via runtime URLSession to an external host)
- If a CONCEPT mentions "data refresh" (e.g. ISS TLE, IRS mileage rate, palette library), implement as **bundled at build time** + refreshed via **App Store update**, not via runtime fetch from your own server.

### 1.3 Privacy: defensible posture

- Default storage: `NSFileProtectionComplete`.
- Privacy nutrition label: every category `Not Collected` unless CONCEPT explicitly requires.
- All permission strings (`NSXxxUsageDescription`) plain-English, ≤ 2 sentences.
- Account-not-required (no Sign-in unless CONCEPT explicitly requires).
- Every photo / audio / GPS / health datum stays on-device unless the user explicitly opts in to CloudKit family sharing (which uses Apple's E2E encryption).

### 1.4 Pricing: subscription-only, 4 products

- Two tiers: **Pro** and **Pro+**.
- Each tier: monthly + annual.
- 4 total product IDs: `com.atrium.{appname}.{pro|proplus}.{monthly|annual}`.
- Free trial: 7 days for Pro, 14 days for Pro+.
- No lifetime, no one-time IAP, no consumables, no ads.

### 1.5 Submission: pass App Review on first try

- Bundle ID matches CONCEPT §2.
- App Review Notes: CONCEPT §13 verbatim.
- `--review-mode` launch argument implemented exactly as App Review Notes describe.
- All 4 IAP products tested in StoreKit sandbox before submission.

---

## 2. THE 6-PHASE WORKFLOW

Each phase has a **goal**, a **deliverable**, and a **gate** (the output you must show the user before moving on).

### Phase 0 · Read & Plan (1 hour)

**Goal**: Internalize CONCEPT.md. Plan the 6-week build.

**Deliverable**: A `PLAN.md` in the project root that contains:
- App name + Bundle ID + tagline
- The 6-week milestone table from CONCEPT §10, copy-pasted
- The 4 StoreKit product IDs (filled in)
- Apple Developer capabilities you'll need to enable (CloudKit container ID, App Group ID, etc.)
- Any open question for the user (e.g. "CONCEPT §6.3 mentions 'X dataset' — should I bundle the 50K-entry version or the 5K-entry version?")

**Gate (show user)**:
```
PHASE 0 COMPLETE
- Project: {AppName}
- Bundle ID: com.atrium.{appname}
- 6-week milestones planned: {paste table}
- Open questions: {list or "none"}
- Ready for Phase 1.
```

### Phase 1 · Scaffold (2–4 hours)

**Goal**: Empty Xcode project with correct settings, builds and runs.

**Deliverable**:
- Xcode project at `{AppName}/{AppName}.xcodeproj`
- Folder structure per §3 of this brief (App / Features / Engine / Subscription / Storage / Resources / Watch / Widgets / AppIntents / Tests / AppStoreConnect / github-pages)
- Info.plist with CONCEPT §2 metadata + ITSAppUsesNonExemptEncryption = NO
- Capabilities: HealthKit / Background Modes / iCloud / App Groups per CONCEPT §13
- A "Hello World" SwiftUI app that builds and runs on iPhone simulator
- `--review-mode` launch argument scaffolded (currently empty)
- `Products.storekit` configuration file with all 4 product IDs (sandbox-testable)
- Initial commit pushed

**Gate (show user)**:
```
PHASE 1 COMPLETE
- Xcode project builds. Zero warnings.
- Folder structure matches BRIEF §3.
- Capabilities configured: {list}.
- StoreKit configuration file has 4 products.
- Repo at: {path}
- Screenshot of app running in simulator: {attach if AI has the ability}
- Ready for Phase 2.
```

### Phase 2 · Build Engine (1–2 weeks)

**Goal**: Implement CONCEPT §6 "On-Device Engine" + tests.

**Deliverable**:
- Engine module in `{AppName}/Engine/` with all algorithms from CONCEPT §6
- Pseudocode from §6.x translated to Swift line-by-line
- Bundled assets (CoreML models, JSON datasets, audio packs) in `Resources/BundledData/`
- Engine unit tests in `Tests/EngineTests.swift` with at least 5 known-good fixtures and assertions
- All tests pass

**Gate (show user)**:
```
PHASE 2 COMPLETE
- Engine implemented per CONCEPT §6.{1..N}.
- Bundled assets: {list with sizes}.
- Test coverage: {%} on Engine/ module.
- Performance:
  - Cold launch: {X} s
  - Engine cold inference: {X} s on iPhone 13 simulator
- Sample run output: {paste 1 input → 1 output}
- Ready for Phase 3.
```

### Phase 3 · Build Features + UI (2–3 weeks)

**Goal**: Implement every §5.x core mechanic, every UI screen, Apple Watch + Widget if CONCEPT specifies.

**Deliverable**:
- One folder per `§5.x` core mechanic in `Features/`
- SwiftUI screens for: onboarding, main app flow, settings, history / archive views per CONCEPT
- Apple Watch app (if CONCEPT §2 includes it)
- WidgetKit widget (if CONCEPT §5 includes it)
- Live Activity (if CONCEPT §5 includes it)
- App Intents / Siri shortcuts (if CONCEPT §5 includes it)
- All anti-features from CONCEPT §7 explicitly NOT built (verify by codebase grep)
- Manual playtest in simulator: full user journey works end-to-end without crashing

**Gate (show user)**:
```
PHASE 3 COMPLETE
- All §5 core mechanics implemented: {list with file paths}.
- Watch app: {built / N/A}.
- Widgets: {list / N/A}.
- Live Activities: {list / N/A}.
- Anti-features verified absent: {confirm CONCEPT §7 list each absent}.
- Manual playtest: passed for {list scenarios}.
- Ready for Phase 4.
```

### Phase 4 · Subscription & Paywall (3–5 days)

**Goal**: Implement StoreKit 2, 5 paywall placements per CONCEPT §8.4, anti-dark-pattern enforcement.

**Deliverable**:
- `Subscription/StoreKitController.swift` exposing `products`, `purchasedSubscriptions`, `purchase`, `restore`, `manageSubscriptions`
- `Subscription/EntitlementsStore.swift` with `isPro`, `isProPlus`, `isFreeTrialEligibleForPro`, `isFreeTrialEligibleForProPlus`
- 5 distinct Paywall views, one per CONCEPT §8.4 placement
- Each Paywall: 44 × 44 pt close X visible at t = 0, annual pre-selected, Restore Purchases button visible
- Free-tier feature unlock per CONCEPT §8.2 enforced at all locked surfaces
- Trial flow tested in StoreKit sandbox with 3 sandbox accounts
- Tier upgrade tested (Pro → Pro+ via subscription-group switch)
- Restore Purchases tested
- Build phase or pre-commit hook that fails build if any anti-dark-pattern from CONCEPT §8.5 is detected (countdown timer in Paywall, paywall before first action, etc.)

**Gate (show user)**:
```
PHASE 4 COMPLETE
- 4 StoreKit products configured + sandbox-tested.
- 5 paywall placements implemented.
- Trial flow tested: 7-day Pro + 14-day Pro+.
- Restore Purchases tested.
- Anti-dark-pattern build hook: green.
- Ready for Phase 5.
```

### Phase 5 · Submit (1–2 days)

**Goal**: TestFlight build → App Store Connect metadata → Submit for Review.

**Deliverable**:

5.1 **TestFlight build**
- Archive build (Release configuration) succeeds with zero warnings
- Upload to App Store Connect via Xcode Organizer
- TestFlight processing complete
- Internal test on at least 3 different iPhone models (or simulator + 1 real device if AI lacks devices)

5.2 **App Store Connect metadata**
- App icon (1024 × 1024 master + all sizes)
- Launch screen
- Screenshots for 6.7-inch (mandatory) and 6.5-inch / 5.5-inch / 12.9-inch / 11-inch where required
- Description (4000 chars max) per CONCEPT §1 + §2 marketing copy, localized to every CONCEPT §2 language
- Keywords (100 chars) per CONCEPT §3, localized
- Promotional text (170 chars), localized
- What's New (release notes)
- Privacy Nutrition Label completed honestly (default Not Collected per CONCEPT §13)
- Privacy Policy URL: `https://leexuanxuan95-dev.github.io/{appname}/privacy.html`
- EULA URL: `.../eula.html`
- Support URL: `.../support.html`
- Marketing URL: `.../`
- 4 IAP products configured + introductory offers configured per CONCEPT §8.3
- App Review Information form: contact info per CONCEPT §14 + App Review Notes from CONCEPT §13 verbatim

5.3 **GitHub Pages site**
- `index.html`, `privacy.html`, `eula.html`, `support.html` deployed at `leexuanxuan95-dev.github.io/{appname}/`
- All 4 URLs return HTTP 200

5.4 **Final pre-submit sweep**
- Run the BRIEF §5 final checklist (every line)
- Tap "Submit for Review"

**Gate (show user)**:
```
PHASE 5 COMPLETE
- TestFlight build: uploaded, processing complete.
- App Store Connect metadata: complete in {N} languages.
- Privacy Nutrition Label: completed.
- 4 IAP products: configured + sandbox-tested.
- GitHub Pages: live at {URL}.
- Submitted for Review at {timestamp}.
- Apple review SLA: 24-48 hours.
- Update PROJECT_TRACKER.md: status = "In Review".
```

---

## 3. PROJECT FOLDER LAYOUT (Phase 1 deliverable)

```
{appname}/
├── README.md
├── PLAN.md                              # Phase 0 deliverable
├── CONCEPT.md                           # copy of the vault CONCEPT.md
├── EXECUTION_BRIEF.md                   # copy of this brief (for AI to re-read mid-project)
├── {appname}.xcodeproj/
├── Products.storekit                    # StoreKit configuration for sandbox
├── {appname}/
│   ├── App/
│   │   ├── {AppName}App.swift           # @main, processes --review-mode
│   │   ├── AppRouter.swift
│   │   ├── ReviewMode.swift             # demo data preload
│   │   └── Info.plist
│   ├── Features/
│   │   ├── Onboarding/
│   │   ├── {Feature1}/                  # one folder per CONCEPT §5.x
│   │   ├── {Feature2}/
│   │   ├── Paywall/                     # 5 placements
│   │   └── Settings/
│   ├── Engine/
│   │   ├── {EngineName}.swift
│   │   └── Tests live in /Tests/
│   ├── Subscription/
│   │   ├── StoreKitController.swift
│   │   ├── EntitlementsStore.swift
│   │   └── PaywallComponents.swift
│   ├── Storage/
│   │   ├── Models.swift                 # SwiftData @Model
│   │   └── PersistenceController.swift
│   ├── Resources/
│   │   ├── Assets.xcassets              # icon, colors
│   │   ├── Localizable.xcstrings        # all CONCEPT §2 languages
│   │   ├── Fonts/                       # OFL-licensed only
│   │   └── BundledData/                 # CoreML, JSON, audio
│   ├── Watch/                           # only if CONCEPT §2 includes
│   ├── Widgets/                         # only if CONCEPT §5 includes
│   └── AppIntents/                      # only if CONCEPT §5 includes
├── Tests/
│   ├── EngineTests.swift
│   ├── StoreKitTests.swift
│   └── ReviewModeTests.swift
├── AppStoreConnect/
│   ├── description-en.md                # one per CONCEPT §2 language
│   ├── description-{locale}.md
│   ├── keywords-en.txt                  # 100-char field per CONCEPT §3
│   ├── promotional-text-en.md
│   ├── what-is-new-en.md
│   ├── review-notes.md                  # CONCEPT §13 verbatim
│   └── screenshots/
│       ├── 6.7-inch/
│       ├── 6.5-inch/
│       ├── 5.5-inch/
│       └── 12.9-inch/
└── github-pages/
    ├── index.html
    ├── privacy.html
    ├── eula.html
    └── support.html
```

---

## 4. APPLE FRAMEWORKS QUICK REFERENCE

Use these. They are all included in the $99/year Developer Program.

| Framework | What for | Cost |
|---|---|---|
| SwiftUI | All UI | $0 |
| StoreKit 2 | Subscriptions (Apple takes 30% / 15% on sales — not a fee) | $0 |
| SwiftData | Local database (iOS 17+) | $0 |
| Core Data | Local database (older) | $0 |
| HealthKit | Health data read/write | $0 |
| CoreLocation | GPS + significant location change | $0 |
| CoreMotion | Accelerometer, gyroscope, motion activity | $0 |
| Core Haptics | Custom vibration patterns | $0 |
| Vision | Image analysis (face, object, text, hand pose) | $0 |
| VisionKit | Document scanner | $0 |
| Core ML | On-device ML inference | $0 |
| Sound Analysis | Audio classification | $0 |
| AVFoundation | Audio + video capture / playback | $0 |
| AVAudioEngine | Real-time audio DSP | $0 |
| AVSpeechSynthesizer | TTS (system + Personal Voice on iOS 17+) | $0 |
| Speech | On-device speech recognition | $0 |
| Accelerate / vDSP | Hardware-accelerated DSP & math | $0 |
| Metal / MPS | GPU compute | $0 |
| WidgetKit | Home + lock-screen widgets | $0 |
| ActivityKit | Live Activities | $0 |
| WatchKit | Apple Watch companion | $0 |
| WeatherKit | Weather data (500K calls/day per dev) | $0 |
| MusicKit | Apple Music + library access | $0 |
| MapKit | Maps + reverse geocoding | $0 |
| ARKit | AR camera + face/world tracking | $0 |
| RealityKit | AR rendering | $0 |
| App Intents | Siri shortcuts + interactive widgets | $0 |
| MediaPlayer | Lock-screen Now Playing | $0 |
| Background Tasks | BGProcessingTask + BGAppRefreshTask | $0 |
| CloudKit | iCloud sync (uses user's iCloud quota; dev free under generous limits) | $0 |
| PDFKit | PDF generation | $0 |
| Swift Charts | Native charts | $0 |
| PencilKit | Drawing | $0 |
| PhotoKit | Photo library access | $0 |
| EventKit | Calendar | $0 |
| Sign in with Apple | Auth (only if needed) | $0 |
| TipKit | In-app tips (iOS 17+) | $0 |

If a CONCEPT requires something not on this list and not bundled at submission time — stop and ask the user.

---

## 5. FINAL PRE-SUBMIT CHECKLIST

Run this before tapping "Submit for Review."

### Build

- [ ] Release archive builds zero warnings.
- [ ] No third-party SDKs (`otool -L` on the binary shows only Apple frameworks).
- [ ] No hardcoded URLs except Apple system services + your own GitHub Pages URLs.

### App Store Connect

- [ ] App name, subtitle, bundle ID, categories, age rating per CONCEPT §2.
- [ ] Privacy Nutrition Label honest (default Not Collected).
- [ ] Description, keywords, promo text in every CONCEPT §2 language.
- [ ] Screenshots for required device sizes.
- [ ] App icon for every required size.
- [ ] 4 IAP products configured + sandbox-tested + Restore tested.
- [ ] App Review Notes = CONCEPT §13 verbatim.
- [ ] Contact info per CONCEPT §14.

### URLs

- [ ] Privacy Policy URL returns HTTP 200.
- [ ] EULA URL returns HTTP 200 (or use Apple's standard EULA).
- [ ] Support URL returns HTTP 200.
- [ ] Marketing URL returns HTTP 200.

### Code

- [ ] `--review-mode` launch argument loads demo data exactly as App Review Notes describe.
- [ ] All `NSXxxUsageDescription` strings in Info.plist match CONCEPT §13 verbatim.
- [ ] Background modes declared only for what's used.
- [ ] Encryption declaration `ITSAppUsesNonExemptEncryption = NO`.

### TestFlight

- [ ] Internal tester (you) ran the full user journey: install → onboard → use → trial → upgrade → restore.
- [ ] No crashes in TestFlight crash reports.

When all boxes ✓: tap Submit. Apple reviews in 24–48 h.

---

## 6. KNOWN APP REVIEW PITFALLS (Avoid these)

| Pitfall | How to avoid |
|---|---|
| Paywall on first launch | Show app value first; paywall after first user action (per CONCEPT §8.4) |
| Account-required | Don't add Sign in unless CONCEPT explicitly requires |
| Permission requested but unused | Defer permission requests to the moment the feature is invoked |
| Background mode declared but unused | Declare only modes you actually use |
| Medical / financial / predictive claim | Permanent disclaimers per CONCEPT §13; never use words "diagnose, treat, cure, predict, guarantee" |
| Watermark on free tier | Per CONCEPT §8.5, free tier should be genuinely usable |
| Countdown timer on paywall | Forbidden unless CONCEPT explicitly allows seasonal pricing window |
| Closed X button hidden | Always 44 × 44 pt visible at t = 0 |
| Spirituality predictive language | Per CONCEPT §13, frame as "for entertainment / reflection" |
| Kids-app SDK violation | Kids apps (4+ rating) allow zero third-party SDKs |
| LLM "AI" claim that's actually rule-based | Be precise about what the app does |

---

## 7. POST-LAUNCH (After Apple approves)

- Day 1: Watch crash reports.
- Week 1: Patch any P0 bug → 1.0.1.
- Month 1: Track install → trial → paid funnel against CONCEPT §8.6.
- Quarterly: Refresh ASO based on Apple Search Ads data; ship new feature pack.
- Annually: Refresh screenshots, marketing site, localize one new language.

Update `PROJECT_TRACKER.md` after each milestone.

---

## 8. WHEN STUCK (For the AI)

If the CONCEPT.md is ambiguous or you cannot proceed, default to:

1. **Privacy** — when in doubt, don't collect, don't upload, don't track.
2. **Apple system frameworks** — when choosing between Apple and third-party, choose Apple.
3. **Subscription-only** — never add a one-time IAP or lifetime purchase.
4. **Simpler design** — focus over feature breadth.
5. **Stop and ask the user** — for anything affecting pricing, permissions, App Review framing, or the §1 non-negotiables.

---

## 9. DEVELOPER CONSTANTS (Use everywhere)

| Field | Value |
|---|---|
| Developer name | Zhang Jiahao |
| Email | jasperabundant@gmail.com |
| Phone | +60 177023664 |
| Bundle ID prefix | `com.atrium.` |
| iCloud container prefix | `iCloud.com.atrium.` |
| App Group prefix | `group.com.atrium.` |
| GitHub Pages prefix | `https://leexuanxuan95-dev.github.io/` |
| Default minimum iOS | 17.0 (override to 16.0 only if CONCEPT §9 explicitly says) |
| Swift version | 5.10+ |
| SwiftUI version | 6 |
| Strict Concurrency | COMPLETE |

---

## 10. ACKNOWLEDGEMENT (AI must output before starting)

After reading this brief and the CONCEPT.md, output this exact block to the user:

```
Read EXECUTION_BRIEF v2 and {NN_NAME}/CONCEPT.md.

I commit to:
1. Pure iOS native — no backend, no servers, no third-party SDKs, no paid APIs.
2. $0 ongoing cost — only the user's $99/year Apple Developer Program.
3. 6-phase workflow — Phase 0 plan → Phase 1 scaffold → Phase 2 engine → Phase 3 features → Phase 4 paywall → Phase 5 submit.
4. Stop after every phase and show the gate output. Wait for "go" before continuing.
5. App Review Notes = CONCEPT §13 verbatim. --review-mode launch argument as described.
6. Subscription-only: 4 product IDs (com.atrium.{appname}.{pro|proplus}.{monthly|annual}). No lifetime, no consumables, no ads.
7. All anti-features from CONCEPT §7 explicitly absent in the codebase.

Open questions before Phase 0 (or "none"):
{list}

Ready to start Phase 0 on your "go".
```

Then wait. When the user says "go," produce the Phase 0 deliverable, output the Phase 0 gate, and wait again.

---

## END OF BRIEF

Now pick a CONCEPT.md and start.
