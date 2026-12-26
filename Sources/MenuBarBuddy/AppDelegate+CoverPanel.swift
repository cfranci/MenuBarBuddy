import AppKit
import SwiftUI
import HotKey
import ServiceManagement
import ExceptionShield
import CoreImage

extension AppDelegate {

    // MARK: - Cover panel (pre-macOS 26 fallback overlay)

    func menuBarBackgroundColor() -> NSColor {
        let sampleX: CGFloat = 400
        let sampleY: CGFloat = 10
        guard let img = CGDisplayCreateImage(CGMainDisplayID(),
                                             rect: CGRect(x: sampleX, y: sampleY, width: 2, height: 2)),
              let data = img.dataProvider?.data,
              let ptr = CFDataGetBytePtr(data) else {
            return NSColor(white: 0.12, alpha: 1.0)
        }
        let r = CGFloat(ptr[0]) / 255
        let g = CGFloat(ptr[1]) / 255
        let b = CGFloat(ptr[2]) / 255
        return NSColor(red: r, green: g, blue: b, alpha: 1.0)
    }

    func frontAppMenuBarRightEdge() -> CGFloat {
        if AXIsProcessTrusted(), let edge = axFrontAppMenuBarRightEdge(), edge > 100 {
            return edge
        }
        return 700
    }

    func axFrontAppMenuBarRightEdge() -> CGFloat? {
        let system = AXUIElementCreateSystemWide()
        var appRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(system, kAXFocusedApplicationAttribute as CFString, &appRef) == .success,
              let appEl = appRef else { return nil }
        var mbRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(appEl as! AXUIElement, kAXMenuBarAttribute as CFString, &mbRef) == .success,
              let mbEl = mbRef else { return nil }
        var childRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(mbEl as! AXUIElement, kAXChildrenAttribute as CFString, &childRef) == .success,
              let items = childRef as? [AXUIElement] else { return nil }
        var maxX: CGFloat = 0
        for item in items {
            var posRef: CFTypeRef?
            var szRef: CFTypeRef?
            guard AXUIElementCopyAttributeValue(item, kAXPositionAttribute as CFString, &posRef) == .success,
                  AXUIElementCopyAttributeValue(item, kAXSizeAttribute as CFString, &szRef) == .success,
                  let posRaw = posRef, let szRaw = szRef else { continue }
            let pv = posRaw as! AXValue
            let sv = szRaw as! AXValue
            var pos = CGPoint.zero
            var sz = CGSize.zero
            AXValueGetValue(pv, .cgPoint, &pos)
            AXValueGetValue(sv, .cgSize, &sz)
            maxX = max(maxX, pos.x + sz.width)
        }
        return maxX > 100 ? maxX : nil
    }

    func captureMenuBarBackground(x: CGFloat, width: CGFloat, menuBarHeight: CGFloat) -> NSImage? {
        let scale = NSScreen.main?.backingScaleFactor ?? 2.0
        let sampleH: CGFloat = 80
        let rect = CGRect(
            x: x * scale,
            y: menuBarHeight * scale,
            width: max(width * scale, 1),
            height: sampleH * scale
        )
        guard let cgImage = CGDisplayCreateImage(CGMainDisplayID(), rect: rect) else { return nil }
        let ciImage = CIImage(cgImage: cgImage)
        guard let blurFilter = CIFilter(name: "CIGaussianBlur") else { return nil }
        blurFilter.setValue(ciImage, forKey: kCIInputImageKey)
        blurFilter.setValue(20.0, forKey: kCIInputRadiusKey)
        guard let blurred = blurFilter.outputImage else { return nil }
        let cropped = blurred.cropped(to: ciImage.extent)
        let ciCtx = CIContext(options: nil)
        guard let cgBlurred = ciCtx.createCGImage(cropped, from: ciImage.extent) else { return nil }
        return NSImage(cgImage: cgBlurred, size: NSSize(width: max(width, 1), height: menuBarHeight))
    }

    func showCoverPanel() {
        guard let toggleWindow = toggleItem.button?.window else { return }
        let leftEdge = frontAppMenuBarRightEdge() + 10
        let rightEdge = toggleWindow.frame.minX
        guard rightEdge > leftEdge + 20 else { return }

        let frame = CGRect(
            x: leftEdge,
            y: toggleWindow.frame.origin.y,
            width: rightEdge - leftEdge,
            height: toggleWindow.frame.height
        )

        if coverPanel == nil {
            let panel = NSPanel(
                contentRect: frame,
                styleMask: [.borderless, .nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
            panel.collectionBehavior = [.canJoinAllSpaces, .stationary]
            panel.ignoresMouseEvents = true
            panel.hasShadow = false
            panel.isOpaque = true
            let iv = NSImageView(frame: NSRect(origin: .zero, size: frame.size))
            iv.autoresizingMask = [.width, .height]
            iv.imageScaling = .scaleAxesIndependently
            panel.contentView = iv
            coverPanel = panel
        }

        let bg = captureMenuBarBackground(x: leftEdge, width: frame.width, menuBarHeight: frame.height)
        (coverPanel?.contentView as? NSImageView)?.image = bg
        coverPanel?.setFrame(frame, display: false)
        coverPanel?.orderFrontRegardless()
    }

    func hideCoverPanel() { coverPanel?.orderOut(nil) }
}
