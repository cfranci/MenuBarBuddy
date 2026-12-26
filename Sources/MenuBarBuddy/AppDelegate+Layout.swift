import AppKit
import SwiftUI
import HotKey
import ServiceManagement
import ExceptionShield
import CoreImage

extension AppDelegate {

    // MARK: - Collapse cycle

    func toggleMenuBar() {
        let now = Date()

        // Double-click within 0.4s: collapse all or expand all
        if now.timeIntervalSince(lastClickTime) < 0.4 {
            lastClickTime = .distantPast
            if currentStep > 0 {
                expandMenuBar()
            } else {
                collapseMenuBar(step: groups.count)
            }
            return
        }
        lastClickTime = now

        let timeSinceLast = now.timeIntervalSince(lastPressTime)
        lastPressTime = now

        // Time-based reset: if bar is partially/fully collapsed and idle > 60s,
        // the next press expands rather than advancing
        if currentStep > 0 && timeSinceLast > cycleTimeoutSeconds {
            expandMenuBar()
            return
        }

        let major = ProcessInfo.processInfo.operatingSystemVersion.majorVersion

        if currentStep < groups.count {
            let nextStep = currentStep + 1
            if major >= 26 {
                collapseViaAssessmentMode(step: nextStep)
            } else {
                currentStep = nextStep
                collapseViaLengthPush()
            }
        } else {
            expandMenuBar()
        }
    }

    // MARK: - Layout guard

    func inheritedPosition(named key: String, legacyKey: String) -> Double? {
        for domain in SettingsStore.previousBundleIDs {
            let lookup = domain == "com.menubarbuddy.app" ? legacyKey : key
            if let value = CFPreferencesCopyAppValue(lookup as CFString, domain as CFString) as? Double {
                return value
            }
        }
        return nil
    }

    func normalizeSavedPositions() {
        let defaults = UserDefaults.standard
        var togglePos = defaults.double(forKey: togglePositionKey)
        var sep2Pos   = defaults.double(forKey: sep2PositionKey)
        var sep1Pos   = defaults.double(forKey: sep1PositionKey)
        var sep0Pos   = defaults.double(forKey: sep0PositionKey)

        let isSane: (Double) -> Bool = { $0.isFinite && $0 >= 0 && $0 <= 10000 }
        if !isSane(togglePos) { togglePos = 230;  defaults.set(togglePos, forKey: togglePositionKey) }
        if !isSane(sep2Pos)   { sep2Pos   = 500;  defaults.set(sep2Pos,   forKey: sep2PositionKey) }
        if !isSane(sep1Pos)   { sep1Pos   = 1200; defaults.set(sep1Pos,   forKey: sep1PositionKey) }
        if !isSane(sep0Pos)   { sep0Pos   = 2000; defaults.set(sep0Pos,   forKey: sep0PositionKey) }

        // If all three separators are clustered close together (< 800 apart in total),
        // they were likely seeded from the old close-to-toggle defaults (350/500/650).
        // Force-reset to a wide spread so they land in the actual icon zone.
        if sep0Pos - sep2Pos < 800 && sep0Pos < 2500 {
            sep0Pos = 2000; sep1Pos = 1200; sep2Pos = 500
            defaults.set(sep0Pos, forKey: sep0PositionKey)
            defaults.set(sep1Pos, forKey: sep1PositionKey)
            defaults.set(sep2Pos, forKey: sep2PositionKey)
        }

        // Ensure toggle < sep2 < sep1 < sep0 (larger = further left)
        if togglePos >= sep2Pos {
            defaults.set(20, forKey: togglePositionKey)
        }
        if sep2Pos >= sep1Pos {
            sep1Pos = sep2Pos + 500
            defaults.set(sep1Pos, forKey: sep1PositionKey)
        }
        if sep1Pos >= sep0Pos {
            sep0Pos = sep1Pos + 600
            defaults.set(sep0Pos, forKey: sep0PositionKey)
        }
        defaults.synchronize()
    }

    func liveDistanceFromRightEdge(_ item: NSStatusItem) -> CGFloat? {
        guard let window = item.button?.window, let screen = window.screen else { return nil }
        return screen.frame.maxX - window.frame.maxX
    }

    var layoutIsSafeToCollapse: Bool {
        guard let togglePos = liveDistanceFromRightEdge(toggleItem) else { return true }
        for sep in separatorItems {
            guard let sepPos = liveDistanceFromRightEdge(sep) else { continue }
            if togglePos >= sepPos { return false }
        }
        return true
    }

    func healLayout() {
        UserDefaults.standard.set(20, forKey: togglePositionKey)
        toggleItem.isVisible = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [self] in
            toggleItem.isVisible = true
            configureToggleButton()
            updateDotColor()
        }
    }

    @discardableResult
    func safelySetLength(_ target: CGFloat, on item: NSStatusItem) -> Bool {
        for candidate in ([target, 5000, 2500, 1200].filter { $0 <= target }) {
            if MBBTryCatch({ item.length = candidate }) == nil {
                return true
            }
            NSLog("MenuBarBuddy: setting length \(Int(candidate)) threw; retrying smaller")
        }
        return false
    }
}
