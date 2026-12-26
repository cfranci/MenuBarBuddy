import AppKit

// MARK: - CollapseGroup

struct CollapseGroup {
    var color: NSColor
    var name: String

    static let defaults: [CollapseGroup] = [
        CollapseGroup(color: NSColor(red: 0.70, green: 0.40, blue: 0.90, alpha: 1.0), name: "Purple"),
        CollapseGroup(color: NSColor(red: 0.47, green: 0.90, blue: 0.78, alpha: 1.0), name: "Green"),
        CollapseGroup(color: NSColor(red: 0.95, green: 0.40, blue: 0.40, alpha: 1.0), name: "Red"),
    ]
}

// MARK: - Appearance enums

enum DotStyle: String, CaseIterable {
    case classic, rainbow, ocean, lava, aurora, custom

    var title: String {
        switch self {
        case .classic: return "Classic"
        case .rainbow: return "Rainbow"
        case .ocean:   return "Ocean"
        case .lava:    return "Lava"
        case .aurora:  return "Aurora"
        case .custom:  return "Custom Color…"
        }
    }

    var palette: (base: CGFloat, drift: CGFloat, offset: CGFloat) {
        switch self {
        case .ocean:  return (0.55, 0.07, 0.06)
        case .lava:   return (0.02, 0.05, 0.06)
        case .aurora: return (0.38, 0.08, 0.34)
        default:      return (0.45, 0.00, 0.33)
        }
    }
}

enum DotMotion: String, CaseIterable {
    case wave, ripple, spin, breathe, steady

    var title: String {
        switch self {
        case .wave:    return "Wave"
        case .ripple:  return "Ripple"
        case .spin:    return "Spin"
        case .breathe: return "Breathe"
        case .steady:  return "Steady"
        }
    }
}

enum DotSpeed: String, CaseIterable {
    case slow, normal, fast

    var title: String {
        switch self {
        case .slow:   return "Slow"
        case .normal: return "Normal"
        case .fast:   return "Fast"
        }
    }

    var multiplier: CGFloat {
        switch self {
        case .slow:   return 0.5
        case .normal: return 1.0
        case .fast:   return 2.0
        }
    }
}
