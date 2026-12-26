import AppKit
import SwiftUI
import HotKey
import ServiceManagement
import ExceptionShield
import CoreImage

extension AppDelegate {

    // MARK: - Lifecycle hardening

    func terminateIfDuplicateInstance() {
        guard let bundleID = Bundle.main.bundleIdentifier else { return }
        let myPID = ProcessInfo.processInfo.processIdentifier
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
            .filter { $0.processIdentifier != myPID }
        if !others.isEmpty {
            NSApp.terminate(nil)
        }
    }

    func setupSignalHandlers() {
        signal(SIGTERM, SIG_IGN)
        signal(SIGINT, SIG_IGN)
        sigtermSource = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        sigtermSource?.setEventHandler { [weak self] in self?.quitApp() }
        sigtermSource?.resume()
        sigintSource = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
        sigintSource?.setEventHandler { [weak self] in self?.quitApp() }
        sigintSource?.resume()
    }

    // MARK: - Start at Login

    var startAtLoginEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    func reassertStartAtLogin() {
        guard UserDefaults.standard.bool(forKey: "MenuBarBuddy.startAtLogin"),
              !startAtLoginEnabled else { return }
        try? SMAppService.mainApp.register()
    }

    @objc func toggleStartAtLogin() {
        do {
            if startAtLoginEnabled {
                try SMAppService.mainApp.unregister()
                UserDefaults.standard.set(false, forKey: "MenuBarBuddy.startAtLogin")
            } else {
                try SMAppService.mainApp.register()
                UserDefaults.standard.set(true, forKey: "MenuBarBuddy.startAtLogin")
            }
        } catch {
            NSLog("MenuBarBuddy: Start at Login toggle failed: \(error)")
        }
        startAtLoginMenuItem?.state = startAtLoginEnabled ? .on : .off
    }

    // MARK: - Show Lines / System Items toggles

    @objc func toggleShowLines() {
        showSeparatorLines = !showSeparatorLines
        showLinesMenuItem?.state = showSeparatorLines ? .on : .off
        updateSeparatorVisibility()
    }

    @objc func toggleHideClock() {
        hideSystemClock = !hideSystemClock
        hideClockMenuItem?.state = hideSystemClock ? .on : .off
    }

    @objc func toggleHideCC() {
        hideControlCenter = !hideControlCenter
        hideCCMenuItem?.state = hideControlCenter ? .on : .off
    }

    // MARK: - Group persistence

    func saveGroups() {
        let dicts = groups.map { ["name": $0.name, "hex": $0.color.hexString] }
        UserDefaults.standard.set(dicts, forKey: "MenuBarBuddy.groups")
    }

    func loadGroups() -> [CollapseGroup] {
        guard let saved = UserDefaults.standard.array(forKey: "MenuBarBuddy.groups") as? [[String: String]] else {
            return CollapseGroup.defaults
        }
        let loaded = saved.compactMap { d -> CollapseGroup? in
            guard let name = d["name"],
                  let hex = d["hex"],
                  let color = NSColor(hexString: hex) else { return nil }
            return CollapseGroup(color: color, name: name)
        }
        return loaded.isEmpty ? CollapseGroup.defaults : loaded
    }

    // Clock = com.apple.MenuBarAgent, CC = com.apple.controlcenter.
    // We hide them by omitting their bundle IDs from allowedBundleIdentifiers;
    // allowedSystemItems is always unrestricted (empty = all system items shown).
    static let clockBundleID = "com.apple.MenuBarAgent"
    static let ccBundleID    = "com.apple.controlcenter"
}
