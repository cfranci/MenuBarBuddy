# MenuBarBuddy

## cf-flow

This repo follows CF's cf-flow (`/Users/cf/Projects/cf-flow`): `WORKFLOW.md`, `TESTING-METHODOLOGY.md`, `CREATE-PROJECT.md`.

- Tier: MVP. Branches go through `dev`; `testing` is skipped. Never push or merge until CF chooses `dev` or `main`.
- Requirements: `REQUIREMENTS.md` (REQ-### one line each). Test plan: `TEST-PLAN.md`. Open questions: `NEEDS-CF.md`.
- Every test carries its token (`flow trace --token REQ-###`) as a comment above it. Run `swift test`.
- Standing rule (REQ-007): non-production app/account icons get a visible DEV or TEST border frame. Unframed icon = production.
- No backend: the Swagger/OpenAPI pattern does not apply to this native app.

## Code layout

`AppDelegate.swift` holds the class, stored properties, launch and terminate. The rest of the delegate lives in same-class extensions: `AppDelegate+Lifecycle`, `+System`, `+Icons`, `+Appearance`, `+UI`, `+Layout`, `+CoverPanel`, `+Collapse`, `+Hosting`, `+Settings`. They need no imports from each other (the audit scanner lists them as orphans; they are not). Members are internal, not private, so the extensions can share state.
- CI: `.github/workflows/ci.yml` runs `swift build` and `swift test` (not yet pushed or run on GitHub).
