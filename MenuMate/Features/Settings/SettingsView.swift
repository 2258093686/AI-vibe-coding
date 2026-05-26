import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            GeneralTab()
                .tabItem { Label("通用", systemImage: "gearshape") }
            ClipboardTab()
                .tabItem { Label("剪贴板", systemImage: "doc.on.clipboard") }
            NetworkTab()
                .tabItem { Label("网速", systemImage: "speedometer") }
            AboutTab()
                .tabItem { Label("关于", systemImage: "info.circle") }
        }
        .frame(width: 520, height: 380)
        .padding(8)
    }
}
