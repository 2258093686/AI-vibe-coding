import Foundation
import Darwin

public enum LocalNetInfo {

    /// 获取本机 IPv4。传入接口名则只看该接口；nil 时返回第一个 en* 上的非 169.254 地址。
    public static func localIPv4(interfaceName: String? = nil) -> String? {
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return nil }
        defer { freeifaddrs(first) }
        var ptr: UnsafeMutablePointer<ifaddrs>? = first
        var fallback: String?
        while let cur = ptr {
            defer { ptr = cur.pointee.ifa_next }
            guard let saPtr = cur.pointee.ifa_addr else { continue }
            let family = saPtr.pointee.sa_family
            if family != UInt8(AF_INET) { continue }
            let name = String(cString: cur.pointee.ifa_name)
            if let target = interfaceName, name != target { continue }
            var addr = saPtr.withMemoryRebound(to: sockaddr_in.self, capacity: 1) { $0.pointee.sin_addr }
            var buf = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
            inet_ntop(AF_INET, &addr, &buf, socklen_t(INET_ADDRSTRLEN))
            let str = String(cString: buf)
            if str.hasPrefix("169.254") || str == "127.0.0.1" { continue }
            if interfaceName != nil {
                return str
            }
            if name.hasPrefix("en") {
                return str
            }
            if fallback == nil {
                fallback = str
            }
        }
        return fallback
    }

    /// 通过 `route get default` 命令兜底拿网关。比解析路由表稳健，且 macOS 下原生可用。
    public static func defaultGatewayIPv4() -> String? {
        let task = Process()
        task.launchPath = "/sbin/route"
        task.arguments = ["-n", "get", "default"]
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = Pipe()
        do {
            try task.run()
            task.waitUntilExit()
        } catch {
            return nil
        }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let output = String(data: data, encoding: .utf8) else { return nil }
        for line in output.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("gateway:") {
                return trimmed.replacingOccurrences(of: "gateway:", with: "").trimmingCharacters(in: .whitespaces)
            }
        }
        return nil
    }
}
