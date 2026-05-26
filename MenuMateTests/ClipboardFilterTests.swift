import XCTest
@testable import MenuMate

final class ClipboardFilterTests: XCTestCase {
    private func makeItem(type: ClipboardItemType = .text,
                          text: String = "hello",
                          size: Int64 = 100,
                          bundle: String? = nil) -> ClipboardItem {
        ClipboardItem(type: type,
                      previewText: text,
                      fullText: text,
                      sourceBundleId: bundle,
                      byteSize: size)
    }

    func testRejectBlacklisted() {
        let item = makeItem(bundle: "com.apple.Terminal")
        let ctx = ClipboardFilterContext(maxBytes: 10 * 1024 * 1024,
                                          ignoreConcealed: true,
                                          blacklistBundleIds: ["com.apple.Terminal"])
        let d = ClipboardFilter.decide(candidate: item, latest: nil, hasConcealedFlag: false, context: ctx)
        XCTAssertEqual(d, .rejectBlacklisted)
    }

    func testRejectConcealed() {
        let item = makeItem()
        let ctx = ClipboardFilterContext(maxBytes: 10 * 1024 * 1024,
                                          ignoreConcealed: true,
                                          blacklistBundleIds: [])
        let d = ClipboardFilter.decide(candidate: item, latest: nil, hasConcealedFlag: true, context: ctx)
        XCTAssertEqual(d, .rejectConcealed)
    }

    func testRejectTooLarge() {
        let item = makeItem(size: 100 * 1024 * 1024)
        let ctx = ClipboardFilterContext(maxBytes: 10 * 1024 * 1024,
                                          ignoreConcealed: true,
                                          blacklistBundleIds: [])
        let d = ClipboardFilter.decide(candidate: item, latest: nil, hasConcealedFlag: false, context: ctx)
        XCTAssertEqual(d, .rejectTooLarge)
    }

    func testMergeWithLatest() {
        let latest = makeItem(text: "same")
        let item = makeItem(text: "same")
        let ctx = ClipboardFilterContext(maxBytes: 10 * 1024 * 1024,
                                          ignoreConcealed: true,
                                          blacklistBundleIds: [])
        let d = ClipboardFilter.decide(candidate: item, latest: latest, hasConcealedFlag: false, context: ctx)
        XCTAssertEqual(d, .mergeWithLatest)
    }

    func testAccept() {
        let latest = makeItem(text: "a")
        let item = makeItem(text: "b")
        let ctx = ClipboardFilterContext(maxBytes: 10 * 1024 * 1024,
                                          ignoreConcealed: true,
                                          blacklistBundleIds: [])
        let d = ClipboardFilter.decide(candidate: item, latest: latest, hasConcealedFlag: false, context: ctx)
        XCTAssertEqual(d, .accept)
    }
}
