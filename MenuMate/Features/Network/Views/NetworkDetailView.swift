import SwiftUI
import Combine
import Defaults

struct NetworkDetailView: View {
    @State private var snapshot = NetworkSnapshot()
    @State private var totals = TrafficTotals()
    @State private var history: [NetworkSnapshot] = []
    @State private var info = NetworkInfo()
    @State private var snapshotSub: AnyCancellable?
    @State private var totalsSub: AnyCancellable?
    @Default(.unitSystem) private var unit

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 16) {
                Label {
                    Text(ByteFormatter.rate(bytesPerSec: snapshot.uploadBytesPerSec, unit: unit))
                } icon: { Image(systemName: "arrow.up") }
                Label {
                    Text(ByteFormatter.rate(bytesPerSec: snapshot.downloadBytesPerSec, unit: unit))
                } icon: { Image(systemName: "arrow.down") }
            }
            .font(.system(size: 22, weight: .semibold, design: .rounded))
            .monospacedDigit()

            SpeedChart(history: history)
                .frame(maxWidth: .infinity)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("今日").font(.caption).foregroundStyle(.secondary)
                    Text("↑ \(ByteFormatter.total(bytes: totals.todayUploadBytes, unit: unit))")
                    Text("↓ \(ByteFormatter.total(bytes: totals.todayDownloadBytes, unit: unit))")
                }
                .font(.system(size: 11))
                VStack(alignment: .leading, spacing: 2) {
                    Text("30 天").font(.caption).foregroundStyle(.secondary)
                    Text("↑ \(ByteFormatter.total(bytes: totals.monthUploadBytes, unit: unit))")
                    Text("↓ \(ByteFormatter.total(bytes: totals.monthDownloadBytes, unit: unit))")
                }
                .font(.system(size: 11))
            }
            .monospacedDigit()

            NetworkInfoBlock(info: info)

            Text("仅统计 App 运行时段")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .onAppear {
            snapshotSub = NetworkMonitorService.shared.snapshotPublisher
                .receive(on: DispatchQueue.main)
                .sink { snap in
                    snapshot = snap
                    history.append(snap)
                    if history.count > 60 { history.removeFirst(history.count - 60) }
                }
            totalsSub = NetworkMonitorService.shared.totalsPublisher
                .receive(on: DispatchQueue.main)
                .sink { totals = $0 }
            Task {
                let i = await NetworkMonitorService.shared.refreshNetworkInfo()
                await MainActor.run { info = i }
                let h = await NetworkMonitorService.shared.recentHistory(seconds: 60)
                await MainActor.run { history = h }
            }
        }
        .onDisappear {
            snapshotSub?.cancel()
            totalsSub?.cancel()
        }
    }
}
