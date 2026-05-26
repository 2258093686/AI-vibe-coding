import SwiftUI

struct NetworkInfoBlock: View {
    let info: NetworkInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            row(label: "公网 IP", value: info.publicIP ?? "获取失败")
            row(label: "本地 IP", value: info.localIPv4 ?? "—")
            row(label: "网关 IP", value: info.gatewayIP ?? "—")
        }
        .font(.system(size: 11))
        .foregroundStyle(.secondary)
    }

    private func row(label: String, value: String) -> some View {
        HStack(spacing: 6) {
            Text(label).foregroundStyle(.secondary)
            Text(value).monospacedDigit().foregroundStyle(.primary)
        }
    }
}
