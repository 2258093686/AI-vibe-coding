import SwiftUI
import Defaults

struct ClipboardTab: View {
    @Default(.clipboardPersistEnabled) private var persist
    @Default(.clipboardMaxItems) private var maxItems
    @Default(.clipboardMaxItemBytes) private var maxBytes
    @Default(.ignoreConcealedType) private var ignoreConcealed

    var body: some View {
        Form {
            Toggle("启用历史记录", isOn: $persist)
            Toggle("忽略敏感剪贴板（密码管理器等）", isOn: $ignoreConcealed)

            Stepper(value: $maxItems, in: 50...2000, step: 50) {
                Text("最多保留 \(maxItems) 条")
            }
            Picker("单条最大体积", selection: $maxBytes) {
                Text("1 MB").tag(1 * 1024 * 1024)
                Text("5 MB").tag(5 * 1024 * 1024)
                Text("10 MB").tag(10 * 1024 * 1024)
                Text("50 MB").tag(50 * 1024 * 1024)
            }

            Section("黑名单") {
                BlacklistEditor()
            }
        }
        .formStyle(.grouped)
    }
}
