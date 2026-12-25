import XCTest
import SwiftUI
import AppKit
@testable import WeatherOverlayCore

final class ColorHelpersTests: XCTestCase {

    // MARK: - getTemperatureColor

    func testGetTemperatureColor_freezing() {
        assertColor(getTemperatureColor(-5), red: 0.0, green: 0.8, blue: 1.0)
    }

    func testGetTemperatureColor_freezingAtBoundary() {
        assertColor(getTemperatureColor(-0.1), red: 0.0, green: 0.8, blue: 1.0)
    }

    func testGetTemperatureColor_coldAtFreezingBoundary() {
        assertColor(getTemperatureColor(0), red: 0.2, green: 0.6, blue: 0.9)
    }

    func testGetTemperatureColor_cold() {
        assertColor(getTemperatureColor(7), red: 0.2, green: 0.6, blue: 0.9)
    }

    func testGetTemperatureColor_coldAtUpperBoundary() {
        assertColor(getTemperatureColor(14.9), red: 0.2, green: 0.6, blue: 0.9)
    }

    func testGetTemperatureColor_mild() {
        assertColor(getTemperatureColor(18), red: 0.3, green: 0.8, blue: 0.5)
    }

    func testGetTemperatureColor_mildAtBoundary() {
        assertColor(getTemperatureColor(15), red: 0.3, green: 0.8, blue: 0.5)
    }

    func testGetTemperatureColor_mildAtUpperBoundary() {
        assertColor(getTemperatureColor(21.9), red: 0.3, green: 0.8, blue: 0.5)
    }

    func testGetTemperatureColor_warm() {
        assertColor(getTemperatureColor(25), red: 0.95, green: 0.7, blue: 0.1)
    }

    func testGetTemperatureColor_warmAtBoundary() {
        assertColor(getTemperatureColor(22), red: 0.95, green: 0.7, blue: 0.1)
    }

    func testGetTemperatureColor_warmAtUpperBoundary() {
        assertColor(getTemperatureColor(29.9), red: 0.95, green: 0.7, blue: 0.1)
    }

    func testGetTemperatureColor_hot() {
        assertColor(getTemperatureColor(35), red: 0.9, green: 0.2, blue: 0.1)
    }

    func testGetTemperatureColor_hotAtBoundary() {
        assertColor(getTemperatureColor(30), red: 0.9, green: 0.2, blue: 0.1)
    }

    func testGetTemperatureColor_extremeCold() {
        assertColor(getTemperatureColor(-20), red: 0.0, green: 0.8, blue: 1.0)
    }

    func testGetTemperatureColor_extremeHot() {
        assertColor(getTemperatureColor(50), red: 0.9, green: 0.2, blue: 0.1)
    }

    // MARK: - Helpers

    private func assertColor(_ color: Color, red: Double, green: Double, blue: Double, file: StaticString = #file, line: UInt = #line) {
        let nsColor = NSColor(color)
        guard let srgb = nsColor.usingColorSpace(.sRGB) else {
            XCTFail("Could not convert color to sRGB", file: file, line: line)
            return
        }
        var r: CGFloat = 0
        var g: CGFloat = 0
        var b: CGFloat = 0
        var a: CGFloat = 0
        srgb.getRed(&r, green: &g, blue: &b, alpha: &a)
        XCTAssertEqual(Double(r), red, accuracy: 0.01, "red mismatch", file: file, line: line)
        XCTAssertEqual(Double(g), green, accuracy: 0.01, "green mismatch", file: file, line: line)
        XCTAssertEqual(Double(b), blue, accuracy: 0.01, "blue mismatch", file: file, line: line)
    }
}
