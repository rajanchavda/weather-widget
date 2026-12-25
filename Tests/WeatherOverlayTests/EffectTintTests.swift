import XCTest
@testable import WeatherOverlayCore

/// Menu bar text is white over a dark wallpaper and black over a light one. Each effect is
/// checked at its strongest, on top of the strongest aurora it appears with.
final class EffectTintTests: XCTestCase {
    private let clouds: [(tint: EffectTint, aurora: AuroraPalette)] = [
        (.cloudFew, .clearDay), (.cloudPartly, .cloud), (.cloudOvercast, .none),
        (.cloudNight, .clearNight), (.cloudNight, .cloud), (.cloudOvercastNight, .none)
    ]

    /// 4.5:1 is the WCAG AA contrast for text.
    func testTextStaysReadableOverBroadEffects() {
        let broad = clouds + [(.fogDay, .none), (.fogNight, .none), (.lightning, .storm)]
        for (tint, aurora) in broad {
            assertContrast(tint, over: aurora, atLeast: 4.5)
        }
    }

    /// 3:1 is the WCAG AA contrast for graphics: flakes, drops and stars must never pass for text.
    func testSmallEffectsStandApartFromText() {
        let small: [(tint: EffectTint, aurora: AuroraPalette)] = [
            (.sun, .clearDay), (.sun, .cloud), (.star, .clearNight), (.star, .cloud),
            (.snow, .snow), (.rain, .rain), (.rain, .storm)
        ]
        for (tint, aurora) in small {
            assertContrast(tint, over: aurora, atLeast: 3)
        }
    }

    func testBlackTextStaysReadableOverTheUndersideOfClouds() throws {
        let shade = try XCTUnwrap(EffectTint.cloudShades.min())
        for (tint, aurora) in clouds {
            for light in [aurora.low, aurora.high] {
                let onLight = MenuBarContrast.lightWallpaper
                    .covered(by: light, opacity: aurora.maxOpacity)
                    .covered(by: tint.color * shade, opacity: tint.maxOpacity)
                XCTAssertGreaterThanOrEqual(MenuBarContrast.blackText(on: onLight), 4.5, "Black text over \(tint)")
            }
        }
    }

    private func assertContrast(_ tint: EffectTint, over aurora: AuroraPalette, atLeast minimum: Double) {
        for light in [aurora.low, aurora.high] {
            let onDark = MenuBarContrast.darkWallpaper
                .covered(by: light, opacity: aurora.maxOpacity)
                .covered(by: tint.color, opacity: tint.maxOpacity)
            let onLight = MenuBarContrast.lightWallpaper
                .covered(by: light, opacity: aurora.maxOpacity)
                .covered(by: tint.color, opacity: tint.maxOpacity)
            XCTAssertGreaterThanOrEqual(MenuBarContrast.whiteText(on: onDark), minimum, "White text over \(tint)")
            XCTAssertGreaterThanOrEqual(MenuBarContrast.blackText(on: onLight), minimum, "Black text over \(tint)")
        }
    }
}
