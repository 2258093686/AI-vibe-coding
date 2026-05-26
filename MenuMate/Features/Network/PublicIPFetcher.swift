import Foundation

public enum PublicIPFetcher {
    private static let endpoints: [URL] = [
        URL(string: "https://api.ipify.org")!,
        URL(string: "https://ifconfig.me/ip")!,
        URL(string: "https://api.ip.sb/ip")!
    ]

    /// 顺序请求三源，总超时 5 秒。
    public static func fetch() async -> String? {
        let session = URLSession(configuration: .ephemeral)
        let overallDeadline = Date().addingTimeInterval(5.0)
        for url in endpoints {
            let remaining = overallDeadline.timeIntervalSinceNow
            if remaining <= 0 { break }
            var request = URLRequest(url: url)
            request.timeoutInterval = min(2.0, remaining)
            do {
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { continue }
                let text = String(data: data, encoding: .utf8)?
                    .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if isValidIPv4(text) || isValidIPv6(text) {
                    return text
                }
            } catch {
                continue
            }
        }
        return nil
    }

    private static func isValidIPv4(_ s: String) -> Bool {
        let parts = s.split(separator: ".")
        guard parts.count == 4 else { return false }
        return parts.allSatisfy { part in
            if let v = Int(part), v >= 0, v <= 255 { return true }
            return false
        }
    }

    private static func isValidIPv6(_ s: String) -> Bool {
        s.contains(":") && s.count <= 45
    }
}
