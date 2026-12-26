# Test plan CBAR (cf-flow MVP round 1)

Tier: MVP. One line per REQ. Tokens from `flow trace --token`.

- REQ-001#89fb | defaults | unit | `SettingsStoreTests::testDefaultsOnFirstLaunch`
- REQ-002#289b | multiplier clamp | unit | `SettingsStoreTests::testPushMultiplierBelowOneIsClamped`
- REQ-003#530c | persistence | unit | `SettingsStoreTests::testChangedSettingsPersistAndReload`
- REQ-004#d87a | next bundle ID | unit | `SettingsStoreTests::testNextBundleIDIncrementsVersion`
- REQ-005#e9bc | next bundle ID, no suffix | unit | `SettingsStoreTests::testNextBundleIDWithoutSuffixIsV5`
- REQ-006#0ef7 | previous bundle IDs | unit | `SettingsStoreTests::testPreviousBundleIDsRunDownToV3ThenApp`
- REQ-008#9e24 | test target runs | unit | `SettingsStoreTests::testSuiteRunsUnderSwiftTest`
- REQ-007#a432 | DEV/TEST icon frame | manual | no automated test: no icon-generation pipeline exists in the repo yet (see NEEDS-CF.md Q2)

- [ ] `flow check` trace clean: no ORPHAN, STALE, SUPERSEDED (REQ-007 UNCOVERED is a known MVP warning)
- [ ] Stale or removed requirements: none this round
- [ ] Manual (permissions/hardware): menu bar collapse and Accessibility behavior is not covered; verify by hand with a real build
