import XCTest
@testable import WeatherOverlayCore

final class WindTests: XCTestCase {
    func testPushDirectionFollowsWhereTheWindBlowsTo() {
        XCTAssertEqual(Wind(speedKmh: 20, directionDegrees: 270).pushDirection, 1, "West wind pushes right")
        XCTAssertEqual(Wind(speedKmh: 20, directionDegrees: 90).pushDirection, -1, "East wind pushes left")
        XCTAssertEqual(Wind(speedKmh: 20, directionDegrees: 45).pushDirection, -1)
        XCTAssertEqual(Wind(speedKmh: 20, directionDegrees: 225).pushDirection, 1)
    }

    func testNorthAndSouthWindsCountAsPushingRight() {
        for degrees in [0.0, 180, 360] {
            XCTAssertEqual(Wind(speedKmh: 20, directionDegrees: degrees).pushDirection, 1, "\(degrees)°")
        }
    }

    func testStrengthRunsFromCalmToGale() {
        XCTAssertEqual(Wind(speedKmh: 0, directionDegrees: 0).strength, 0)
        XCTAssertEqual(Wind(speedKmh: 30, directionDegrees: 0).strength, 0.5)
        XCTAssertEqual(Wind(speedKmh: 60, directionDegrees: 0).strength, 1)
        XCTAssertEqual(Wind(speedKmh: 140, directionDegrees: 0).strength, 1)
    }

    func testMissingReadingsUseALightBreeze() {
        XCTAssertEqual(Wind(speedKmh: nil, directionDegrees: nil), .lightBreeze)
        XCTAssertEqual(Wind.lightBreeze.speedKmh, 10)
        XCTAssertEqual(Wind(speedKmh: 42, directionDegrees: nil).speedKmh, 42)
        XCTAssertEqual(Wind(speedKmh: nil, directionDegrees: 90).pushDirection, -1)
    }
}
