# Test plan CBAR (cf-flow MVP round 1)

Tier: MVP. One line per REQ. Tokens from `flow trace --token`.

- REQ-001#89fb | defaults | unit | `SettingsStoreTests::testDefaultsOnFirstLaunch`
- REQ-002#289b | multiplier clamp | unit | `SettingsStoreTests::testPushMultiplierBelowOneIsClamped`
- REQ-003#530c | persistence | unit | `SettingsStoreTests::testChangedSettingsPersistAndReload`
- REQ-004#d87a | next bundle ID | unit | `SettingsStoreTests::testNextBundleIDIncrementsVersion`
- REQ-005#e9bc | next bundle ID, no suffix | unit | `SettingsStoreTests::testNextBundleIDWithoutSuffixIsV5`
- REQ-006#0ef7 | previous bundle IDs | unit | `SettingsStoreTests::testPreviousBundleIDsRunDownToV3ThenApp`
- REQ-008#9e24 | test target runs | unit | `SettingsStoreTests::testSuiteRunsUnderSwiftTest`
- REQ-007#a432 | DEV border frame | unit | `IconFrameTests::testDevIconHasOrangeBorderFrame`
- REQ-007#a432 | TEST border frame | unit | `IconFrameTests::testTestIconHasMagentaBorderFrameDistinctFromDev`
- REQ-007#a432 | production unframed | unit | `IconFrameTests::testProductionIconIsReturnedUnframed`
- REQ-007#a432 | environment resolution | unit | `IconFrameTests::testEnvironmentResolutionDefaultsToProductionInReleaseBuilds`

- REQ-009#a031 | DotSpeed multipliers | unit | `CollapseModelsTests::testDotSpeedMultipliers`
- REQ-010#6a9e | default groups | unit | `CollapseModelsTests::testDefaultCollapseGroups`
- REQ-011#b272 | hex parse | unit | `CollapseModelsTests::testHexColorParsing`
- REQ-011#b272 | hex round trip | unit | `CollapseModelsTests::testHexStringRoundTrip`
- REQ-012#a71c | raw values stable | unit | `CollapseModelsTests::testPersistedRawValuesRoundTripWithTitles`

- REQ-013#b0d2 | framed icon size/diff | unit | `IconFrameTests::testFramedIconKeepsSizeAndDiffersFromBase`
- REQ-014#02a2 | migration guard | unit | `SettingsStoreTests::testMigrationAlreadyDoneLeavesDefaultsAlone`
- REQ-015#6624 | split lost no code | script | `python3 scripts/verify-appdelegate-split.py` (run from repo root; needs commit 7aaa214 in history)

- REQ-016#e0f9 | dot image | unit | `IconDrawingTests::testDotImageHasColorAtCenterAndTransparentCorners`
- REQ-017#330a | separator images | unit | `IconDrawingTests::testSeparatorImageSizes`

- [ ] `flow check` trace clean: no ORPHAN, STALE, SUPERSEDED
- [ ] Stale or removed requirements: none this round
- [ ] Runtime: live launch deliberately NOT run in Round 4 (CF's installed MenuBarBuddy is running; a second instance would add status items to the live menu bar). Equivalence verified by REQ-015 instead; live check is Needs CF.
- [ ] Manual (permissions/hardware): menu bar collapse and Accessibility behavior is not covered; verify by hand with a real build
- [ ] Manual: run a debug build (`swift run`) and eyeball the DEV-framed icon in the Settings window/Dock; release build icon must be unframed
