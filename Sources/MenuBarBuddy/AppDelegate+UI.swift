import AppKit
import SwiftUI
import HotKey
import ServiceManagement
import ExceptionShield
import CoreImage

extension AppDelegate {

    // MARK: - Mouse Tracking

    func setupMouseTracking() {
        mouseTimer = Timer.scheduledTimer(withTimeInterval: 0.15, repeats: true) { [weak self] _ in
            self?.pollMouseLocation()
        }
    }

    func pollMouseLocation() {
        let mouseLocation = NSEvent.mouseLocation
        guard let screen = NSScreen.main else { return }
        let menuBarBottom = screen.visibleFrame.maxY - 25
        let inMenuBar = mouseLocation.y >= menuBarBottom
        if inMenuBar != mouseInMenuBar {
            mouseInMenuBar = inMenuBar
            updateDotColor()
        }

        pollTick += 1
        if pollTick % 20 == 0 { checkLayoutOrder() }
        if pollTick % 34 == 0 { checkHosting() }
    }

    func checkLayoutOrder() {
        guard !isCollapsed, NSEvent.pressedMouseButtons == 0 else {
            misorderStreak = 0
            return
        }
        if layoutIsSafeToCollapse {
            misorderStreak = 0
        } else {
            misorderStreak += 1
            if misorderStreak >= 2 {
                misorderStreak = 0
                healLayout()
            }
        }
    }

    // MARK: - UI Setup

    func setupUI() {
        let defaults = UserDefaults.standard
        // Seed toggle position
        if defaults.object(forKey: togglePositionKey) == nil {
            defaults.set(inheritedPosition(named: togglePositionKey, legacyKey: "NSStatusItem Preferred Position Item-0") ?? 230,
                         forKey: togglePositionKey)
        }
        // Seed separator positions (first launch only). Use wide spread so
        // separators land in the app-icon zone, not crammed near the toggle.
        // sep0 = leftmost (all icons), sep1 = middle split, sep2 = right split.
        let sepKeys: [(String, Double, String?)] = [
            (sep0PositionKey, 2000, "NSStatusItem Preferred Position mbb3-separator"),
            (sep1PositionKey, 1200, nil),
            (sep2PositionKey, 500,  nil),
        ]
        for (key, defaultVal, legacyKey) in sepKeys {
            if defaults.object(forKey: key) == nil {
                var inherited: Double? = nil
                if let lk = legacyKey {
                    inherited = inheritedPosition(named: lk, legacyKey: "NSStatusItem Preferred Position Item-1")
                    // If the inherited position is too small (< 400) it was from the
                    // old single-sep setup near the toggle — ignore it.
                    if let v = inherited, v < 400 { inherited = nil }
                }
                defaults.set(inherited ?? defaultVal, forKey: key)
            }
        }
        defaults.synchronize()
        normalizeSavedPositions()
        bindStatusItems()
    }

    func bindStatusItems() {
        let defaults = UserDefaults.standard
        let sepNames = ["mbb3-sep-0", "mbb3-sep-1", "mbb3-sep-2"]

        defaults.removeObject(forKey: "NSStatusItem VisibleCC mbb3-toggle")
        for name in sepNames {
            defaults.removeObject(forKey: "NSStatusItem VisibleCC \(name)")
        }

        toggleItem.isVisible = true
        toggleItem.autosaveName = "mbb3-toggle"

        for (i, item) in separatorItems.enumerated() {
            item.autosaveName = i < sepNames.count ? sepNames[i] : "mbb3-sep-\(i)"
            item.isVisible = true
        }

        configureToggleButton()
        for (i, item) in separatorItems.enumerated() {
            configureSeparatorItem(item, at: i)
        }

        safelySetLength(expandedLength, on: separatorItems[0])
        updateSeparatorVisibility()
        updateDotColor()
    }

    func recreateStatusItems() {
        NSLog("MenuBarBuddy: recreating status items (hosting watchdog)")
        NSStatusBar.system.removeStatusItem(toggleItem)
        for item in separatorItems { NSStatusBar.system.removeStatusItem(item) }
        separatorItems = []

        toggleItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        for _ in 0..<groups.count {
            separatorItems.insert(NSStatusBar.system.statusItem(withLength: 1), at: 0)
        }
        bindStatusItems()
    }

