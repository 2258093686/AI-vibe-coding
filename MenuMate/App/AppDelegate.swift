import AppKit
import SwiftUI
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 目录与日志
        try? AppPaths.ensureDirectoriesExist()
        FileLogSink.shared.start()
        FileLogSink.shared.log("app", "INFO", "applicationDidFinishLaunching")

        // 数据库（lazy init shared）
        _ = AppDatabase.shared

        // 启动 services
        Task {
            await NetworkMonitorService.shared.start()
            await ClipboardService.shared.start()
        }

        // 注册全局快捷键
        HotkeyManager.registerAll()

        // 首启欢迎
        WelcomeWindowController.showIfNeeded()

        // 30 秒后检查更新
        Task {
            try? await Task.sleep(nanoseconds: 30_000_000_000)
            await UpdateChecker.shared.checkInBackground()
        }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        SettingsOpener.open()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        FileLogSink.shared.log("app", "INFO", "applicationWillTerminate")
        Task {
            await NetworkMonitorService.shared.stop()
            await ClipboardService.shared.stop()
        }
        FileLogSink.shared.flush()
    }
}

/// 打开设置窗口。在 macOS 14+ 用 SwiftUI Settings scene，需要触发标准入口。
/// 注意：在 MenuBarExtra(.window) 弹出层中，响应链会被弹出窗口劫持，
/// 直接 sendAction 经常无效。优先用 SwiftUI `@Environment(\.openSettings)`；
/// 这里的 fallback 通过 NSApp 激活 + 延迟一拍发送，确保 Settings scene 能收到。
@MainActor
enum SettingsOpener {
    static func open() {
        // 先让 App 变成普通应用以便窗口可前台
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        // 延迟一拍：等 MenuBarExtra 弹出层关闭、响应链恢复后再发送
        DispatchQueue.main.async {
            if #available(macOS 14, *) {
                NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
            } else {
                NSApp.sendAction(Selector(("showPreferencesWindow:")), to: nil, from: nil)
            }
        }
    }
}
