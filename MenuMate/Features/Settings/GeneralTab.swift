import SwiftUI
import Defaults
import ServiceManagement
import KeyboardShortcuts

struct GeneralTab: View {
    @Default(.launchAtLogin) private var launchAtLogin
    @Default(.menuBarMode) private var menuBarMode

    var body: some View {
        Form {
            Toggle("开机自启", isOn: Binding(
                get: { launchAtLogin },
                set: { newValue in
                    launchAtLogin = newValue
                    applyLaunchAtLogin(newValue)
                }
            ))
            Picker("菜单栏模式", selection: $menuBarMode) {
                Text("整合").tag(MenuBarMode.combined)
            }
            .pickerStyle(.menu)

            Section("全局快捷键") {
                KeyboardShortcuts.Recorder("唤出剪贴板面板", name: .toggleClipboardPanel)
            }
        }
        .formStyle(.grouped)
    }

    private func applyLaunchAtLogin(_ on: Bool) {
        do {
            if on {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            // 忽略；在沙盒外注册可能因签名问题失败，UI 仍允许操作。
        }
    }
}
