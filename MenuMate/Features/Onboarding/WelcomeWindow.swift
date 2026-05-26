import SwiftUI
import AppKit
import Defaults

@MainActor
enum WelcomeWindowController {
    private static var window: NSWindow?

    static func showIfNeeded() {
        guard !Defaults[.didShowWelcome] else { return }
        show()
    }

    static func show() {
        let view = WelcomeView {
            Defaults[.didShowWelcome] = true
            window?.close()
            window = nil
        }
        let host = NSHostingController(rootView: view)
        let w = NSWindow(contentViewController: host)
        w.title = "欢迎使用 MenuMate"
        w.setContentSize(NSSize(width: 480, height: 360))
        w.styleMask = [.titled, .closable]
        w.center()
        w.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        window = w
    }
}

struct WelcomeView: View {
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "speedometer")
                .resizable().scaledToFit()
                .frame(width: 72, height: 72)
                .foregroundStyle(.blue)
            Text("MenuMate").font(.title).bold()
            Text("菜单栏网速 + 剪贴板助手")
                .font(.callout).foregroundStyle(.secondary)
            VStack(alignment: .leading, spacing: 6) {
                Label("实时显示菜单栏上下行速率", systemImage: "chart.line.uptrend.xyaxis")
                Label("自动记录最近 500 条剪贴板历史", systemImage: "doc.on.clipboard")
                Label("⌘⌥V 全局唤出搜索面板", systemImage: "command")
            }
            .font(.system(size: 12))

            Spacer()

            HStack {
                Link("GitHub", destination: URL(string: "https://github.com/2258093686/AI-vibe-coding")!)
                Spacer()
                Button("开始使用", action: onClose).keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 480, height: 360)
    }
}
