import AppKit
import SwiftUI
import HotKey
import ServiceManagement
import ExceptionShield
import CoreImage

extension AppDelegate {

    // MARK: - Hosting watchdog + self-repair

    func windowIsParkedOffscreen(_ window: NSWindow) -> Bool {
        let frame = window.frame
        if window.screen != nil { return false }
        return !NSScreen.screens.contains { $0.frame.intersects(frame) }
    }

    func itemsLookOrphaned() -> Bool {
        guard let toggleWindow = toggleItem.button?.window else {
            NSLog("MenuBarBuddy: watchdog: toggle has no window")
            return true
        }
        if windowIsParkedOffscreen(toggleWindow) {
            NSLog("MenuBarBuddy: watchdog: toggle parked at \(toggleWindow.frame)")
            return true
        }
        guard !isCollapsed else { return false }
        for (i, item) in separatorItems.enumerated() {
            guard item.isVisible, let sepWindow = item.button?.window else {
                if item.isVisible {
                    NSLog("MenuBarBuddy: watchdog: separator \(i) has no window")
                    return true
                }
                continue
            }
            if windowIsParkedOffscreen(sepWindow) {
                NSLog("MenuBarBuddy: watchdog: separator \(i) parked at \(sepWindow.frame)")
                return true
            }
            if toggleWindow.frame.intersects(sepWindow.frame) {
                NSLog("MenuBarBuddy: watchdog: items overlap (toggle \(toggleWindow.frame), sep \(i) \(sepWindow.frame))")
                return true
            }
        }
        return false
    }

    func checkHosting() {
        guard !screensAsleep, !sessionLocked, Date() >= watchdogGraceUntil,
              NSEvent.pressedMouseButtons == 0 else {
            parkedStreak = 0
            return
        }
        guard itemsLookOrphaned() else {
            parkedStreak = 0
            return
        }
        parkedStreak += 1
        guard parkedStreak >= 3 else { return }
        parkedStreak = 0
        if Date().timeIntervalSince(lastHostingRecoveryAt) > 24 * 3600 {
            hostingRecoveryAttempts = 0
        }
        lastHostingRecoveryAt = Date()
        if hostingRecoveryAttempts < 2 {
            hostingRecoveryAttempts += 1
            recreateStatusItems()
        } else if !repairAlertShown {
            repairAlertShown = true
            showRepairAlert()
        }
    }

    func showRepairAlert() {
        let lastAlertKey = "MenuBarBuddy.lastRepairAlertAt"
        let last = UserDefaults.standard.double(forKey: lastAlertKey)
        if last > 0, Date().timeIntervalSince1970 - last < 20 * 3600 {
            NSLog("MenuBarBuddy: watchdog: suppressing repair alert (shown recently)")
            return
        }
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: lastAlertKey)
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.messageText = "MenuBarBuddy's icons are being blocked"
        alert.informativeText = "macOS blocked this copy of the app after an unclean shutdown. Repair re-registers the app under a fresh identity and relaunches it. Your settings and icon positions are kept."
        alert.addButton(withTitle: "Repair and Relaunch")
        alert.addButton(withTitle: "Later")
        let response = alert.runModal()
        NSApp.setActivationPolicy(.accessory)
        if response == .alertFirstButtonReturn {
            performSelfRepair()
        }
    }

    func performSelfRepair() {
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        let bundlePath = Bundle.main.bundlePath
        let plistPath = bundlePath + "/Contents/Info.plist"
        guard let data = FileManager.default.contents(atPath: plistPath),
              var plist = (try? PropertyListSerialization.propertyList(from: data, options: [], format: nil)) as? [String: Any] else {
            NSLog("MenuBarBuddy: self-repair failed to read Info.plist")
            return
        }
        plist["CFBundleIdentifier"] = SettingsStore.nextBundleID(after: bundleID)
        guard let output = try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0),
              (try? output.write(to: URL(fileURLWithPath: plistPath))) != nil else {
            NSLog("MenuBarBuddy: self-repair failed to write Info.plist")
            return
        }
        let script = "sleep 1; /usr/bin/codesign --force -s - \"\(bundlePath)\"; sleep 1; /usr/bin/open \"\(bundlePath)\""
        let relauncher = Process()
        relauncher.launchPath = "/bin/sh"
        relauncher.arguments = ["-c", script]
        try? relauncher.run()
        NSApp.terminate(nil)
    }
}
