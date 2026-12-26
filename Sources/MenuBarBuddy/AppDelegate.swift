import AppKit
import SwiftUI
import HotKey
import ServiceManagement
import ExceptionShield
import CoreImage

// MARK: - AppDelegate

class AppDelegate: NSObject, NSApplicationDelegate {

    // Status items — created in applicationDidFinishLaunching in order:
    // toggleItem (1st = rightmost), then separators rightmost-first so that
    // separatorItems[0] ends up leftmost in the menu bar.
    var toggleItem: NSStatusItem!
    var separatorItems: [NSStatusItem] = []

    // Multi-group collapse state
    // currentStep = 0: fully expanded
    // currentStep = k (1..N): groups 0..(k-1) are hidden
    // currentStep = N: all groups hidden (nuclear)
    var currentStep: Int = 0
    var groups: [CollapseGroup] = []
    var lastPressTime: Date = .distantPast
    var lastClickTime: Date = .distantPast
    let cycleTimeoutSeconds: TimeInterval = 60.0

    var settingsWindow: NSWindow?
    var contextMenu: NSMenu!
    var startAtLoginMenuItem: NSMenuItem?
    var appearanceMenu: NSMenu?
    var rainbowTimer: Timer?
    var rainbowHue: CGFloat = 0.45
    var rainbowWavePhase: CGFloat = 0
    var palettePhase: CGFloat = 0
    var hotKey: HotKey?
    var mouseMonitor: Any?
    var mouseTimer: Timer?
    var colorAnimTimer: Timer?
    var collapseStepTimer: Timer?
    var coverPanel: NSPanel?
    let barHider = MBBarHider()

    var currentDotAlpha: CGFloat = 0.0
    var targetDotAlpha: CGFloat = 0.0
    var sigtermSource: DispatchSourceSignal?
    var sigintSource: DispatchSourceSignal?

    var pollTick = 0
    var misorderStreak = 0
    var parkedStreak = 0
    var hostingRecoveryAttempts = 0
    var repairAlertShown = false
    var watchdogGraceUntil = Date.distantPast
    var screensAsleep = false
    var sessionLocked = false
    var lastHostingRecoveryAt = Date.distantPast

    let settingsStore = SettingsStore.shared
    var collapseLength: CGFloat = 2000
    let expandedLength: CGFloat = 12

    // Position keys — distances from screen right edge
    let togglePositionKey   = "NSStatusItem Preferred Position mbb3-toggle"
    let sep0PositionKey     = "NSStatusItem Preferred Position mbb3-sep-0"
    let sep1PositionKey     = "NSStatusItem Preferred Position mbb3-sep-1"
    let sep2PositionKey     = "NSStatusItem Preferred Position mbb3-sep-2"

    // Dot colors (classic mode)
    let grayColor = NSColor(red: 0.45, green: 0.45, blue: 0.45, alpha: 1.0)
    var mouseInMenuBar = false

    var isCollapsed: Bool { currentStep > 0 }

    var showSeparatorLines: Bool {
        get {
            return UserDefaults.standard.object(forKey: "MenuBarBuddy.showLines") == nil
                ? true
                : UserDefaults.standard.bool(forKey: "MenuBarBuddy.showLines")
        }
        set { UserDefaults.standard.set(newValue, forKey: "MenuBarBuddy.showLines") }
    }
    var hideSystemClock: Bool {
        get { UserDefaults.standard.bool(forKey: "MenuBarBuddy.hideSystemClock") }
        set { UserDefaults.standard.set(newValue, forKey: "MenuBarBuddy.hideSystemClock") }
    }
    var hideControlCenter: Bool {
        get { UserDefaults.standard.bool(forKey: "MenuBarBuddy.hideControlCenter") }
        set { UserDefaults.standard.set(newValue, forKey: "MenuBarBuddy.hideControlCenter") }
    }
    var showLinesMenuItem: NSMenuItem?
    var hideClockMenuItem: NSMenuItem?
    var hideCCMenuItem: NSMenuItem?

    // The rightmost group's color drives the dot in classic mode
    var activeDotColor: NSColor {
        groups.last?.color ?? NSColor(red: 120/255, green: 230/255, blue: 200/255, alpha: 1.0)
    }

    // MARK: - Launch

