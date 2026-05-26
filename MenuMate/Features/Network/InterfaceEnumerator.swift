import Foundation
import Darwin

public struct NetworkInterface: Hashable, Sendable {
    public let name: String
    public let isPhysical: Bool
    public let isVPN: Bool
    public let isLoopbackOrSystem: Bool
}

public enum InterfaceEnumerator {
    public static func all() -> [NetworkInterface] {
        var seen = Set<String>()
        var result: [NetworkInterface] = []
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return [] }
        defer { freeifaddrs(first) }
        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        while let cur = ptr {
            let name = String(cString: cur.pointee.ifa_name)
            if seen.insert(name).inserted {
                result.append(classify(name: name))
            }
            ptr = cur.pointee.ifa_next
        }
        return result
    }

    public static func physicalInterfaceNames() -> [String] {
        all().filter { $0.isPhysical }.map(\.name)
    }

    /// 利用 NWPathMonitor 当前 path 推断默认路由接口名（典型场景下传入已 start 的 monitor）。
    /// 注意：实际 path 取需要在订阅回调里读取；这里仅做兜底，返回 nil 由调用方处理。
    public static func defaultRouteInterfaceName(monitor: Any?) -> String? {
        nil
    }

    private static func classify(name: String) -> NetworkInterface {
        let isVPN = name.hasPrefix("utun") || name.hasPrefix("ppp") || name.hasPrefix("ipsec")
        let systemPrefixes = ["lo", "bridge", "gif", "stf", "awdl", "llw", "anpi", "ap", "utun", "ipsec", "ppp", "pktap", "vmenet"]
        let isLoopbackOrSystem = systemPrefixes.contains { name.hasPrefix($0) }
        // 物理：常见 en* / wlan*，排除已被识别为系统/VPN 的
        let isPhysical = (name.hasPrefix("en") && !isVPN && !name.hasPrefix("enXX")) && !systemPrefixes.contains(where: { name.hasPrefix($0) && $0 != "en" })
        return NetworkInterface(
            name: name,
            isPhysical: isPhysical,
            isVPN: isVPN,
            isLoopbackOrSystem: isLoopbackOrSystem && !isVPN
        )
    }
}
