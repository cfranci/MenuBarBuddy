# Needs CF

1. **Repo name / tier.** cf-flow MVP repos end in `-mvp`. Rename (1) to `MenuBarBuddy-mvp`, or (2) keep the name and record the exception?
2. **DEV/TEST icon frame (REQ-007).** Does MenuBarBuddy ship non-production builds or accounts with icons (Developer ID vs dev cert builds, site/Stripe/Cloudflare accounts)? (1) Yes, build a framed-icon variant for debug builds, (2) Not yet, keep REQ-007 manual.
3. **Branches.** Create `dev` from `main` and push? Origin has only `main` at 48ab63e and does not hold the WIP snapshot. (1) dev from main, (2) dev from this branch, (3) CF decides later.
4. **Round 2 refactor.** Split `AppDelegate.swift` (1711 lines, about 80% of source)? Large and risky; needs CF go and a manual menu bar regression pass.
5. **Post the drafted GitHub issue.** Draft at `/tmp/MenuBarBuddy-cf-flow-issue.md`. Nothing posted.
6. **Dirty main checkout.** `AppDelegate.swift` has an uncommitted change in `/Users/cf/Projects/MenuBarBuddy`. Left untouched; decide whether to keep it.
