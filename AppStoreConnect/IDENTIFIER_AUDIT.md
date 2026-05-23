# Identifier audit — Brevity vs other Atrium apps

The Atrium developer account hosts multiple apps under a shared bundle ID
prefix `com.atrium.*` (Daystack, Mileway, Quiet, Stitch, Brevity, …). This
document proves Brevity's identifiers are fully namespaced under
`app.brevity.*` so installing Brevity alongside any sibling app
will never trigger a keychain / app-group / iCloud / push / URL-scheme
collision.

## All 21 unique identifiers, fully scoped

### Bundle IDs (3)

| Target          | Bundle ID                          | Source                |
|-----------------|------------------------------------|-----------------------|
| App             | `app.brevity`               | `project.yml:66`      |
| Test bundle     | `app.brevity.tests`         | `project.yml:113`     |
| Widget ext.     | `app.brevity.widget`        | `project.yml:134`     |

### Entitlements (5)

| Capability              | Identifier                                          | Source                            |
|-------------------------|-----------------------------------------------------|-----------------------------------|
| App Groups              | `group.app.brevity`                          | `Brevity.entitlements:7` + `BrevityWidget.entitlements:7` |
| iCloud / CloudKit       | `iCloud.app.brevity`                         | `Brevity.entitlements:11`         |
| Ubiquity KVS            | `$(TeamIdentifierPrefix)app.brevity`         | `Brevity.entitlements:18`         |
| Keychain access group   | `$(AppIdentifierPrefix)app.brevity.keychain` | `Brevity.entitlements:21`         |
| Associated Domains      | `applinks:leexuanxuan95-dev.github.io`              | `Brevity.entitlements:25`         |

### URL scheme (1)

| Use                | Scheme                            | Source                |
|--------------------|-----------------------------------|-----------------------|
| Gmail OAuth callback | `app.brevity://oauth/callback` | `Info.plist:124-128`  |

### Background tasks (3)

All listed in `Info.plist` `BGTaskSchedulerPermittedIdentifiers` and consumed
from `BackgroundTaskIDs.swift`:

| Purpose       | Identifier                       |
|---------------|----------------------------------|
| Mail sync     | `app.brevity.sync`        |
| Send Later    | `app.brevity.sendlater`   |
| Snooze wake   | `app.brevity.snooze`      |

### Keychain services (4)

| Use                  | Service identifier                    |
|----------------------|---------------------------------------|
| Gmail OAuth tokens   | `app.brevity.oauth.gmail`      |
| Outlook OAuth tokens | `app.brevity.oauth.outlook`    |
| IMAP app passwords   | `app.brevity.imap`             |
| SMTP app passwords   | `app.brevity.smtp`             |

### Widget (1)

| Use                  | Identifier                                |
|----------------------|-------------------------------------------|
| Widget kind          | `app.brevity.UnreadCountWidget`    |

### In-App Purchases (4)

All in subscription group `brevity_main`:

| Product ID                              | Tier  | Price        |
|------------------------------------------|-------|--------------|
| `app.brevity.pro.monthly`        | Pro   | $4.99 / mo   |
| `app.brevity.pro.annual`         | Pro   | $29.99 / yr  |
| `app.brevity.proplus.monthly`    | Pro+  | $9.99 / mo   |
| `app.brevity.proplus.annual`     | Pro+  | $59.99 / yr  |

## Collision-safety guarantees

- **App Group sandbox** — file paths under `Brevity.app/AppGroup/group.app.brevity/` are completely isolated from Daystack's `group.com.atrium.daystack/` etc. iOS keys the directory by the App Group string, not by the prefix.
- **iCloud container** — `iCloud.app.brevity` records live in a CloudKit container that is allocated separately from `iCloud.com.atrium.daystack`. CloudKit enforces strict per-container partitioning.
- **Keychain access group** — items written under `app.brevity.keychain` are visible only to processes whose `keychain-access-groups` entitlement lists that exact string. A sibling app under `com.atrium.daystack.keychain` cannot read them.
- **URL scheme** — `app.brevity` is the scheme; Apple disallows two apps registering the same scheme on one device, but `app.brevity` cannot be confused with `com.atrium.daystack`.
- **Push notifications** — APNs topic is derived from the bundle ID, so `app.brevity`'s push tokens are routed only to Brevity, never to Daystack.
- **Background tasks** — `BGTaskScheduler` namespaces task IDs per app; `app.brevity.sync` is invisible to other apps even when they declare the same string (which they don't).
- **CFBundleURLSchemes** — Brevity's only registered scheme is `app.brevity` (Info.plist:124-128). No bare `atrium`, no generic `mail`.

## What about the EXECUTION_BRIEF wildcards?

`EXECUTION_BRIEF.md` lists `com.atrium.{appname}` and `group.com.atrium.` as
prefix patterns. Those are documentation of the convention, not actual
identifiers; the literal strings in source code always include the full
`brevity` qualifier (verified by the grep above).

## How to verify

```sh
# All com.atrium.* identifiers in Brevity should be fully scoped to app.brevity:
grep -rnE 'com\.atrium' Brevity BrevityWidget project.yml Products.storekit \
  | grep -v "/\.git/" \
  | grep -vE 'com\.atrium\.brevity'
# Expected: no output. If anything appears, it's a potential collision.
```
