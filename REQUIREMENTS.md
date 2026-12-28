# REQUIREMENTS — MenuBarBuddy

- **Question 1 — MVP?** yes (existing repo, formalized as MVP-style; Step 0 = refactor path). Repo name does not end in `-mvp`: see Open questions.
- **Tier:** MVP / prototype
- **Project type:** Mac app
- **Branch rule:** MVP = through `dev`, skip `testing`, then CF chooses `dev` or `main`. Nothing is pushed until CF chooses.
- **Goal:** Menu bar organizer that collapses/hides status items behind a toggle, with settings that survive bundle-ID rotation.
- **YouTrack prefix:** CBAR
- **Platforms:** macOS 14+
- **Stack:** Swift 5.9 / AppKit + SwiftUI, SwiftPM, ObjC shim (ExceptionShield), HotKey
- **Repos:** MenuBarBuddy (single repo)

## Account manifest

Names only. No secrets.

| Service | Account / org / project | Notes |
|---|---|---|
| GitHub | cfranci/MenuBarBuddy | |
| Domain / Cloudflare | TBD | Product site, CBAR-9 |
| Database | none | |
| Hosting | TBD | Cloudflare Pages planned |
| Email | TBD | |
| Payments | TBD | See docs/LICENSING-PAYMENTS.md |
| Auth | none | |
| Analytics | none | |

## Roles

- User: installs the app, picks emoji/separators, collapses and expands menu bar groups.

## Use cases

### UC-1 Collapse and expand menu bar items
- **Actor:** User
- **Flow:** Click the toggle item; items in the group hide or show.
- **Edge cases:** Status item length above the system cap (macOS 26 throws NSException); handled by ExceptionShield.

### UC-2 Keep settings across bundle-ID changes
- **Actor:** App (self-repair)
- **Flow:** App bumps its bundle ID (`.vN` to `.vN+1`) and copies prior settings forward.
- **Edge cases:** First install with no prior domain; user already has a value.

## Non-goals

- Backend API or OpenAPI contract (native app, no server).
- Enterprise tier, `testing` branch.

## Integrations

- HotKey (Swift package) for global shortcuts.

## OpenAPI contract

- Stub: none (native Mac app, no backend).
- Endpoints: none

## Acceptance criteria

One line each (the check hashes the line). Never reuse or renumber an ID; mark `[removed]` or `[superseded:REQ-###]` instead of deleting.

- REQ-001 [active] Given no saved settings When SettingsStore initializes Then selectedEmoji is "📁", startEmoji is "☰" and pushMultiplier is 1
- REQ-002 [active] Given a saved pushMultiplier below 1 When SettingsStore initializes Then pushMultiplier is clamped to 1
- REQ-003 [active] Given saved settings When a setting is changed Then the new value is persisted and a new SettingsStore reads it back
- REQ-004 [active] Given a bundle ID ending in .vN When the next ID is requested Then it ends in .v(N+1) with the same prefix
- REQ-005 [active] Given a bundle ID with no .vN suffix When the next ID is requested Then it ends in .v5
- REQ-006 [active] Given a bundle ID of .vN with N above 3 When previous bundle IDs are listed Then they run from v(N-1) down to v3 and end with com.menubarbuddy.app
- REQ-007 [active] Given any non-production build of the app or an account icon When the icon is rendered or published Then a visible DEV or TEST border frame is overlaid on it, and an unframed icon means production
- REQ-008 [active] Given the package When swift test runs Then the MenuBarBuddyTests target builds and passes
- REQ-009 [active] Given the three DotSpeed options When their multipliers are read Then slow is 0.5, normal is 1.0 and fast is 2.0
- REQ-010 [active] Given the default collapse groups When they are listed Then there are three, named Purple, Green and Red in that order
- REQ-011 [active] Given a #RRGGBB or RRGGBB hex string When an NSColor is built from it Then its components match, and a malformed string yields nil
- REQ-012 [active] Given any saved DotStyle, DotMotion or DotSpeed raw value When it is decoded Then it round-trips to the same case and has a non-empty title
- REQ-013 [active] Given a DEV or TEST framed icon When its size is read Then it equals the base icon size and it is a different image from the base
- REQ-014 [active] Given legacy settings migration has already run When SettingsStore initializes with migration enabled Then no legacy value overwrites the current defaults and the migrated flag stays set
- REQ-015 [active] Given the AppDelegate split When the original pre-split source is compared with the split files Then no original line is missing
- REQ-016 [active] Given a color When the menu bar dot image is drawn Then it is an 18pt non-template image with the color at its center and transparent corners
- REQ-017 [active] Given a color When the separator images are drawn Then the single separator is 6pt wide, the double separator is 10pt wide, both 18pt tall and non-template

## Open questions

Each unanswered item is a `Needs CF` YouTrack task. Do not guess. See `NEEDS-CF.md`.

- [ ] Rename repo to `-mvp` or keep name? → NEEDS-CF.md Q1
- [ ] Does MenuBarBuddy ship non-production builds that need a DEV/TEST icon frame (REQ-007)? → Q2
