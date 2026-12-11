// StickyDock — keeps the macOS Dock on one display.
//
// The Dock moves to another display when the cursor hits that display's
// Dock edge (usually the bottom). StickyDock installs a mouse event tap and
// keeps the cursor one point short of that edge on every display except the
// chosen one, so the Dock never gets the signal to move.

import Cocoa
import ApplicationServices
import ServiceManagement

// MARK: - Display helpers

struct Display {
    let id: CGDirectDisplayID
    let bounds: CGRect   // global coordinates, origin top-left of the primary display
    let name: String
    let uuid: String
}

func activeDisplays() -> [Display] {
    var count: UInt32 = 0
    CGGetActiveDisplayList(0, nil, &count)
    var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
    CGGetActiveDisplayList(count, &ids, &count)

    var names: [CGDirectDisplayID: String] = [:]
    for screen in NSScreen.screens {
        if let n = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber {
            names[n.uint32Value] = screen.localizedName
        }
    }
    return ids.prefix(Int(count)).map { id in
        Display(id: id,
                bounds: CGDisplayBounds(id),
                name: names[id] ?? "Display \(id)",
                uuid: displayUUID(id) ?? "\(id)")
    }
}

func displayUUID(_ id: CGDirectDisplayID) -> String? {
    guard let uuid = CGDisplayCreateUUIDFromDisplayID(id)?.takeRetainedValue() else { return nil }
    return CFUUIDCreateString(nil, uuid) as String?
}

enum DockEdge { case bottom, left, right }

func dockEdge() -> DockEdge {
    let value = CFPreferencesCopyAppValue("orientation" as CFString, "com.apple.dock" as CFString) as? String
    switch value {
    case "left": return .left
    case "right": return .right
    default: return .bottom
    }
}

/// Best guess at the display that currently holds the Dock: the screen whose
/// visible frame is inset on the Dock side. Doesn't work with auto-hide on, so
/// it falls back to the primary display.
func displayCurrentlyHoldingDock() -> CGDirectDisplayID {
    let edge = dockEdge()
    for screen in NSScreen.screens {
        let f = screen.frame, v = screen.visibleFrame
        let inset: CGFloat
        switch edge {
        case .bottom: inset = v.minY - f.minY
        case .left: inset = v.minX - f.minX
        case .right: inset = f.maxX - v.maxX
        }
        if inset > 0, let n = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber {
            return n.uint32Value
        }
    }
    return CGMainDisplayID()
}

// MARK: - Event tap

final class DockGuard {
    private var tap: CFMachPort?
    private var source: CFRunLoopSource?
    private var displays: [Display] = []
    private var edge: DockEdge = .bottom

    var targetDisplay: CGDirectDisplayID = CGMainDisplayID()
    var isRunning: Bool { tap != nil }

    init() {
        refresh()
        // Warping the cursor normally freezes local mouse input for 0.25s; turn that off.
        CGEventSource(stateID: .combinedSessionState)?.localEventsSuppressionInterval = 0
    }

    func refresh() {
        displays = activeDisplays()
        edge = dockEdge()
    }

    /// Returns false if the tap could not be created (no Accessibility permission).
    func start() -> Bool {
        if tap != nil { return true }
        let types: [CGEventType] = [.mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]
        let mask = types.reduce(CGEventMask(0)) { $0 | (1 << CGEventMask($1.rawValue)) }
        guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap,
                                          place: .headInsertEventTap,
                                          options: .defaultTap,
                                          eventsOfInterest: mask,
                                          callback: tapCallback,
                                          userInfo: Unmanaged.passUnretained(self).toOpaque()) else {
            return false
        }
        self.tap = tap
        source = CFMachPortCreateRunLoopSource(nil, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        return true
    }

    func stop() {
        guard let tap else { return }
        CGEvent.tapEnable(tap: tap, enable: false)
        if let source { CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes) }
        CFMachPortInvalidate(tap)
        self.tap = nil
        self.source = nil
    }

    fileprivate func reenable() {
        if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
    }

    private func isOnAnyDisplay(_ p: CGPoint) -> Bool {
        displays.contains { $0.bounds.contains(p) }
    }

    fileprivate func handle(_ event: CGEvent) {
        let p = event.location
        guard let d = displays.first(where: { $0.bounds.contains(p) }), d.id != targetDisplay else { return }
        let b = d.bounds
        var clamped = p

        // Only clamp at an outer edge of the desktop: if another display sits
        // beyond this edge, the cursor has to be able to cross over to it.
        switch edge {
        case .bottom:
            if p.y > b.maxY - 2, !isOnAnyDisplay(CGPoint(x: p.x, y: b.maxY + 0.5)) {
                clamped.y = b.maxY - 2
            }
        case .left:
            if p.x < b.minX + 1, !isOnAnyDisplay(CGPoint(x: b.minX - 0.5, y: p.y)) {
                clamped.x = b.minX + 1
            }
        case .right:
            if p.x > b.maxX - 2, !isOnAnyDisplay(CGPoint(x: b.maxX + 0.5, y: p.y)) {
                clamped.x = b.maxX - 2
            }
        }

        guard clamped != p else { return }
        event.location = clamped
        if edge == .bottom {
            event.setIntegerValueField(.mouseEventDeltaY, value: 0)
        } else {
            event.setIntegerValueField(.mouseEventDeltaX, value: 0)
        }
        CGWarpMouseCursorPosition(clamped)
    }
}

