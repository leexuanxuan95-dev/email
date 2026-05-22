# Brevity

Multi-account iOS email client with on-device AI summarization.
Subscription only. Zero backend. Apple frameworks only.

See [PLAN.md](PLAN.md) for the Phase 0 build plan and
[CONCEPT.md](CONCEPT.md) for the original product brief.

## Build

```sh
xcodegen generate          # regenerates Brevity.xcodeproj from project.yml
xcodebuild -scheme Brevity -destination 'generic/platform=iOS Simulator' build
```

Open `Brevity.xcodeproj` in Xcode 26.5+ to run on a simulator or device.

## Review mode

Pass `--review-mode` as a launch argument to load the deterministic demo
account that App Review uses (12 emails covering all 7 categories, 2 tracker
pixel mails, 1 ICS invite, 1 oversized HTML mail). The argument is the only
way to enter review mode — no user-facing setting can trigger it.

```sh
xcrun simctl launch booted com.atrium.brevity --review-mode
```

## Layout

```
Brevity/
├── App/             # @main, AppRouter, RootView, ReviewMode, Info.plist
├── Engine/          # IMAP, SMTP, RFC 5322, OAuth, AI, tracking shield, BG
├── Features/        # one folder per CONCEPT §5 mechanic
├── Subscription/    # StoreKit 2, entitlements, paywall components
├── Storage/         # SwiftData, App Group, body store
├── Resources/       # Assets.xcassets, BundledData, Fonts
└── Widgets/         # WidgetKit
```

See [EXECUTION_BRIEF.md §3](EXECUTION_BRIEF.md) for the canonical layout.
