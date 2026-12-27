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

- [ ] `flow check` trace clean: no ORPHAN, STALE, SUPERSEDED
- [ ] Stale or removed requirements: none this round
- [ ] Manual (permissions/hardware): menu bar collapse and Accessibility behavior is not covered; verify by hand with a real build
- [ ] Manual: run a debug build (`swift run`) and eyeball the DEV-framed icon in the Settings window/Dock; release build icon must be unframed
