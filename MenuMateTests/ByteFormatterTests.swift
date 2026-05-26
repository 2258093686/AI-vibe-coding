import XCTest
@testable import MenuMate

final class ByteFormatterTests: XCTestCase {
    func testRateLowAutoBytes() {
        XCTAssertEqual(ByteFormatter.rate(bytesPerSec: 0, unit: .autoBytes), "0 KB/s")
        XCTAssertEqual(ByteFormatter.rate(bytesPerSec: 999, unit: .autoBytes), "0 KB/s")
    }

    func testRateKB() {
        XCTAssertEqual(ByteFormatter.rate(bytesPerSec: 1_500, unit: .autoBytes), "1.5 KB/s")
    }

    func testRateMB() {
        XCTAssertEqual(ByteFormatter.rate(bytesPerSec: 2_500_000, unit: .autoBytes), "2.5 MB/s")
    }

    func testRateMbps() {
        // 1 MB/s = 8 Mbps
        XCTAssertEqual(ByteFormatter.rate(bytesPerSec: 1_000_000, unit: .mbps), "8.00 Mbps")
    }

    func testTotalGB() {
        XCTAssertEqual(ByteFormatter.total(bytes: 2_500_000_000, unit: .autoBytes), "2.50 GB")
    }
}
