import AppKit
import SwiftUI
import HotKey
import ServiceManagement
import ExceptionShield
import CoreImage

extension AppDelegate {

    // MARK: - Icon Drawing

    func makeDotImage(color: NSColor, size: CGFloat = 18) -> NSImage {
        let img = NSImage(size: NSSize(width: size, height: size))
        img.lockFocus()
        let dotSize: CGFloat = 9
        let origin = (size - dotSize) / 2
        let rect = NSRect(x: origin, y: origin, width: dotSize, height: dotSize)
        color.setFill()
        NSBezierPath(ovalIn: rect).fill()
        img.unlockFocus()
        img.isTemplate = false
        return img
    }

    // Single colored | line — used for the leftmost visible separator
    func makeLeftSeparatorImage(color: NSColor, height: CGFloat = 18) -> NSImage {
        let width: CGFloat = 6
        let img = NSImage(size: NSSize(width: width, height: height))
        img.lockFocus()
        let barWidth: CGFloat = 1.5
        let barHeight: CGFloat = 12
        let x = (width - barWidth) / 2
        let y = (height - barHeight) / 2
        let rect = NSRect(x: x, y: y, width: barWidth, height: barHeight)
        color.withAlphaComponent(0.70).setFill()
        NSBezierPath(roundedRect: rect, xRadius: barWidth / 2, yRadius: barWidth / 2).fill()
        img.unlockFocus()
        img.isTemplate = false
        return img
    }

    // Double colored || line — used for separators between two visible groups
    func makeDoubleSeparatorImage(leftColor: NSColor, rightColor: NSColor, height: CGFloat = 18) -> NSImage {
        let width: CGFloat = 10
        let img = NSImage(size: NSSize(width: width, height: height))
        img.lockFocus()
        let barWidth: CGFloat = 1.5
        let barHeight: CGFloat = 12
        let gap: CGFloat = 2.5
        let totalW = barWidth * 2 + gap
        let startX = (width - totalW) / 2
        let y = (height - barHeight) / 2
        leftColor.withAlphaComponent(0.70).setFill()
        NSBezierPath(roundedRect: NSRect(x: startX, y: y, width: barWidth, height: barHeight),
                     xRadius: barWidth / 2, yRadius: barWidth / 2).fill()
        rightColor.withAlphaComponent(0.70).setFill()
        NSBezierPath(roundedRect: NSRect(x: startX + barWidth + gap, y: y, width: barWidth, height: barHeight),
                     xRadius: barWidth / 2, yRadius: barWidth / 2).fill()
        img.unlockFocus()
        img.isTemplate = false
        return img
    }

    // Two-tone animated dot
    func makeStyledDotImage(topColor: NSColor, bottomColor: NSColor, wavePhase: CGFloat,
                                    motions: Set<DotMotion>, size: CGFloat = 18) -> NSImage {
        let scale: CGFloat = 2
        let px = Int(size * scale)
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
                                         bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                         isPlanar: false, colorSpaceName: .deviceRGB,
                                         bytesPerRow: 0, bitsPerPixel: 0),
              let top = topColor.usingColorSpace(.deviceRGB),
              let bottom = bottomColor.usingColorSpace(.deviceRGB),
              let bytes = rep.bitmapData else {
            return makeDotImage(color: topColor, size: size)
        }
        var dotRadius = 4.5 * scale
        if motions.contains(.breathe) {
            dotRadius *= 0.88 + 0.12 * sin(wavePhase)
        }
        let center = CGFloat(px) / 2
        let amplitude = dotRadius * 0.35
        let blendBand = dotRadius * 0.9
        let bytesPerRow = rep.bytesPerRow
        let (tr, tg, tb) = (top.redComponent, top.greenComponent, top.blueComponent)
        let (br, bg, bb) = (bottom.redComponent, bottom.greenComponent, bottom.blueComponent)
        for y in 0..<px {
            for x in 0..<px {
                let dx = CGFloat(x) + 0.5 - center
                let dy = CGFloat(y) + 0.5 - center
                let dist = (dx * dx + dy * dy).squareRoot()
                let alpha = max(0, min(1, dotRadius - dist + 0.5))
                let offset = y * bytesPerRow + x * 4
                if alpha <= 0 {
                    bytes[offset] = 0; bytes[offset + 1] = 0; bytes[offset + 2] = 0; bytes[offset + 3] = 0
                    continue
                }
                var components: [CGFloat] = []
                if motions.contains(.wave) {
                    let wave = amplitude * sin((dx / dotRadius) * .pi * 1.4 + wavePhase)
                    var tw = (dy - wave) / blendBand + 0.5
                    tw = max(0, min(1, tw))
                    components.append(tw * tw * (3 - 2 * tw))
                }
                if motions.contains(.ripple) {
                    components.append(0.5 + 0.5 * sin((dist / dotRadius) * .pi * 2.2 - wavePhase * 2))
                }
                if motions.contains(.spin) {
                    components.append(0.5 + 0.5 * sin(atan2(dy, dx) + wavePhase))
                }
                if motions.contains(.steady) {
                    var ts = dy / blendBand + 0.5
                    ts = max(0, min(1, ts))
                    components.append(ts * ts * (3 - 2 * ts))
                }
                let t = components.isEmpty ? 0 : components.reduce(0, +) / CGFloat(components.count)
                let r = tr + (br - tr) * t
                let g = tg + (bg - tg) * t
                let b = tb + (bb - tb) * t
                bytes[offset]     = UInt8(r * alpha * 255)
                bytes[offset + 1] = UInt8(g * alpha * 255)
                bytes[offset + 2] = UInt8(b * alpha * 255)
                bytes[offset + 3] = UInt8(alpha * 255)
            }
        }
        let img = NSImage(size: NSSize(width: size, height: size))
        img.addRepresentation(rep)
        return img
    }
}
