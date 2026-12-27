import XCTest
@testable import MenuBarBuddy

final class SettingsStoreTests: XCTestCase {
    private var suiteName = ""
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suiteName = "MenuBarBuddyTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        super.tearDown()
    }

    private func makeStore() -> SettingsStore {
        SettingsStore(defaults: defaults, migrateLegacySettings: false)
    }

    // REQ-001#89fb
    func testDefaultsOnFirstLaunch() {
        let store = makeStore()
        XCTAssertEqual(store.selectedEmoji, "📁")
        XCTAssertEqual(store.startEmoji, "☰")
        XCTAssertEqual(store.pushMultiplier, 1)
    }

    // REQ-002#289b
    func testPushMultiplierBelowOneIsClamped() {
        defaults.set(0.25, forKey: "MenuBarBuddy.pushMultiplier")
        XCTAssertEqual(makeStore().pushMultiplier, 1)
    }

    // REQ-003#530c
    func testChangedSettingsPersistAndReload() {
        let store = makeStore()
        store.selectedEmoji = "🚀"
        store.pushMultiplier = 3
        let reloaded = makeStore()
        XCTAssertEqual(reloaded.selectedEmoji, "🚀")
        XCTAssertEqual(reloaded.pushMultiplier, 3)
    }

    // REQ-004#d87a
    func testNextBundleIDIncrementsVersion() {
        XCTAssertEqual(SettingsStore.nextBundleID(after: "com.menubarbuddy.v4"), "com.menubarbuddy.v5")
        XCTAssertEqual(SettingsStore.nextBundleID(after: "com.menubarbuddy.v9"), "com.menubarbuddy.v10")
    }

    // REQ-005#e9bc
    func testNextBundleIDWithoutSuffixIsV5() {
        XCTAssertEqual(SettingsStore.nextBundleID(after: "com.menubarbuddy.app"), "com.menubarbuddy.app.v5")
    }

    // REQ-006#0ef7
    func testPreviousBundleIDsRunDownToV3ThenApp() {
        XCTAssertEqual(
            SettingsStore.previousBundleIDs(for: "com.menubarbuddy.v6"),
            ["com.menubarbuddy.v5", "com.menubarbuddy.v4", "com.menubarbuddy.v3", "com.menubarbuddy.app"]
        )
        XCTAssertEqual(SettingsStore.previousBundleIDs(for: "com.menubarbuddy.v3"), ["com.menubarbuddy.app"])
        XCTAssertEqual(SettingsStore.previousBundleIDs(for: nil), ["com.menubarbuddy.app"])
    }

    // REQ-008#9e24
    func testSuiteRunsUnderSwiftTest() {
        XCTAssertNotNil(SettingsStore.self)
        XCTAssertEqual(SettingsStore.nextBundleID(after: "x.v1"), "x.v2")
    }

    // REQ-014#02a2
    func testMigrationAlreadyDoneLeavesDefaultsAlone() {
        defaults.set(true, forKey: "MenuBarBuddy.migratedSettings")
        let store = SettingsStore(defaults: defaults, migrateLegacySettings: true)
        XCTAssertEqual(store.selectedEmoji, "📁")
        XCTAssertEqual(store.pushMultiplier, 1)
        XCTAssertTrue(defaults.bool(forKey: "MenuBarBuddy.migratedSettings"))
    }
}
