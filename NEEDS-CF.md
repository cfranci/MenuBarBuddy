# Needs CF

1. **Repo name / tier.** cf-flow MVP repos end in `-mvp`. Rename (1) to `MenuBarBuddy-mvp`, or (2) keep the name and record the exception?
2. **Confirm DEV/TEST frame style (REQ-007).** Implemented: thick rounded border + bottom label pill, orange "DEV" / magenta "TEST", applied to `NSApp.applicationIconImage` for non-production (debug builds = DEV, or `MBB_ENV` / Info.plist `MBBEnvironment`). The repo has no icon asset, so a placeholder tile+dot is framed. Not applied to the menu bar dot or to external account icons (Stripe/Cloudflare/etc). OK as is, or change style/scope?
3. **Branches.** Create `dev` from `main` and push? Origin has only `main` at 48ab63e and does not hold the WIP snapshot. (1) dev from main, (2) dev from this branch, (3) CF decides later.
4. **Manual regression pass for the AppDelegate split.** Round 2 split `AppDelegate.swift` into 11 extension files (build and tests green, behavior unverified at runtime). Needs a real run: collapse/expand, settings window, hotkey. Round 4 did NOT launch the app (your installed copy is running; a second instance would touch the live menu bar). Instead `scripts/verify-appdelegate-split.py` proves no original line was lost (REQ-015).
5. **Post the drafted GitHub issue.** Draft at `/tmp/MenuBarBuddy-cf-flow-issue.md`. Nothing posted.
6. **Dirty main checkout.** `AppDelegate.swift` has an uncommitted change in `/Users/cf/Projects/MenuBarBuddy`. Left untouched; decide whether to keep it.
7. **CI workflow.** `.github/workflows/ci.yml` (macos-15, `swift build` + `swift test`) is committed but unpushed and never run on GitHub. Confirm the runner image and that Actions minutes are OK when you push.
