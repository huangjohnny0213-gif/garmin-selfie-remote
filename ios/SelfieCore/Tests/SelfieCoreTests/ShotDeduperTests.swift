import XCTest
import SelfieCore

final class ShotDeduperTests: XCTestCase {
    func testDeduperRejectsRepeat() {
        var deduper = ShotDeduper()
        XCTAssertTrue(deduper.shouldHandle(id: 5))
        XCTAssertFalse(deduper.shouldHandle(id: 5))
    }

    func testAcceptsLowerIdAfterDifferent() {
        // Simulates the watch restarting and its counter going back down.
        var deduper = ShotDeduper()
        XCTAssertTrue(deduper.shouldHandle(id: 10))
        XCTAssertTrue(deduper.shouldHandle(id: 1))
    }
}
