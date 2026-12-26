import AppKit

/// Build/runtime environment. CF's standing rule (REQ-007): any non-production
/// app or account icon carries a visible DEV or TEST border frame; an
/// unframed icon means production.
enum AppEnvironment: String, CaseIterable {
    case production
    case dev
    case test

    /// Label drawn on the frame. `nil` means production (no frame).
    var frameLabel: String? {
        switch self {
        case .production: return nil
        case .dev: return "DEV"
        case .test: return "TEST"
        }
    }

    var frameColor: NSColor {
        switch self {
        case .production: return .clear
        case .dev: return NSColor(red: 1.0, green: 0.55, blue: 0.0, alpha: 1.0)   // orange
        case .test: return NSColor(red: 0.85, green: 0.15, blue: 0.85, alpha: 1.0) // magenta
        }
    }

    /// Resolution order: MBB_ENV env var, Info.plist `MBBEnvironment`,
    /// DEBUG build => dev, otherwise production.
    static func resolve(environment: [String: String] = ProcessInfo.processInfo.environment,
                        infoPlist: [String: Any]? = Bundle.main.infoDictionary,
                        isDebugBuild: Bool = AppEnvironment.compiledAsDebug) -> AppEnvironment {
        if let raw = environment["MBB_ENV"]?.lowercased(), let env = AppEnvironment(rawValue: raw) {
            return env
        }
        if let raw = (infoPlist?["MBBEnvironment"] as? String)?.lowercased(),
           let env = AppEnvironment(rawValue: raw) {
            return env
        }
        return isDebugBuild ? .dev : .production
    }

    static var compiledAsDebug: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }
}

enum IconFrame {
    /// Border thickness as a fraction of the icon's shorter side.
    static let borderFraction: CGFloat = 0.07

    /// Base icon used when the app has no icon asset: a rounded tile with a dot.
    static func baseIcon(size: CGFloat = 512) -> NSImage {
        let image = NSImage(size: NSSize(width: size, height: size))
        image.lockFocus()
        NSColor(white: 0.12, alpha: 1).setFill()
        NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: size, height: size),
                     xRadius: size * 0.22, yRadius: size * 0.22).fill()
        NSColor(red: 0.47, green: 0.90, blue: 0.78, alpha: 1).setFill()
        let d = size * 0.34
        NSBezierPath(ovalIn: NSRect(x: (size - d) / 2, y: (size - d) / 2, width: d, height: d)).fill()
        image.unlockFocus()
        return image
    }

    /// Returns `icon` unchanged for production. For DEV/TEST returns a copy
    /// with a thick colored border and a DEV/TEST label banner.
    static func framed(_ icon: NSImage, for env: AppEnvironment) -> NSImage {
        guard let label = env.frameLabel else { return icon }
        let size = icon.size
        let out = NSImage(size: size)
        out.lockFocus()
        icon.draw(in: NSRect(origin: .zero, size: size))
        let side = min(size.width, size.height)
        let t = side * borderFraction
        let color = env.frameColor
        color.setStroke()
        let path = NSBezierPath(roundedRect: NSRect(origin: .zero, size: size).insetBy(dx: t / 2, dy: t / 2),
                                xRadius: side * 0.2, yRadius: side * 0.2)
        path.lineWidth = t
        path.stroke()
        let bannerH = side * 0.2
        let banner = NSRect(x: size.width * 0.18, y: t, width: size.width * 0.64, height: bannerH)
        color.setFill()
        NSBezierPath(roundedRect: banner, xRadius: bannerH / 2, yRadius: bannerH / 2).fill()
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: bannerH * 0.7, weight: .heavy),
            .foregroundColor: NSColor.white,
        ]
        let str = NSAttributedString(string: label, attributes: attrs)
        let ts = str.size()
        str.draw(at: NSPoint(x: banner.midX - ts.width / 2, y: banner.midY - ts.height / 2))
        out.unlockFocus()
        return out
    }

    /// Pixel probe used by tests: color at fractional position (0...1, origin top-left),
    /// independent of the backing scale factor.
    static func pixel(of image: NSImage, fx: Double, fy: Double) -> NSColor? {
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { return nil }
        let x = min(rep.pixelsWide - 1, Int(Double(rep.pixelsWide) * fx))
        let y = min(rep.pixelsHigh - 1, Int(Double(rep.pixelsHigh) * fy))
        return rep.colorAt(x: x, y: y)?.usingColorSpace(.deviceRGB)
    }
}
