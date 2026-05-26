import SwiftUI

struct ClipboardEmptyStateView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 32))
                .foregroundStyle(.secondary)
            Text("暂无剪贴板历史")
                .font(.callout)
                .foregroundStyle(.secondary)
            Text("复制任意内容即可记录")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity, minHeight: 120)
    }
}
