import XCTest
import AppKit
@testable import MenuBarBuddy

final class IconFrameTests: XCTestCase {
    /// Color-managed drawing shifts exact values, so assert the channel profile, not exact RGB.
    private func assertOrange(_ c: NSColor?, file: StaticString = #filePath, line: UInt = #line) {
        guard let c else { return XCTFail("no color", file: file, line: line) }
        XCTAssertGreaterThan(c.redComponent, 0.85, file: file, line: line)
        XCTAssertGreaterThan(c.redComponent - c.blueComponent, 0.5, file: file, line: line)
        XCTAssertGreaterThan(c.greenComponent, c.blueComponent, file: file, line: line)
    }

    private func assertMagenta(_ c: NSColor?, file: StaticString = #filePath, line: UInt = #line) {
        guard let c else { return XCTFail("no color", file: file, line: line) }
        XCTAssertGreaterThan(c.redComponent, 0.6, file: file, line: line)
        XCTAssertGreaterThan(c.blueComponent, 0.6, file: file, line: line)
        XCTAssertLessThan(c.greenComponent, 0.45, file: file, line: line)
    }

    // REQ-007#a432
    func testDevIconHasOrangeBorderFrame() {
        let base = IconFrame.baseIcon(size: 200)
        let framed = IconFrame.framed(base, for: .dev)
        // top edge, mid-width, inside the border band
        assertOrange(IconFrame.pixel(of: framed, fx: 0.5, fy: 0.02))
        // the unframed base is dark at that same spot
        XCTAssertLessThan(IconFrame.pixel(of: base, fx: 0.5, fy: 0.02)?.redComponent ?? 1, 0.3)
    }

    // REQ-007#a432
    func testTestIconHasMagentaBorderFrameDistinctFromDev() {
        let framed = IconFrame.framed(IconFrame.baseIcon(size: 200), for: .test)
        assertMagenta(IconFrame.pixel(of: framed, fx: 0.5, fy: 0.02))
        XCTAssertNotEqual(AppEnvironment.test.frameLabel, AppEnvironment.dev.frameLabel)
        XCTAssertEqual(AppEnvironment.dev.frameLabel, "DEV")
        XCTAssertEqual(AppEnvironment.test.frameLabel, "TEST")
    }

    // REQ-007#a432
    func testProductionIconIsReturnedUnframed() {
        let base = IconFrame.baseIcon(size: 200)
        XCTAssertNil(AppEnvironment.production.frameLabel)
        XCTAssertTrue(IconFrame.framed(base, for: .production) === base)
    }

    // REQ-007#a432
    func testEnvironmentResolutionDefaultsToProductionInReleaseBuilds() {
        XCTAssertEqual(AppEnvironment.resolve(environment: [:], infoPlist: nil, isDebugBuild: false), .production)
        XCTAssertEqual(AppEnvironment.resolve(environment: [:], infoPlist: nil, isDebugBuild: true), .dev)
        XCTAssertEqual(AppEnvironment.resolve(environment: [:], infoPlist: ["MBBEnvironment": "test"], isDebugBuild: false), .test)
        XCTAssertEqual(AppEnvironment.resolve(environment: ["MBB_ENV": "dev"], infoPlist: ["MBBEnvironment": "test"], isDebugBuild: false), .dev)
        XCTAssertEqual(AppEnvironment.resolve(environment: ["MBB_ENV": "bogus"], infoPlist: nil, isDebugBuild: false), .production)
    }

    // REQ-013#b0d2
    func testFramedIconKeepsSizeAndDiffersFromBase() {
        let base = IconFrame.baseIcon(size: 200)
        for env in [AppEnvironment.dev, .test] {
            let framed = IconFrame.framed(base, for: env)
            XCTAssertEqual(framed.size, base.size)
            XCTAssertFalse(framed === base)
            // bottom-center label pill area is recolored to the frame color
            let pill = IconFrame.pixel(of: framed, fx: 0.5, fy: 0.88)
            let orig = IconFrame.pixel(of: base, fx: 0.5, fy: 0.88)
            XCTAssertNotEqual(pill?.redComponent, orig?.redComponent)
        }
    }
}
