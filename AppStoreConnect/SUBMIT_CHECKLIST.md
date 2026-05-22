# Brevity 1.0.0 (1) — Pre-Submit Checklist

Run through this checklist before tapping "Submit for Review" in App Store
Connect. Each item references the source of truth.

## Build

- [ ] Release archive succeeds with zero warnings.
      `xcodebuild -project Brevity.xcodeproj -scheme Brevity -configuration Release archive -archivePath build/Brevity.xcarchive`
- [ ] Binary links only Apple frameworks.
      `otool -L build/Brevity.xcarchive/Products/Applications/Brevity.app/Brevity`
- [ ] Anti-dark-pattern build hook returns green.
      `SRCROOT="$(pwd)" Scripts/check_paywall.sh`
- [ ] Widget extension is embedded.
      `find build/Brevity.xcarchive/Products/Applications/Brevity.app -name '*.appex'`

## Capabilities + Info.plist

- [ ] App Groups: `group.com.atrium.brevity` listed in entitlements (app + widget).
- [ ] iCloud / CloudKit: `iCloud.com.atrium.brevity` listed.
- [ ] Background Modes: `fetch`, `processing`, `remote-notification`.
- [ ] BGTaskScheduler IDs declared in `BGTaskSchedulerPermittedIdentifiers`:
      `com.atrium.brevity.sync`, `.sendlater`, `.snooze`.
- [ ] Push: APNs `aps-environment = development` for TestFlight; switch to
      `production` in Release entitlements before App Store push (NOT enabled
      by default in Phase 5 — TestFlight first).
- [ ] All 6 NSXxxUsageDescription strings present in Info.plist and match the
      app-side wording verbatim.
- [ ] `ITSAppUsesNonExemptEncryption = NO`.
- [ ] Associated Domains: `applinks:leexuanxuan95-dev.github.io`.

## In-App Purchases (App Store Connect)

Create these 4 subscriptions in one subscription group `brevity_main` before
upload completes:

- [ ] `com.atrium.brevity.pro.monthly`     — $4.99/mo · 1-week intro free trial (Pay as you go)
- [ ] `com.atrium.brevity.pro.annual`      — $29.99/yr · 1-week intro free trial
- [ ] `com.atrium.brevity.proplus.monthly` — $9.99/mo · 2-week intro free trial · Family Shareable
- [ ] `com.atrium.brevity.proplus.annual`  — $59.99/yr · 2-week intro free trial · Family Shareable

Pricing reference: `Products.storekit`. The bundled config file is what the
StoreKit sandbox uses; the App Store Connect record is the source of truth
once submitted.

## Metadata (en-US)

- [ ] App name: **Brevity**
- [ ] Subtitle (30 chars): **Three-sentence email**
- [ ] Promotional text (170 chars): paste from `AppStoreConnect/promotional-text-en.md`
- [ ] Description (4000 chars): paste from `AppStoreConnect/description-en.md`
- [ ] Keywords (100 chars): paste from `AppStoreConnect/keywords-en.txt`
- [ ] What's New: paste from `AppStoreConnect/what-is-new-en.md`
- [ ] Privacy Policy URL: `https://leexuanxuan95-dev.github.io/brevity/privacy.html`
- [ ] Terms of Use URL (EULA): `https://leexuanxuan95-dev.github.io/brevity/eula.html`
- [ ] Support URL: `https://leexuanxuan95-dev.github.io/brevity/support.html`
- [ ] Marketing URL: `https://leexuanxuan95-dev.github.io/brevity/`
- [ ] App Review Notes: paste verbatim from `AppStoreConnect/review-notes.md`
- [ ] App Review Demo Account: `--review-mode` launch arg (described in notes)
- [ ] Contact: Zhang Jiahao · jasperabundant@gmail.com · +60 17 7023664
- [ ] Categories: Productivity (primary), Business (secondary)
- [ ] Age rating: 4+
- [ ] App Privacy: every category **Data Not Collected**

## Screenshots

Required device size:
- [ ] **6.7-inch iPhone** (1290 × 2796) — capture in `AppStoreConnect/screenshots/6.7-inch/`

Recommended:
- [ ] 6.5-inch iPhone (1284 × 2778) — auto-scaled from 6.7-inch if not provided
- [ ] 12.9-inch iPad (2048 × 2732)

Screens to capture (5–10 total):
1. Onboarding hero
2. Unified inbox with category chips + tracker counters visible
3. Message view with AI summary expanded + tracker banner
4. Compose with AI reply suggestions
5. Snooze quick-pick sheet
6. Settings → Tracker shield
7. Paywall (settings entry, annual selected, close X visible)

Use `xcrun simctl io booted screenshot path.png` while running with
`--review-mode` and the iPhone 17 Pro Max simulator (closest to 6.7").

## GitHub Pages

Deploy `github-pages/` to the GitHub Pages site:

```
cd github-pages
git init && git add . && git commit -m "Brevity 1.0 site"
git branch -M gh-pages
git remote add origin git@github.com:leexuanxuan95-dev/brevity.git
git push -u origin gh-pages --force
```

Verify all four URLs return HTTP 200:

```
for path in "" privacy.html eula.html support.html; do
  echo "$path → $(curl -sI https://leexuanxuan95-dev.github.io/brevity/$path | head -1)"
done
```

## TestFlight

- [ ] Archive uploads cleanly (Xcode Organizer → Distribute → App Store Connect).
- [ ] Build appears in TestFlight, processing completes (5–15 min).
- [ ] Internal tester (you) installs from TestFlight on one real iPhone.
- [ ] Run the demo journey: onboarding → add Gmail account → read mail →
      AI summary → AI reply → snooze → send later → settings → restore.

## Sandbox subscription tests

In Settings → App Store on the test device, sign in with a sandbox tester
account. Then:

- [ ] Tap any locked feature → paywall opens.
- [ ] Annual is pre-selected. Close X is visible top-leading at t=0 (44×44 pt).
- [ ] Restore Purchases button visible at bottom.
- [ ] Purchase Pro monthly trial → tier becomes Pro immediately. Inbox AI
      surfaces unlock.
- [ ] Upgrade to Pro+ via in-group switch → tier becomes Pro+.
- [ ] Cancel via Settings → Subscriptions; tier reverts at period end.
- [ ] Restore on a second sandbox device → tier returns.

## After approval

- [ ] Update `PROJECT_TRACKER.md` status to "Live".
- [ ] Watch crash reports day 1.
- [ ] Patch any P0 bug to 1.0.1 within the first week.
