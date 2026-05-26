import XCTest
@testable import MenuMate

final class EMASmootherTests: XCTestCase {
    func testInitialState() {
        let s = EMASmoother(alpha: 0.3, initial: 0)
        XCTAssertEqual(s.value, 0)
    }

    func testUpdateConverges() {
        var s = EMASmoother(alpha: 0.3, initial: 0)
        for _ in 0..<100 { _ = s.update(100) }
        XCTAssertEqual(s.value, 100, accuracy: 0.1)
    }

    func testNaNGuard() {
        var s = EMASmoother(alpha: 0.3, initial: 10)
        _ = s.update(.nan)
        XCTAssertFalse(s.value.isNaN)
    }
}
