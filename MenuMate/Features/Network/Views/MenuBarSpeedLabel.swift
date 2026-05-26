import SwiftUI
import Combine
import Defaults

/// 菜单栏双行速率渲染。固定宽度 64pt，等宽数字。
struct MenuBarSpeedLabel: View {
    @State private var snapshot: NetworkSnapshot = NetworkSnapshot()
    @State private var subscription: AnyCancellable?
    @Default(.unitSystem) private var unit

    var body: some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text("↑ \(ByteFormatter.rate(bytesPerSec: snapshot.uploadBytesPerSec, unit: unit))")
            Text("↓ \(ByteFormatter.rate(bytesPerSec: snapshot.downloadBytesPerSec, unit: unit))")
        }
        .font(.system(size: 10, weight: .regular, design: .monospaced))
        .monospacedDigit()
        .frame(width: 64, alignment: .trailing)
        .onAppear {
            subscription = NetworkMonitorService.shared.snapshotPublisher
                .receive(on: DispatchQueue.main)
                .sink { snapshot = $0 }
        }
        .onDisappear { subscription?.cancel() }
    }
}