    func configureToggleButton() {
        guard let button = toggleItem.button else { return }
        button.image = makeDotImage(color: grayColor)
        button.imagePosition = .imageOnly
        button.title = ""
        button.target = self
        button.action = #selector(toggleItemClicked(_:))
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    func configureSeparatorItem(_ item: NSStatusItem, at index: Int) {
        guard let button = item.button else { return }
        button.title = ""
        button.imagePosition = .imageOnly
        button.target = self
        button.action = #selector(separatorClicked)
        button.sendAction(on: [.leftMouseUp])
    }

    // Separators sorted leftmost-to-rightmost by their actual screen x position.
    // Falls back to ascending array-index order if windows aren't ready yet.
    func physicallyOrderedSeparators() -> [(index: Int, item: NSStatusItem)] {
        let pairs = separatorItems.enumerated().map { (index: $0.offset, item: $0.element) }
        guard pairs.allSatisfy({ $0.item.button?.window != nil }) else { return pairs }
        return pairs.sorted { $0.item.button!.window!.frame.minX < $1.item.button!.window!.frame.minX }
    }

    // Rerender all visible separators according to currentStep
    func updateSeparatorVisibility() {
        // Step 1: mark hidden / visible
        var visible: [(index: Int, item: NSStatusItem)] = []
        for (i, item) in separatorItems.enumerated() {
            let hide = i < currentStep || (currentStep == 0 && (!showSeparatorLines || i == 0))
            item.isVisible = !hide
            if !hide { visible.append((index: i, item: item)) }
        }
        guard !visible.isEmpty else { return }

        // Step 2: sort by physical left-to-right position so rendering matches the bar
        if visible.allSatisfy({ $0.item.button?.window != nil }) {
            visible.sort { $0.item.button!.window!.frame.minX < $1.item.button!.window!.frame.minX }
        }

        // Step 3: render
        // Single | ONLY when collapsed and this is the physically-leftmost visible sep
        // (marks the hidden-to-visible boundary). In expanded state all show ||.
        for (rank, (i, item)) in visible.enumerated() {
            if rank == 0 && currentStep > 0 {
                // Leftmost visible while collapsed → boundary marker
                item.button?.image = makeLeftSeparatorImage(color: groups[i].color)
                item.length = 8
            } else {
                // Double || — sep i sits between group (i-1) and group i logically
                let leftColorIdx = i > 0 ? i - 1 : 0
                item.button?.image = makeDoubleSeparatorImage(
                    leftColor: groups[leftColorIdx].color,
                    rightColor: groups[i].color
                )
                item.length = 12
            }
            item.button?.imagePosition = .imageOnly
            item.button?.title = ""
        }
    }

    func setupContextMenu() {
        contextMenu = NSMenu()
        updateContextMenuTitle()

        contextMenu.addItem(NSMenuItem.separator())

        let settingsMenuItem = NSMenuItem(title: "Choose Icons...", action: #selector(openSettings), keyEquivalent: "")
        settingsMenuItem.target = self
        contextMenu.addItem(settingsMenuItem)

        let hotkeyLabel = NSMenuItem(title: "Hotkey: Ctrl+Opt+Space", action: nil, keyEquivalent: "")
        hotkeyLabel.isEnabled = false
        contextMenu.addItem(hotkeyLabel)

        let loginItem = NSMenuItem(title: "Start at Login", action: #selector(toggleStartAtLogin), keyEquivalent: "")
        loginItem.target = self
        loginItem.state = startAtLoginEnabled ? .on : .off
        contextMenu.addItem(loginItem)
        startAtLoginMenuItem = loginItem

        let showLinesItem = NSMenuItem(title: "Show Lines", action: #selector(toggleShowLines), keyEquivalent: "")
        showLinesItem.target = self
        showLinesItem.state = showSeparatorLines ? .on : .off
        contextMenu.addItem(showLinesItem)
        showLinesMenuItem = showLinesItem

        let systemItem = NSMenuItem(title: "System Items", action: nil, keyEquivalent: "")
        let systemMenu = NSMenu()
        let clockItem = NSMenuItem(title: "Hide Clock", action: #selector(toggleHideClock), keyEquivalent: "")
        clockItem.target = self
        clockItem.state = hideSystemClock ? .on : .off
        systemMenu.addItem(clockItem)
        hideClockMenuItem = clockItem
        let ccItem = NSMenuItem(title: "Hide Control Center", action: #selector(toggleHideCC), keyEquivalent: "")
        ccItem.target = self
        ccItem.state = hideControlCenter ? .on : .off
        systemMenu.addItem(ccItem)
        hideCCMenuItem = ccItem
        systemItem.submenu = systemMenu
        contextMenu.addItem(systemItem)

        let appearanceItem = NSMenuItem(title: "Appearance", action: nil, keyEquivalent: "")
        let submenu = NSMenu()
        func addHeader(_ title: String) {
            let header = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            header.isEnabled = false
            submenu.addItem(header)
        }
        addHeader("Style")
        for style in DotStyle.allCases {
            let item = NSMenuItem(title: style.title, action: #selector(selectDotStyle(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = style.rawValue
            submenu.addItem(item)
        }
        submenu.addItem(NSMenuItem.separator())
        addHeader("Motion — stack any")
        for motion in DotMotion.allCases {
            let item = NSMenuItem(title: motion.title, action: #selector(selectDotMotion(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = motion.rawValue
            submenu.addItem(item)
        }
        submenu.addItem(NSMenuItem.separator())
        addHeader("Speed")
        for speed in DotSpeed.allCases {
            let item = NSMenuItem(title: speed.title, action: #selector(selectDotSpeed(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = speed.rawValue
            submenu.addItem(item)
        }
        appearanceItem.submenu = submenu
        contextMenu.addItem(appearanceItem)
        appearanceMenu = submenu
        refreshAppearanceMenu()

        contextMenu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Quit MenuBarBuddy", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        contextMenu.addItem(quitItem)
    }

    func refreshAppearanceMenu() {
        guard let submenu = appearanceMenu else { return }
        for item in submenu.items {
            guard let raw = item.representedObject as? String else { continue }
            let isOn: Bool
            switch item.action {
            case #selector(selectDotStyle(_:)):  isOn = raw == dotStyle.rawValue
            case #selector(selectDotMotion(_:)): isOn = DotMotion(rawValue: raw).map(dotMotions.contains) ?? false
            case #selector(selectDotSpeed(_:)):  isOn = raw == dotSpeed.rawValue
            default: isOn = false
            }
            item.state = isOn ? .on : .off
        }
    }

    func updateContextMenuTitle() {
        let title: String
        if currentStep == 0 {
            title = "Hide Menu Bar"
        } else if currentStep < groups.count {
            title = "Hide More"
        } else {
            title = "Expand Menu Bar"
        }
        if contextMenu.items.isEmpty {
            let item = NSMenuItem(title: title, action: #selector(toggleMenuBarAction), keyEquivalent: "")
            item.target = self
            contextMenu.insertItem(item, at: 0)
        } else {
            contextMenu.items[0].title = title
        }
    }

    @objc func toggleItemClicked(_ sender: Any?) {
        let isRightClick = NSApp.currentEvent?.type == .rightMouseUp
        if isRightClick {
            updateContextMenuTitle()
            startAtLoginMenuItem?.state = startAtLoginEnabled ? .on : .off
            showLinesMenuItem?.state = showSeparatorLines ? .on : .off
            hideClockMenuItem?.state = hideSystemClock ? .on : .off
            hideCCMenuItem?.state = hideControlCenter ? .on : .off
            refreshAppearanceMenu()
            toggleItem.menu = contextMenu
            toggleItem.button?.performClick(nil)
            toggleItem.menu = nil
        } else {
            toggleMenuBar()
        }
    }

    @objc func toggleMenuBarAction() { toggleMenuBar() }

    @objc func separatorClicked() {
        if isCollapsed { expandMenuBar() }
    }
}
