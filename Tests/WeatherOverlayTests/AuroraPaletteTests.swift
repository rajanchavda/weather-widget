import XCTest
@testable import WeatherOverlayCore

final class AuroraPaletteTests: XCTestCase {
    private let all: [AuroraPalette] = [
        .clearDay, .clearNight, .cloud, .fogDay, .fogNight, .rain, .snow, .storm, .unknown
    ]

    func testEveryWeatherCodeHasItsColors() {
        let expected: [(codes: [Int], day: AuroraPalette, night: AuroraPalette)] = [
            ([0, 1], .clearDay, .clearNight),
            ([2, 3], .cloud, .cloud),
            ([45, 48], .fogDay, .fogNight),
            ([51, 55, 56, 61, 67, 80, 82], .rain, .rain),
            ([71, 77, 85, 86], .snow, .snow),
            ([95, 99], .storm, .storm),
            ([-1, 30, 100], .unknown, .unknown)
        ]
        for (codes, day, night) in expected {
            for code in codes {
                XCTAssertEqual(AuroraPalette.forWeather(code: code, isNight: false), day, "Code \(code) by day")
                XCTAssertEqual(AuroraPalette.forWeather(code: code, isNight: true), night, "Code \(code) by night")
            }
        }
    }

    /// 4.5:1 is the WCAG AA contrast for normal text. Menu bar text is white over a dark
    /// wallpaper and black over a light one; the curtains are taken at their strongest.
    func testMenuBarTextStaysReadableAtFullStrength() {
        let darkWallpaper = SIMD3<Double>(30, 40, 55)
        let lightWallpaper = SIMD3<Double>(200, 215, 230)
        for palette in all {
            for color in [palette.low, palette.high] {
                let onDark = darkWallpaper + (color - darkWallpaper) * palette.maxOpacity
                let onLight = lightWallpaper + (color - lightWallpaper) * palette.maxOpacity
                XCTAssertGreaterThanOrEqual(1.05 / (luminance(onDark) + 0.05), 4.5, "White text over \(palette)")
                XCTAssertGreaterThanOrEqual((luminance(onLight) + 0.05) / 0.05, 4.5, "Black text over \(palette)")
            }
        }
    }

    func testMixing() {
        XCTAssertEqual(AuroraPalette.rain.mixed(with: .snow, amount: 0), .rain)
        let half = AuroraPalette.rain.mixed(with: .snow, amount: 0.5)
        XCTAssertEqual(half.low.x, (74 + 232) / 2, accuracy: 0.0001)
        XCTAssertEqual(half.maxOpacity, (0.45 + 0.36) / 2, accuracy: 0.0001)
    }

    private func luminance(_ color: SIMD3<Double>) -> Double {
        func linear(_ channel: Double) -> Double {
            let c = channel / 255
            return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(color.x) + 0.7152 * linear(color.y) + 0.0722 * linear(color.z)
    }
}
