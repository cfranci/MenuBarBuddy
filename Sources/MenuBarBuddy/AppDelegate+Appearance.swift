import AppKit
import SwiftUI
import HotKey
import ServiceManagement
import ExceptionShield
import CoreImage

extension AppDelegate {

    // MARK: - Appearance

    var rainbowEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: "MenuBarBuddy.rainbowDot") }
        set { UserDefaults.standard.set(newValue, forKey: "MenuBarBuddy.rainbowDot") }
    }

    var dotStyle: DotStyle {
        get {
            if let raw = UserDefaults.standard.string(forKey: "MenuBarBuddy.dotStyle"),
               let style = DotStyle(rawValue: raw) {
                return style
            }
            return rainbowEnabled ? .rainbow : .classic
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: "MenuBarBuddy.dotStyle")
            rainbowEnabled = newValue != .classic
        }
    }

    var dotMotions: Set<DotMotion> {
        get {
            guard let raw = UserDefaults.standard.string(forKey: "MenuBarBuddy.dotMotion") else { return [.wave] }
            return Set(raw.split(separator: ",").compactMap { DotMotion(rawValue: String($0)) })
        }
        set {
            UserDefaults.standard.set(newValue.map(\.rawValue).sorted().joined(separator: ","),
                                      forKey: "MenuBarBuddy.dotMotion")
        }
    }

    var dotSpeed: DotSpeed {
        get {
            guard let raw = UserDefaults.standard.string(forKey: "MenuBarBuddy.dotSpeed"),
                  let speed = DotSpeed(rawValue: raw) else { return .normal }
            return speed
        }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: "MenuBarBuddy.dotSpeed") }
    }

    var customDotHue: CGFloat {
        get {
            let saved = UserDefaults.standard.double(forKey: "MenuBarBuddy.customDotHue")
            return saved > 0 ? CGFloat(saved) : 0.75
        }
        set { UserDefaults.standard.set(Double(newValue), forKey: "MenuBarBuddy.customDotHue") }
    }

    func startRainbowIfNeeded() {
        guard rainbowTimer == nil else { return }
        colorAnimTimer?.invalidate()
        colorAnimTimer = nil
        rainbowTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            self?.rainbowTick()
        }
    }

    func stopRainbow() {
        rainbowTimer?.invalidate()
        rainbowTimer = nil
    }

    func rainbowTick() {
        let speed = dotSpeed.multiplier
        let style = dotStyle
        rainbowHue = (rainbowHue + speed * 0.05 / 8.0).truncatingRemainder(dividingBy: 1.0)
        palettePhase = (palettePhase + speed * 0.05 * 2 * .pi / 10).truncatingRemainder(dividingBy: 2 * .pi)
        let target: CGFloat = (!isCollapsed || mouseInMenuBar) ? 1.0 : 0.0
        let step: CGFloat = 0.06
        if currentDotAlpha < target {
            currentDotAlpha = min(currentDotAlpha + step, target)
        } else if currentDotAlpha > target {
            currentDotAlpha = max(currentDotAlpha - step, target)
        }
        let saturation = 0.15 + 0.75 * currentDotAlpha
        let brightness = 0.55 + 0.45 * currentDotAlpha
        rainbowWavePhase = (rainbowWavePhase + speed * 0.05 * 2 * .pi / 4).truncatingRemainder(dividingBy: 2 * .pi)

        let topHue: CGFloat
        let bottomHue: CGFloat
        switch style {
        case .rainbow:
            topHue = rainbowHue
            bottomHue = (rainbowHue + 0.33).truncatingRemainder(dividingBy: 1.0)
        case .custom:
            let base = customDotHue
            topHue = (base + 0.03 * sin(palettePhase) + 1).truncatingRemainder(dividingBy: 1.0)
            bottomHue = (base + 0.08 + 1).truncatingRemainder(dividingBy: 1.0)
        default:
            let p = style.palette
            topHue = (p.base + p.drift * sin(palettePhase) + 1).truncatingRemainder(dividingBy: 1.0)
            bottomHue = (topHue + p.offset).truncatingRemainder(dividingBy: 1.0)
        }
        let topColor = NSColor(hue: topHue, saturation: saturation, brightness: brightness, alpha: 1.0)
        let bottomColor = NSColor(hue: bottomHue, saturation: saturation, brightness: brightness, alpha: 1.0)
        toggleItem.button?.image = makeStyledDotImage(topColor: topColor, bottomColor: bottomColor,
                                                      wavePhase: rainbowWavePhase, motions: dotMotions)
    }

    @objc func selectDotStyle(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let style = DotStyle(rawValue: raw) else { return }
        if style == .custom { openCustomColorPanel() }
        dotStyle = style
        refreshAppearanceMenu()
        updateDotColor()
    }

    @objc func selectDotMotion(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let motion = DotMotion(rawValue: raw) else { return }
        var set = dotMotions
        if set.contains(motion) { set.remove(motion) } else { set.insert(motion) }
        dotMotions = set
        refreshAppearanceMenu()
        updateDotColor()
    }

    @objc func selectDotSpeed(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let speed = DotSpeed(rawValue: raw) else { return }
        dotSpeed = speed
        refreshAppearanceMenu()
        updateDotColor()
    }

    func openCustomColorPanel() {
        let panel = NSColorPanel.shared
        panel.showsAlpha = false
        panel.mode = .wheel
        panel.color = NSColor(hue: customDotHue, saturation: 0.9, brightness: 1.0, alpha: 1.0)
        panel.setTarget(self)
        panel.setAction(#selector(customColorChanged(_:)))
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
    }

    @objc func customColorChanged(_ sender: NSColorPanel) {
        guard let color = sender.color.usingColorSpace(.deviceRGB) else { return }
        var hue: CGFloat = 0, sat: CGFloat = 0, bri: CGFloat = 0, alpha: CGFloat = 0
        color.getHue(&hue, saturation: &sat, brightness: &bri, alpha: &alpha)
        customDotHue = hue
        if dotStyle != .custom {
            dotStyle = .custom
            refreshAppearanceMenu()
        }
        updateDotColor()
    }

    func updateDotColor() {
        if dotStyle != .classic {
            startRainbowIfNeeded()
            return
        }
        stopRainbow()
        let shouldBeActive = !isCollapsed || mouseInMenuBar
        targetDotAlpha = shouldBeActive ? 1.0 : 0.0

        if colorAnimTimer == nil {
            colorAnimTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] timer in
                guard let self = self else { timer.invalidate(); return }
                let step: CGFloat = 0.04
                if self.currentDotAlpha < self.targetDotAlpha {
                    self.currentDotAlpha = min(self.currentDotAlpha + step, self.targetDotAlpha)
                } else if self.currentDotAlpha > self.targetDotAlpha {
                    self.currentDotAlpha = max(self.currentDotAlpha - step, self.targetDotAlpha)
                }
                let active = self.activeDotColor
                let r = self.grayColor.redComponent   + (active.redComponent   - self.grayColor.redComponent)   * self.currentDotAlpha
                let g = self.grayColor.greenComponent + (active.greenComponent - self.grayColor.greenComponent) * self.currentDotAlpha
                let b = self.grayColor.blueComponent  + (active.blueComponent  - self.grayColor.blueComponent)  * self.currentDotAlpha
                let blended = NSColor(red: r, green: g, blue: b, alpha: 1.0)
                self.toggleItem.button?.image = self.makeDotImage(color: blended)

                if self.currentDotAlpha == self.targetDotAlpha {
                    timer.invalidate()
                    self.colorAnimTimer = nil
                }
            }
        }
    }
}
