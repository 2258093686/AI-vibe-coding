import Foundation

public struct EMASmoother: Sendable {
    public let alpha: Double
    public private(set) var value: Double

    public init(alpha: Double = 0.3, initial: Double = 0) {
        self.alpha = max(0.0, min(1.0, alpha))
        self.value = initial
    }

    @discardableResult
    public mutating func update(_ raw: Double) -> Double {
        let safe = raw.isFinite ? raw : 0
        value = alpha * safe + (1 - alpha) * value
        return value
    }

    public mutating func reset(_ initial: Double = 0) {
        value = initial
    }
}
