import XCTest
import AppKit
@testable import MenuBarBuddy

/// Drawing helpers only: no status items, no windows, no app launch.
final class IconDrawingTests: XCTestCase {
    private let delegate = AppDelegate()

    // REQ-016#e0f9
    func testDotImageHasColorAtCenterAndTransparentCorners() throws {
        let img = delegate.makeDotImage(color: .red)
        XCTAssertEqual(img.size, NSSize(width: 18, height: 18))
        XCTAssertFalse(img.isTemplate)
        let center = try XCTUnwrap(IconFrame.pixel(of: img, fx: 0.5, fy: 0.5))
        XCTAssertGreaterThan(center.redComponent, 0.8)
        XCTAssertLessThan(center.greenComponent, 0.3)
        XCTAssertGreaterThan(center.alphaComponent, 0.9)
        let corner = try XCTUnwrap(IconFrame.pixel(of: img, fx: 0.02, fy: 0.02))
        XCTAssertLessThan(corner.alphaComponent, 0.05)
    }

    // REQ-017#330a
    func testSeparatorImageSizes() {
        let single = delegate.makeLeftSeparatorImage(color: .green)
        let double = delegate.makeDoubleSeparatorImage(leftColor: .green, rightColor: .blue)
        XCTAssertEqual(single.size, NSSize(width: 6, height: 18))
        XCTAssertEqual(double.size, NSSize(width: 10, height: 18))
        XCTAssertFalse(single.isTemplate)
        XCTAssertFalse(double.isTemplate)
    }
}
