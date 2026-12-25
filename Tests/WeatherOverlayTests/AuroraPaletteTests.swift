import XCTest
@testable import WeatherOverlayCore

final class AuroraPaletteTests: XCTestCase {
    private let all: [AuroraPalette] = [
        .clearDay, .clearNight, .cloud, .none, .rain, .snow, .storm, .unknown
    ]

    func testEveryWeatherCodeHasItsColors() {
        let expected: [(codes: [Int], day: AuroraPalette, night: AuroraPalette)] = [
            ([0, 1], .clearDay, .clearNight),
            ([2], .cloud, .cloud),
            ([3, 45, 48], .none, .none),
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
        for palette in all {
            for color in [palette.low, palette.high] {
                let onDark = MenuBarContrast.darkWallpaper.covered(by: color, opacity: palette.maxOpacity)
                let onLight = MenuBarContrast.lightWallpaper.covered(by: color, opacity: palette.maxOpacity)
                XCTAssertGreaterThanOrEqual(MenuBarContrast.whiteText(on: onDark), 4.5, "White text over \(palette)")
                XCTAssertGreaterThanOrEqual(MenuBarContrast.blackText(on: onLight), 4.5, "Black text over \(palette)")
            }
        }
    }

    func testMixing() {
        XCTAssertEqual(AuroraPalette.rain.mixed(with: .snow, amount: 0), .rain)
        let half = AuroraPalette.rain.mixed(with: .snow, amount: 0.5)
        XCTAssertEqual(half.low.x, (74 + 150) / 2, accuracy: 0.0001)
        XCTAssertEqual(half.maxOpacity, (0.45 + 0.36) / 2, accuracy: 0.0001)
    }
}
