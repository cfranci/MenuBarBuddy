import AppKit
import SwiftUI
import HotKey
import ServiceManagement
import ExceptionShield
import CoreImage

extension AppDelegate {

    // MARK: - Debug test harness (--test-collapse)

    func dumpStatusWindows(_ tag: String) {
        guard let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] else { return }
        let items = list.filter { ($0[kCGWindowLayer as String] as? Int) == 25 }
            .compactMap { w -> String? in
                guard let b = w[kCGWindowBounds as String] as? [String: CGFloat] else { return nil }
                let owner = w[kCGWindowOwnerName as String] as? String ?? "?"
                return "\(owner)@x=\(Int(b["X"] ?? -1)),w=\(Int(b["Width"] ?? -1))"
            }
            .sorted()
        print("TEST[\(tag)] status windows: \(items.joined(separator: " | "))")
    }

    func runCollapseTest() {
        setbuf(stdout, nil)
        let lengths: [CGFloat] = [12, 100, 500, 1000, 2000, 5000, 10000]
        print("TEST: macOS \(ProcessInfo.processInfo.operatingSystemVersionString)")
        print("TEST: screen visibleFrame width = \(NSScreen.main?.visibleFrame.width ?? -1)")
        dumpStatusWindows("baseline")
        let sep = separatorItems[0]
        var delay: TimeInterval = 2
        for len in lengths {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [self] in
                sep.button?.attributedTitle = NSAttributedString(string: "")
                sep.length = len
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [self] in
                    let readback = sep.length
                    let frame = sep.button?.window?.frame ?? .zero
                    print("TEST: set=\(Int(len)) readback=\(Int(readback)) windowFrame=x:\(Int(frame.origin.x)) w:\(Int(frame.width))")
                    dumpStatusWindows("len\(Int(len))")
                }
            }
            delay += 1.2
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay + 1) { [self] in
            print("TEST: done")
            quitApp()
        }
    }

    func updateCollapseLength() {
        let screenWidth = NSScreen.main?.visibleFrame.width ?? 1728
        collapseLength = min(10_000, max(500, screenWidth * 2.5 * CGFloat(settingsStore.pushMultiplier)))
    }

    @objc func screenChanged() {
        updateCollapseLength()
        deferWatchdog(seconds: 60)
    }

    func setupWatchdogSuppression() {
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(self, selector: #selector(screensDidSleep),
                              name: NSWorkspace.screensDidSleepNotification, object: nil)
        workspace.addObserver(self, selector: #selector(screensDidWake),
                              name: NSWorkspace.screensDidWakeNotification, object: nil)
        workspace.addObserver(self, selector: #selector(screensDidWake),
                              name: NSWorkspace.didWakeNotification, object: nil)
        let dist = DistributedNotificationCenter.default()
        dist.addObserver(self, selector: #selector(sessionLockedNotification),
                         name: NSNotification.Name("com.apple.screenIsLocked"), object: nil)
        dist.addObserver(self, selector: #selector(sessionUnlockedNotification),
                         name: NSNotification.Name("com.apple.screenIsUnlocked"), object: nil)
    }

    func deferWatchdog(seconds: TimeInterval) {
        watchdogGraceUntil = max(watchdogGraceUntil, Date().addingTimeInterval(seconds))
        parkedStreak = 0
        misorderStreak = 0
    }

    @objc func screensDidSleep() { screensAsleep = true; parkedStreak = 0 }
    @objc func screensDidWake()  { screensAsleep = false; deferWatchdog(seconds: 60) }
    @objc func sessionLockedNotification()   { sessionLocked = true; parkedStreak = 0 }
    @objc func sessionUnlockedNotification() { sessionLocked = false; deferWatchdog(seconds: 30) }

    func setupHotKey() {
        hotKey = HotKey(key: .space, modifiers: [.control, .option])
        hotKey?.keyDownHandler = { [weak self] in
            self?.toggleMenuBar()
        }
    }
}
