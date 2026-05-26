import Foundation

public enum ByteFormatter {
    /// 速率格式化：自动跳档（1000 进制），保留 1 位小数；< 1 KB/s → "0 KB/s"。
    public static func rate(bytesPerSec: Double, unit: UnitSystem) -> String {
        let safe = max(0, bytesPerSec)
        switch unit {
        case .mbps:
            // 按位换算：bytes/s * 8 / 1e6
            let mbps = safe * 8.0 / 1_000_000.0
            if mbps < 0.01 {
                return "0 Mbps"
            }
            return String(format: "%.2f Mbps", mbps)
        case .autoBytes:
            if safe < 1_000 {
                return "0 KB/s"
            }
            let units: [(threshold: Double, suffix: String)] = [
                (1_000_000_000, "GB/s"),
                (1_000_000, "MB/s"),
                (1_000, "KB/s")
            ]
            for (threshold, suffix) in units where safe >= threshold {
                let value = safe / threshold
                return String(format: "%.1f %@", value, suffix)
            }
            return "0 KB/s"
        }
    }

    /// 总量格式化：自动跳档，保留 2 位小数。
    public static func total(bytes: Int64, unit: UnitSystem) -> String {
        let safe = max(0, Double(bytes))
        switch unit {
        case .mbps:
            // 总量仍按字节展示，单位选 Mbps 没意义；继续走自动跳档
            fallthrough
        case .autoBytes:
            if safe < 1_000 {
                return "\(Int(safe)) B"
            }
            let units: [(threshold: Double, suffix: String)] = [
                (1_000_000_000_000, "TB"),
                (1_000_000_000, "GB"),
                (1_000_000, "MB"),
                (1_000, "KB")
            ]
            for (threshold, suffix) in units where safe >= threshold {
                let value = safe / threshold
                return String(format: "%.2f %@", value, suffix)
            }
            return "\(Int(safe)) B"
        }
    }
}