private func tapCallback(proxy: CGEventTapProxy, type: CGEventType, event: CGEvent,
                         refcon: UnsafeMutableRawPointer?) -> Unmanaged<CGEvent>? {
    guard let refcon else { return Unmanaged.passUnretained(event) }
    let guardian = Unmanaged<DockGuard>.fromOpaque(refcon).takeUnretainedValue()
    switch type {
    case .tapDisabledByTimeout, .tapDisabledByUserInput:
        guardian.reenable()
    default:
        guardian.handle(event)
    }
    return Unmanaged.passUnretained(event)
}

// MARK: - Menu bar app

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let dockGuard = DockGuard()
    private var statusItem: NSStatusItem!
    private var permissionTimer: Timer?
    private let defaults = UserDefaults.standard

    private var enabled: Bool {
        get { defaults.bool(forKey: "enabled") }
        set { defaults.set(newValue, forKey: "enabled") }
    }

    private var savedTargetUUID: String? {
        get { defaults.string(forKey: "targetDisplayUUID") }
        set { defaults.set(newValue, forKey: "targetDisplayUUID") }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        if defaults.object(forKey: "enabled") == nil { enabled = true }

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        resolveTarget()
        NotificationCenter.default.addObserver(self, selector: #selector(screensChanged),
                                               name: NSApplication.didChangeScreenParametersNotification, object: nil)
        // Picks up changes to the Dock position made in System Settings.
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(screensChanged),
                                                            name: NSNotification.Name("com.apple.dock.prefchanged"), object: nil)
        Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in self?.dockGuard.refresh() }

        apply()
    }

    /// Picks the target display: the saved one if it's connected, otherwise
    /// wherever the Dock is right now.
    private func resolveTarget() {
        let displays = activeDisplays()
        if let uuid = savedTargetUUID, let d = displays.first(where: { $0.uuid == uuid }) {
            dockGuard.targetDisplay = d.id
        } else {
            dockGuard.targetDisplay = displayCurrentlyHoldingDock()
            if savedTargetUUID == nil { savedTargetUUID = displayUUID(dockGuard.targetDisplay) }
        }
    }

    @objc private func screensChanged() {
        dockGuard.refresh()
        resolveTarget()
        updateIcon()
    }

    private func apply() {
        if enabled {
            if !dockGuard.start() { waitForAccessibility() }
        } else {
            dockGuard.stop()
        }
        updateIcon()
    }

    private func waitForAccessibility() {
        let prompt = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        AXIsProcessTrustedWithOptions([prompt: true] as CFDictionary)
        permissionTimer?.invalidate()
        permissionTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] timer in
            guard let self else { return timer.invalidate() }
            if !self.enabled || self.dockGuard.start() {
                timer.invalidate()
                self.permissionTimer = nil
                self.updateIcon()
            }
        }
    }

    private func updateIcon() {
        guard let button = statusItem.button else { return }
        let active = enabled && dockGuard.isRunning
        let symbol = active ? "dock.rectangle" : "rectangle.dashed"
        if let image = NSImage(systemSymbolName: symbol, accessibilityDescription: "StickyDock") {
            image.isTemplate = true
            button.image = image
            button.title = ""
        } else {
            button.image = nil
            button.title = active ? "⚓︎" : "⚓︎?"
        }
        button.appearsDisabled = !active
        button.toolTip = active ? "StickyDock: Dock is locked in place" : "StickyDock: off"
    }

    // Rebuild the menu each time it opens so the display list is current.
    func menuNeedsUpdate(_ menu: NSMenu) {
        dockGuard.refresh()
        menu.removeAllItems()

        let toggle = NSMenuItem(title: "Keep Dock in Place", action: #selector(toggleEnabled), keyEquivalent: "")
        toggle.target = self
        toggle.state = enabled ? .on : .off
        menu.addItem(toggle)

        if enabled && !dockGuard.isRunning {
            let warn = NSMenuItem(title: "Needs Accessibility permission…", action: #selector(openAccessibilitySettings), keyEquivalent: "")
            warn.target = self
            menu.addItem(warn)
        }

        menu.addItem(.separator())
        let header = NSMenuItem(title: "Keep Dock On", action: nil, keyEquivalent: "")
        header.isEnabled = false
        menu.addItem(header)
        for d in activeDisplays() {
            let item = NSMenuItem(title: d.name, action: #selector(selectDisplay(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = d.uuid
            item.state = d.id == dockGuard.targetDisplay ? .on : .off
            item.indentationLevel = 1
            menu.addItem(item)
        }

        menu.addItem(.separator())
        let login = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        login.target = self
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit StickyDock", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    @objc private func toggleEnabled() {
        enabled.toggle()
        apply()
    }

    @objc private func selectDisplay(_ sender: NSMenuItem) {
        guard let uuid = sender.representedObject as? String,
              let d = activeDisplays().first(where: { $0.uuid == uuid }) else { return }
        savedTargetUUID = uuid
        dockGuard.targetDisplay = d.id
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn't change Launch at Login"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    @objc private func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
