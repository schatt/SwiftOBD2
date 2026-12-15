import XCTest
@testable import SwiftOBD2

final class BLEConnectionReuseTests: XCTestCase {
    func testSameAdapterAndUnspecifiedRequestKeepTheOpenLink() {
        let open = UUID()
        XCTAssertTrue(BLEConnectionReuse.keepsOpenLink(connectedID: open, requestedID: open))
        XCTAssertTrue(BLEConnectionReuse.keepsOpenLink(connectedID: open, requestedID: nil))
    }

    func testADifferentAdapterDoesNotKeepTheOpenLink() {
        let open = UUID()
        let other = UUID()
        XCTAssertFalse(BLEConnectionReuse.keepsOpenLink(connectedID: open, requestedID: other))
        XCTAssertFalse(BLEConnectionReuse.keepsOpenLink(connectedID: nil, requestedID: other))
    }
}
