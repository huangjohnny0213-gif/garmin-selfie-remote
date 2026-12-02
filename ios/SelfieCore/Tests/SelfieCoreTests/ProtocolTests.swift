import Foundation
import XCTest
import SelfieCore

final class ProtocolTests: XCTestCase {
    func testParseShoot() {
        let msg: [String: Any] = ["cmd": "shoot", "id": 3]
        XCTAssertEqual(parseCommand(msg), WatchCommand.shoot(id: 3))
    }

    func testParseShootNSNumber() {
        let msg = ["cmd": "shoot", "id": NSNumber(value: 9)] as [String: Any]
        XCTAssertEqual(parseCommand(msg), WatchCommand.shoot(id: 9))
    }

    func testParseRejectsMalformed() {
        XCTAssertNil(parseCommand("x"))
        XCTAssertNil(parseCommand(["cmd": "shoot"] as [String: Any]))
        XCTAssertNil(parseCommand(["cmd": "shoot", "id": "3"] as [String: Any]))
        XCTAssertNil(parseCommand(["cmd": "zoom", "id": 1] as [String: Any]))
        XCTAssertNil(parseCommand([1, 2]))
    }

    func testCountdownReply() {
        let reply = PhoneReply.countdown(id: 4)
        XCTAssertEqual(reply["evt"] as? String, "countdown")
        XCTAssertEqual(reply["id"] as? Int, 4)
    }

    // MARK: Bridged Foundation / Obj-C forms (Garmin SDK delivers these)

    func testParseNSDictionary() {
        let msg = NSDictionary(dictionary: ["cmd": "shoot", "id": NSNumber(value: 7)])
        XCTAssertEqual(parseCommand(msg), WatchCommand.shoot(id: 7))
    }

    func testParseAnyHashableDictionary() {
        let msg: [AnyHashable: Any] = ["cmd": "shoot", "id": NSNumber(value: 2)]
        XCTAssertEqual(parseCommand(msg), WatchCommand.shoot(id: 2))
    }

    func testParseRejectsNonStringKeyedDictionary() {
        let msg: [AnyHashable: Any] = [1: "shoot", "id": 2]
        XCTAssertNil(parseCommand(msg))
    }

    func testParseAcceptsZeroAndOneNSNumber() {
        // 0 and 1 are NSNumber integers, not booleans; they must not be
        // mistaken for Bool-backed numbers.
        XCTAssertEqual(parseCommand(["cmd": "shoot", "id": NSNumber(value: 0)] as [String: Any]),
                       WatchCommand.shoot(id: 0))
        XCTAssertEqual(parseCommand(["cmd": "shoot", "id": NSNumber(value: 1)] as [String: Any]),
                       WatchCommand.shoot(id: 1))
    }

    func testParseRejectsBoolId() {
        XCTAssertNil(parseCommand(["cmd": "shoot", "id": true] as [String: Any]))
        XCTAssertNil(parseCommand(["cmd": "shoot", "id": false] as [String: Any]))
        XCTAssertNil(parseCommand(["cmd": "shoot", "id": NSNumber(value: true)] as [String: Any]))
        XCTAssertNil(parseCommand(["cmd": "shoot", "id": NSNumber(value: false)] as [String: Any]))
    }

    func testParseRejectsNonIntegralId() {
        XCTAssertNil(parseCommand(["cmd": "shoot", "id": 3.5] as [String: Any]))
        XCTAssertNil(parseCommand(["cmd": "shoot", "id": NSNumber(value: 3.5)] as [String: Any]))
    }

    func testParseAcceptsIntegralDoubleNSNumber() {
        XCTAssertEqual(parseCommand(["cmd": "shoot", "id": NSNumber(value: 4.0)] as [String: Any]),
                       WatchCommand.shoot(id: 4))
    }
}
