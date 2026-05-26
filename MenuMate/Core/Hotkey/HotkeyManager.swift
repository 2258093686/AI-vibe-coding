import AppKit
import KeyboardShortcuts
import SwiftUI

public extension KeyboardShortcuts.Name {
    static let toggleClipboardPanel = Self(
        "toggleClipboardPanel",
        default: .init(.v, modifiers: [.command, .option])
    )
}

@MainActor
public enum HotkeyManager {

    private static var panel: ClipboardFloatingPanel?

    public static func registerAll() {
        KeyboardShortcuts.onKeyDown(for: .toggleClipboardPanel) {
            toggleClipboardPanel()
        }
    }

    public static func showClipboardPanel() {
        ensurePanel().showCentered()
    }

    public static func hideClipboardPanel() {
        panel?.orderOut(nil)
    }

    public static func toggleClipboardPanel() {
        if let p = panel, p.isVisible {
            p.orderOut(nil)
        } else {
            showClipboardPanel()
        }
    }

    private static func ensurePanel() -> ClipboardFloatingPanel {
        if let panel { return panel }
        let p = ClipboardFloatingPanel()
        panel = p
        return p
    }
}

@MainActor
final class ClipboardFloatingPanel: NSPanel {
    init() {
        super.init(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 480),
            styleMask: [.titled, .hudWindow, .nonactivatingPanel, .resizable],
            backing: .buffered,
            defer: false
        )
        self.isFloatingPanel = true
        self.hidesOnDeactivate = true
        self.becomesKeyOnlyIfNeeded = false
        self.title = "MenuMate · 剪贴板"
        self.titleVisibility = .hidden
        self.level = .floating

        let host = NSHostingController(rootView: ClipboardSearchPanel { [weak self] in
            self?.orderOut(nil)
        })
        self.contentViewController = host
    }

    func showCentered() {
        if let screen = NSScreen.main {
            let frame = self.frame
            let visible = screen.visibleFrame
            let origin = NSPoint(
                x: visible.midX - frame.width / 2,
                y: visible.midY - frame.height / 2
            )
            self.setFrameOrigin(origin)
        }
        NSApp.activate(ignoringOtherApps: true)
        self.makeKeyAndOrderFront(nil)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}
