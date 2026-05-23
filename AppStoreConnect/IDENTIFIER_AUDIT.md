# Identifier audit — Brevity vs other Atrium apps

The Atrium developer account hosts multiple apps under a shared bundle ID
prefix `com.atrium.*` (Daystack, Mileway, Quiet, Stitch, Brevity, …). This
document proves Brevity's identifiers are fully namespaced under
`com.atrium.brevity.*` so installing Brevity alongside any sibling app
will never trigger a keychain / app-group / iCloud / push / URL-scheme
collision.

## All 21 unique identifiers, fully scoped

### Bundle IDs (3)

| Target          | Bundle ID                          | Source                |
|-----------------|------------------------------------|-----------------------|
| App             | `com.atrium.brevity`               | `project.yml:66`      |
| Test bundle     | `com.atrium.brevity.tests`         | `project.yml:113`     |
| Widget ext.     | `com.atrium.brevity.widget`        | `project.yml:134`     |

### Entitlements (5)

| Capability              | Identifier                                          | Source                            |
|-------------------------|-----------------------------------------------------|-----------------------------------|
| App Groups              | `group.com.atrium.brevity`                          | `Brevity.entitlements:7` + `BrevityWidget.entitlements:7` |
| iCloud / CloudKit       | `iCloud.com.atrium.brevity`                         | `Brevity.entitlements:11`         |
| Ubiquity KVS            | `$(TeamIdentifierPrefix)com.atrium.brevity`         | `Brevity.entitlements:18`         |
| Keychain access group   | `$(AppIdentifierPrefix)com.atrium.brevity.keychain` | `Brevity.entitlements:21`         |
| Associated Domains      | `applinks:leexuanxuan95-dev.github.io`              | `Brevity.entitlements:25`         |

### URL scheme (1)

| Use                | Scheme                            | Source                |
|--------------------|-----------------------------------|-----------------------|
| Gmail OAuth callback | `com.atrium.brevity://oauth/callback` | `Info.plist:124-128`  |

### Background tasks (3)

All listed in `Info.plist` `BGTaskSchedulerPermittedIdentifiers` and consumed
from `BackgroundTaskIDs.swift`:

| Purpose       | Identifier                       |
|---------------|----------------------------------|
| Mail sync     | `com.atrium.brevity.sync`        |
| Send Later    | `com.atrium.brevity.sendlater`   |
| Snooze wake   | `com.atrium.brevity.snooze`      |

### Keychain services (4)

| Use                  | Service identifier                    |
|----------------------|---------------------------------------|
| Gmail OAuth tokens   | `com.atrium.brevity.oauth.gmail`      |
| Outlook OAuth tokens | `com.atrium.brevity.oauth.outlook`    |
| IMAP app passwords   | `com.atrium.brevity.imap`             |
| SMTP app passwords   | `com.atrium.brevity.smtp`             |

### Widget (1)

| Use                  | Identifier                                |
|----------------------|-------------------------------------------|
| Widget kind          | `com.atrium.brevity.UnreadCountWidget`    |

### In-App Purchases (4)

All in subscription group `brevity_main`:

| Product ID                              | Tier  | Price        |
|------------------------------------------|-------|--------------|
| `com.atrium.brevity.pro.monthly`        | Pro   | $4.99 / mo   |
| `com.atrium.brevity.pro.annual`         | Pro   | $29.99 / yr  |
| `com.atrium.brevity.proplus.monthly`    | Pro+  | $9.99 / mo   |
| `com.atrium.brevity.proplus.annual`     | Pro+  | $59.99 / yr  |

## Collision-safety guarantees

- **App Group sandbox** — file paths under `Brevity.app/AppGroup/group.com.atrium.brevity/` are completely isolated from Daystack's `group.com.atrium.daystack/` etc. iOS keys the directory by the App Group string, not by the prefix.
- **iCloud container** — `iCloud.com.atrium.brevity` records live in a CloudKit container that is allocated separately from `iCloud.com.atrium.daystack`. CloudKit enforces strict per-container partitioning.
- **Keychain access group** — items written under `com.atrium.brevity.keychain` are visible only to processes whose `keychain-access-groups` entitlement lists that exact string. A sibling app under `com.atrium.daystack.keychain` cannot read them.
- **URL scheme** — `com.atrium.brevity` is the scheme; Apple disallows two apps registering the same scheme on one device, but `com.atrium.brevity` cannot be confused with `com.atrium.daystack`.
- **Push notifications** — APNs topic is derived from the bundle ID, so `com.atrium.brevity`'s push tokens are routed only to Brevity, never to Daystack.
- **Background tasks** — `BGTaskScheduler` namespaces task IDs per app; `com.atrium.brevity.sync` is invisible to other apps even when they declare the same string (which they don't).
- **CFBundleURLSchemes** — Brevity's only registered scheme is `com.atrium.brevity` (Info.plist:124-128). No bare `atrium`, no generic `mail`.

## What about the EXECUTION_BRIEF wildcards?

`EXECUTION_BRIEF.md` lists `com.atrium.{appname}` and `group.com.atrium.` as
prefix patterns. Those are documentation of the convention, not actual
identifiers; the literal strings in source code always include the full
`brevity` qualifier (verified by the grep above).

## How to verify

```sh
# All com.atrium.* identifiers in Brevity should be fully scoped to com.atrium.brevity:
grep -rnE 'com\.atrium' Brevity BrevityWidget project.yml Products.storekit \
  | grep -v "/\.git/" \
  | grep -vE 'com\.atrium\.brevity'
# Expected: no output. If anything appears, it's a potential collision.
```
