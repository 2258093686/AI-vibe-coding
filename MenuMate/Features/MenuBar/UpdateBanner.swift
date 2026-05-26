import SwiftUI
import AppKit

struct UpdateBanner: View {
    let result: UpdateChecker.Result
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "arrow.down.circle.fill").foregroundStyle(.blue)
            Text("有新版本 \(result.latestTag) 可用").font(.callout)
            Spacer()
            Button("查看") {
                NSWorkspace.shared.open(result.htmlURL)
            }
            .buttonStyle(.borderless)
            Button(action: onDismiss) {
                Image(systemName: "xmark")
            }
            .buttonStyle(.borderless)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.blue.opacity(0.08))
    }
}
