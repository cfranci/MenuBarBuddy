import AppKit
import SwiftUI
import HotKey
import ServiceManagement
import ExceptionShield
import CoreImage

extension AppDelegate {

    // MARK: - Collapse / expand

    func collapseMenuBar(step: Int = 1) {
        guard layoutIsSafeToCollapse else {
            healLayout()
            return
        }
        let major = ProcessInfo.processInfo.operatingSystemVersion.majorVersion
        if major >= 26 {
            collapseViaAssessmentMode(step: step)
        } else {
            currentStep = step
            collapseViaLengthPush()
        }
        updateDotColor()
    }

    func collapseViaAssessmentMode(step: Int) {
        let prevStep = currentStep
        currentStep = step
        updateSeparatorVisibility()
        updateDotColor()
        updateContextMenuTitle()

        // Wait for the menu bar to re-lay out after separators change, otherwise AX positions are stale.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [self] in
            guard currentStep == step else { return }
            let ownID = Bundle.main.bundleIdentifier ?? "com.menubarbuddy.app"
            var allowed: [String] = [ownID]

            // Boundary = physically leftmost VISIBLE separator. Everything left of it is hidden.
            var sysItems: [NSNumber] = []
            if step < separatorItems.count {
                let boundary = separatorItems
                    .filter { $0.isVisible && $0.button?.window != nil }
                    .min { $0.button!.window!.frame.minX < $1.button!.window!.frame.minX }
                if let boundary { allowed += appsRightOfSeparatorItem(boundary) }
                sysItems = [0, 1, 3, 4, 5, 6, 7]
                if !hideSystemClock { sysItems.append(2) }
                if !hideControlCenter { sysItems.append(8) }
            }
            // step >= count → nuclear: only ownID allowed, no system items

            if hideSystemClock  { allowed.removeAll { $0 == AppDelegate.clockBundleID } }
            if hideControlCenter { allowed.removeAll { $0 == AppDelegate.ccBundleID } }

            barHider.activate(withAllowedBundleIDs: allowed, allowedSystemItems: sysItems) { [self] success, _ in
                if !success {
                    currentStep = prevStep
                    updateSeparatorVisibility()
                    updateDotColor()
                    updateContextMenuTitle()
                    collapseViaLengthPush()
                }
            }
        }
    }

    func mbbLog(_ msg: String) {
        let line = msg + "\n"
        if let data = line.data(using: .utf8) {
            let url = URL(fileURLWithPath: "/tmp/mbb-debug.log")
            if let fh = try? FileHandle(forWritingTo: url) {
                fh.seekToEndOfFile(); fh.write(data); try? fh.close()
            } else {
                try? data.write(to: url, options: .atomic)
            }
        }
    }

    // Bundle IDs of apps whose menu bar extra sits to the RIGHT of the given separator.
    // Uses the Accessibility API (kAXExtrasMenuBarAttribute) which works on macOS 26
    // without Screen Recording. Falls back to allowing all apps if AX isn't trusted yet.
    func appsRightOfSeparatorItem(_ sep: NSStatusItem) -> [String] {
        guard let sepWindow = sep.button?.window else {
            mbbLog("MBB appsRight: sep has no window")
            return []
        }
        // AppKit x coordinate (from left edge, logical points)
        let sepX = sepWindow.frame.minX
        mbbLog("MBB appsRight: sep.frame=\(NSStringFromRect(sepWindow.frame)) sepX=\(sepX)")

        // If Accessibility isn't trusted, request it and fall back to all-apps (no-op)
        guard AXIsProcessTrusted() else {
            mbbLog("MBB appsRight: AX not trusted — requesting permission")
            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            AXIsProcessTrustedWithOptions(opts)
            // Fall through: return all running apps so Assessment Mode doesn't hide anything
            return allMenuBarBundleIDs()
        }

        let ownID = Bundle.main.bundleIdentifier ?? ""
        var result: [String] = []
        var seen = Set<String>()

        for app in NSWorkspace.shared.runningApplications {
            guard let bid = app.bundleIdentifier, bid != ownID, !seen.contains(bid) else { continue }
            // Only check apps that could have menu bar extras
            guard app.activationPolicy == .accessory || app.activationPolicy == .regular else { continue }

            let axApp = AXUIElementCreateApplication(app.processIdentifier)
            var extrasValue: CFTypeRef?
            let err = AXUIElementCopyAttributeValue(axApp, "AXExtrasMenuBar" as CFString, &extrasValue)
            guard err == .success, let extrasEl = extrasValue else { continue }

            // Get children (the actual status bar items for this app)
            var childrenValue: CFTypeRef?
            AXUIElementCopyAttributeValue(extrasEl as! AXUIElement, kAXChildrenAttribute as CFString, &childrenValue)
            let children = (childrenValue as? [AXUIElement]) ?? []

            // Find the leftmost item this app owns
            var appMinX: CGFloat = CGFloat.greatestFiniteMagnitude
            let items = children.isEmpty ? [extrasEl as! AXUIElement] : children
            for item in items {
                var posValue: CFTypeRef?
                guard AXUIElementCopyAttributeValue(item as AXUIElement, kAXPositionAttribute as CFString, &posValue) == .success,
                      let pv = posValue else { continue }
                var pt = CGPoint.zero
                // AX uses CG coordinates (top-left origin); X is the same as AppKit X
                AXValueGetValue(pv as! AXValue, AXValueType.cgPoint, &pt)
                if pt.x < appMinX { appMinX = pt.x }
            }
            if appMinX == CGFloat.greatestFiniteMagnitude { continue }

            mbbLog("MBB appsRight: bid=\(bid) appMinX=\(appMinX) vs sepX=\(sepX) → \(appMinX >= sepX ? "ALLOW" : "skip")")
            if appMinX >= sepX { seen.insert(bid); result.append(bid) }
        }

        mbbLog("MBB appsRight: returning \(result.count) apps: \(result.joined(separator: ","))")
        return result
    }

    // All bundle IDs for running apps that could have menu bar extras
    func allMenuBarBundleIDs() -> [String] {
        let ownID = Bundle.main.bundleIdentifier ?? ""
        return NSWorkspace.shared.runningApplications.compactMap { app in
            guard let bid = app.bundleIdentifier, bid != ownID else { return nil }
            guard app.activationPolicy == .accessory || app.activationPolicy == .regular else { return nil }
            return bid
        }
    }

    func collapseViaLengthPush() {
        guard let sep = separatorItems.first else { return }
        if let button = sep.button {
            button.attributedTitle = NSAttributedString(string: "")
            button.title = ""
            button.image = nil
            button.cell?.isEnabled = false
            button.isHighlighted = false
        }
        showCoverPanel()
        let startLen: CGFloat = expandedLength
        let endLen = collapseLength
        let totalSteps = 8
        var animStep = 0
        collapseStepTimer?.invalidate()
        collapseStepTimer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { [self] _ in
            animStep += 1
            let t = CGFloat(animStep) / CGFloat(totalSteps)
            let len = startLen + (endLen - startLen) * t
            safelySetLength(len, on: sep)
            if animStep >= totalSteps {
                collapseStepTimer?.invalidate()
                collapseStepTimer = nil
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [self] in
                    if isCollapsed, let window = sep.button?.window, window.frame.width < 100 {
                        NSLog("MenuBarBuddy: collapse did not take effect; reverting")
                        expandMenuBar()
                    }
                }
            }
        }
    }

    func expandMenuBar() {
        collapseStepTimer?.invalidate()
        collapseStepTimer = nil
        if currentStep > 0 {
            barHider.deactivate()
            currentStep = 0
        } else {
            hideCoverPanel()
        }
        // Restore leftmost separator's length (used for length-push fallback)
        if let sep = separatorItems.first {
            safelySetLength(expandedLength, on: sep)
            sep.button?.cell?.isEnabled = true
        }
        updateSeparatorVisibility()
        updateDotColor()
        updateContextMenuTitle()
    }
}
