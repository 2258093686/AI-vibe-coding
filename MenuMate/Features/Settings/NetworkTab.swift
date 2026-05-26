import SwiftUI
import Defaults

struct NetworkTab: View {
    @Default(.samplingInterval) private var sampling
    @Default(.emaEnabled) private var ema
    @Default(.unitSystem) private var unit
    @Default(.interfaceStrategy) private var strategy
    @Default(.includeVPNTraffic) private var includeVPN
    @Default(.lowPowerMode) private var lowPower

    var body: some View {
        Form {
            Picker("采样间隔", selection: $sampling) {
                Text("1 秒").tag(SamplingInterval.one)
                Text("2 秒").tag(SamplingInterval.two)
                Text("5 秒").tag(SamplingInterval.five)
            }
            Picker("单位", selection: $unit) {
                Text("自动跳档 KB/s").tag(UnitSystem.autoBytes)
                Text("Mbps").tag(UnitSystem.mbps)
            }
            Picker("接口监控", selection: $strategy) {
                Text("默认路由跟随").tag(InterfaceStrategy.defaultRoute)
                Text("所有物理接口求和").tag(InterfaceStrategy.sumAllPhysical)
                Text("手动选择").tag(InterfaceStrategy.manual)
            }
            Toggle("EMA 平滑", isOn: $ema)
            Toggle("VPN 流量计入", isOn: $includeVPN)
            Toggle("低电量模式自动降采样", isOn: $lowPower)
        }
        .formStyle(.grouped)
        .onChange(of: sampling) { _, _ in
            Task { await NetworkMonitorService.shared.reconfigure() }
        }
        .onChange(of: ema) { _, _ in
            Task { await NetworkMonitorService.shared.reconfigure() }
        }
        .onChange(of: strategy) { _, _ in
            Task { await NetworkMonitorService.shared.reconfigure() }
        }
        .onChange(of: includeVPN) { _, _ in
            Task { await NetworkMonitorService.shared.reconfigure() }
        }
    }
}
