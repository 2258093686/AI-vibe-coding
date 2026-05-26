@preconcurrency import Combine
import Foundation
import os

public actor UpdateChecker {
    public static let shared = UpdateChecker()

    public struct Result: Sendable, Equatable {
        public let hasUpdate: Bool
        public let latestTag: String
        public let htmlURL: URL
        public let publishedAt: Date
    }

    nonisolated(unsafe) private let subject = CurrentValueSubject<Result?, Never>(nil)
    private let endpoint = URL(string: "https://api.github.com/repos/2258093686/AI-vibe-coding/releases/latest")!

    nonisolated public var resultPublisher: AnyPublisher<Result?, Never> {
        subject.eraseToAnyPublisher()
    }

    public func checkInBackground() async {
        do {
            let result = try await checkNow()
            subject.send(result)
        } catch {
            Logger.app.error("update check failed: \(String(describing: error))")
        }
    }

    public func checkNow() async throws -> Result {
        var req = URLRequest(url: endpoint)
        req.timeoutInterval = 8
        req.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw NSError(domain: "UpdateChecker", code: 1)
        }
        struct Payload: Decodable {
            let tag_name: String
            let html_url: String
            let published_at: String
        }
        let decoder = JSONDecoder()
        let payload = try decoder.decode(Payload.self, from: data)
        let isoFormatter = ISO8601DateFormatter()
        let date = isoFormatter.date(from: payload.published_at) ?? .now
        let htmlURL = URL(string: payload.html_url) ?? endpoint
        let current = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "0.0.0"
        let normalizedLatest = payload.tag_name.trimmingCharacters(in: CharacterSet(charactersIn: "v "))
        let isNewer = compareVersion(normalizedLatest, with: current) > 0
        return Result(
            hasUpdate: isNewer,
            latestTag: payload.tag_name,
            htmlURL: htmlURL,
            publishedAt: date
        )
    }

    private func compareVersion(_ lhs: String, with rhs: String) -> Int {
        let l = lhs.split(separator: ".").compactMap { Int($0) }
        let r = rhs.split(separator: ".").compactMap { Int($0) }
        let count = max(l.count, r.count)
        for i in 0..<count {
            let a = i < l.count ? l[i] : 0
            let b = i < r.count ? r[i] : 0
            if a != b { return a > b ? 1 : -1 }
        }
        return 0
    }
}