    func applicationDidFinishLaunching(_ notification: Notification) {
        applyEnvironmentIcon()
        terminateIfDuplicateInstance()

        // Request Accessibility access so we can read menu bar item positions
        // via AXUIElement (kAXExtrasMenuBarAttribute). Without this, partial
        // collapses fall back to allowing all apps (groups don't hide selectively).
        mbbLog("MBB launch: AXIsProcessTrusted=\(AXIsProcessTrusted())")
        if !AXIsProcessTrusted() {
            let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
            AXIsProcessTrustedWithOptions(opts)
        }

        groups = loadGroups()
        if UserDefaults.standard.array(forKey: "MenuBarBuddy.groups") == nil {
            saveGroups()
        }

        // Create status items in the correct order: toggle first (rightmost),
        // then separators rightmost-to-leftmost (using insert-at-0 so
        // separatorItems[0] = leftmost, separatorItems[N-1] = rightmost).
        toggleItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        for _ in 0..<groups.count {
            separatorItems.insert(NSStatusBar.system.statusItem(withLength: 1), at: 0)
        }

        updateCollapseLength()
        setupUI()
        setupContextMenu()
        setupHotKey()
        setupMouseTracking()
        setupSignalHandlers()
        reassertStartAtLogin()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(screenChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )
        setupWatchdogSuppression()

        if CommandLine.arguments.contains("--force-repair") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [self] in
                performSelfRepair()
            }
        }
        if CommandLine.arguments.contains("--test-collapse") {
            runCollapseTest()
        }
        if CommandLine.arguments.contains("--test-bounce") {
            setbuf(stdout, nil)
            func report(_ tag: String) {
                let tf = toggleItem.button?.window?.frame ?? .zero
                let sf = separatorItems.first?.button?.window?.frame ?? .zero
                print("\(tag) toggle=\(Int(tf.origin.x)),\(Int(tf.origin.y)) \(Int(tf.width))w separ=\(Int(sf.origin.x)),\(Int(sf.origin.y)) \(Int(sf.width))w")
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { [self] in
                report("before-bounce:")
                toggleItem.isVisible = false
                for item in separatorItems { item.isVisible = false }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [self] in
                    toggleItem.isVisible = true
                    for item in separatorItems { item.isVisible = true }
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [self] in
                report("after-bounce:")
                quitApp()
            }
        }
        if CommandLine.arguments.contains("--rainbow-debug") {
            setbuf(stdout, nil)
            var tick = 0
            Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [self] _ in
                tick += 1
                print("t+\(tick)s rainbowOn=\(rainbowEnabled) timer=\(rainbowTimer != nil) collapsed=\(isCollapsed) mouseInBar=\(mouseInMenuBar) alpha=\(String(format: "%.2f", currentDotAlpha)) hue=\(String(format: "%.2f", rainbowHue)) len=\(Int(separatorItems.first?.length ?? 0))")
                if tick >= 12 { quitApp() }
            }
        }
        if CommandLine.arguments.contains("--dump-state") {
            setbuf(stdout, nil)
            var tick = 0
            Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [self] _ in
                tick += 1
                let tf = toggleItem.button?.window?.frame ?? .zero
                let sf = separatorItems.first?.button?.window?.frame ?? .zero
                print("t+\(tick)s toggle: vis=\(toggleItem.isVisible) len=\(Int(toggleItem.length)) frame=\(Int(tf.origin.x)),\(Int(tf.origin.y)) \(Int(tf.width))x\(Int(tf.height))")
                print("t+\(tick)s sep[0]: vis=\(separatorItems.first?.isVisible ?? false) len=\(Int(separatorItems.first?.length ?? 0)) frame=\(Int(sf.origin.x)),\(Int(sf.origin.y)) \(Int(sf.width))x\(Int(sf.height))")
                if tick >= 5 { quitApp() }
            }
        }
        if CommandLine.arguments.contains("--test-visual") {
            setbuf(stdout, nil)
            print("TEST: launched, collapsing in 4s")
            DispatchQueue.main.asyncAfter(deadline: .now() + 4) { [self] in
                collapseMenuBar(step: 1)
                print("TEST: collapse started, len=\(Int(separatorItems.first?.length ?? 0))")
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [self] in
                let frame = separatorItems.first?.button?.window?.frame ?? .zero
                print("TEST: collapsed frame=\(frame) isCollapsed=\(isCollapsed) step=\(currentStep)")
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 12) { [self] in
                expandMenuBar()
                print("TEST: expanded")
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 16) { [self] in
                print("TEST: done")
                quitApp()
            }
        }
    }


    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if isCollapsed { expandMenuBar() }
        return .terminateNow
    }
}
