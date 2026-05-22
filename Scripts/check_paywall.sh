#!/bin/bash
# Anti-dark-pattern build hook.
# Fails the build if any of these patterns appear in the codebase. Mirrors the
# CONCEPT §11 anti-feature list and the BRIEF §6 review pitfalls.
#
# Wired as a Run Script Build Phase on the Brevity target (see project.yml).
# Runs on every build.

set -euo pipefail

SRC_ROOT="${SRCROOT:-.}"
EXIT_CODE=0

# Where the build script is executed from depends on Xcode vs xcodebuild — the
# `SRCROOT` env var is always set by Xcode, but when running locally we want a
# sensible fallback.
cd "$SRC_ROOT"

# -- Helper -------------------------------------------------------------------
fail() {
  echo "error: anti-dark-pattern violation — $1" >&2
  EXIT_CODE=1
}

# -- 1. Forbidden third-party SDKs -------------------------------------------
# These names should NEVER appear in source code. Even a string match is
# enough to flag a smuggled SDK.
TRACKERS_PATTERN='(Mixpanel|Amplitude|Sentry|Firebase|FBSDK|GoogleAnalytics|Adjust|Crashlytics|RevenueCat|Adapty)'
if grep -rnE "$TRACKERS_PATTERN" Brevity BrevityWidget 2>/dev/null | grep -qvE '\.(md|txt):'; then
  fail "third-party tracking / analytics / billing SDK detected"
  grep -rnE "$TRACKERS_PATTERN" Brevity BrevityWidget | grep -vE '\.(md|txt):' >&2
fi

# -- 2. Countdown timer / artificial-urgency strings inside the paywall ------
if grep -rnE '(Countdown|CountdownTimer|TimerInterval|expires in)' Brevity/Features/Paywall 2>/dev/null; then
  fail "Paywall must not contain a countdown timer or artificial-urgency copy"
fi

# -- 3. Lifetime / non-consumable IAPs in source -----------------------------
# Looks for IAP-specific identifiers / API surface, not the English word
# "lifetime" in a code comment (which is fine).
if grep -rnE '(NonConsumable|kSecAttrApplicationCategory|"lifetime"|productType.*nonConsumable)' Brevity BrevityWidget 2>/dev/null \
   | grep -qvE '\.(md|txt):'; then
  fail "Subscription-only revenue: no lifetime / non-consumable IAPs allowed"
fi
# Also scan StoreKit configuration for forbidden product types.
if [[ -f Products.storekit ]] && grep -qE '"type"[[:space:]]*:[[:space:]]*"(NonConsumable|Consumable)"' Products.storekit; then
  fail "Products.storekit declares a non-subscription product type"
fi

# -- 4. print() of mail body content (PII leak) ------------------------------
if grep -rnE 'print\([^)]*\b(body|plainBody|htmlBody|messageBody)\b' Brevity BrevityWidget 2>/dev/null; then
  fail "print() of mail body content detected — would leak PII into syslog"
fi

# -- 5. Non-Apple, non-GitHub-Pages, non-mail-provider URLs ------------------
ALLOWED_HOST_PATTERN='(apple\.com|googleapis\.com|google\.com/o/|leexuanxuan95-dev\.github\.io|outlook\.office|mail\.me\.com|smtp\.|imap\.|yahoo|brevity\.atrium\.app|w3\.org)'
DISALLOWED_URLS=$(grep -rnE 'URL\(string: "https?://[^"]+"\)' Brevity BrevityWidget 2>/dev/null \
   | grep -v "/Tests/" \
   | grep -vE "$ALLOWED_HOST_PATTERN" || true)
if [[ -n "$DISALLOWED_URLS" ]]; then
  fail "hardcoded URL to non-allowlist host detected"
  echo "$DISALLOWED_URLS" >&2
fi

# -- 6. Paywall close X is visible at t=0 ------------------------------------
# Heuristic: PaywallView must reference xmark inside .cancellationAction.
# If the close button is removed or hidden, this guard fires.
if ! grep -q 'cancellationAction' Brevity/Features/Paywall/PaywallView.swift 2>/dev/null; then
  fail "PaywallView is missing a .cancellationAction close button"
fi
if ! grep -q 'xmark' Brevity/Features/Paywall/PaywallView.swift 2>/dev/null; then
  fail "PaywallView is missing the xmark close glyph"
fi
if ! grep -qE 'frame\(width: 44, height: 44' Brevity/Features/Paywall/PaywallView.swift 2>/dev/null; then
  fail "PaywallView close button is not 44×44 pt (Apple tap-target minimum)"
fi

# -- 7. Restore Purchases button must be present -----------------------------
if ! grep -q 'Restore Purchases' Brevity/Features/Paywall/PaywallView.swift 2>/dev/null; then
  fail "PaywallView must expose a 'Restore Purchases' button (App Store policy)"
fi

if [[ $EXIT_CODE -ne 0 ]]; then
  echo "" >&2
  echo "❌  Anti-dark-pattern check failed." >&2
  echo "    Fix the violations above and rebuild." >&2
  exit 1
fi

echo "✓ Anti-dark-pattern check passed"
exit 0
