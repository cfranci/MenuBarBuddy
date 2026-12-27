import XCTest
import AppKit
@testable import MenuBarBuddy

final class CollapseModelsTests: XCTestCase {
    // REQ-009#a031
    func testDotSpeedMultipliers() {
        XCTAssertEqual(DotSpeed.slow.multiplier, 0.5)
        XCTAssertEqual(DotSpeed.normal.multiplier, 1.0)
        XCTAssertEqual(DotSpeed.fast.multiplier, 2.0)
    }

    // REQ-010#6a9e
    func testDefaultCollapseGroups() {
        XCTAssertEqual(CollapseGroup.defaults.map(\.name), ["Purple", "Green", "Red"])
    }

    // REQ-011#b272
    func testHexColorParsing() throws {
        let c = try XCTUnwrap(NSColor(hexString: "#FF8000")).usingColorSpace(.deviceRGB)!
        XCTAssertEqual(c.redComponent, 1.0, accuracy: 0.01)
        XCTAssertEqual(c.greenComponent, 128.0 / 255, accuracy: 0.01)
        XCTAssertEqual(c.blueComponent, 0.0, accuracy: 0.01)
        XCTAssertEqual(NSColor(hexString: "00FF00")?.usingColorSpace(.deviceRGB)?.greenComponent ?? 0, 1.0, accuracy: 0.01)
        XCTAssertNil(NSColor(hexString: "#12345"))
        XCTAssertNil(NSColor(hexString: "#GGGGGG"))
    }

    // REQ-011#b272
    func testHexStringRoundTrip() throws {
        let color = try XCTUnwrap(NSColor(hexString: "#3366CC"))
        XCTAssertEqual(color.hexString, "#3366CC")
    }

    // REQ-012#a71c
    func testPersistedRawValuesRoundTripWithTitles() {
        for v in DotStyle.allCases { XCTAssertEqual(DotStyle(rawValue: v.rawValue), v); XCTAssertFalse(v.title.isEmpty) }
        for v in DotMotion.allCases { XCTAssertEqual(DotMotion(rawValue: v.rawValue), v); XCTAssertFalse(v.title.isEmpty) }
        for v in DotSpeed.allCases { XCTAssertEqual(DotSpeed(rawValue: v.rawValue), v); XCTAssertFalse(v.title.isEmpty) }
        XCTAssertNil(DotStyle(rawValue: "nonexistent"))
    }
}
