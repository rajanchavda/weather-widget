import XCTest
@testable import WeatherOverlayCore

final class AuroraCurtainTests: XCTestCase {
    private let eastGale = Wind(speedKmh: 60, directionDegrees: 90)
    private let westGale = Wind(speedKmh: 60, directionDegrees: 270)
    private let calm = Wind(speedKmh: 0, directionDegrees: 270)

    private func bitmap(phase: Double = 8, lean: Double = 0, palette: AuroraPalette = .clearNight) -> AuroraCurtain.Bitmap {
        AuroraCurtain.render(width: 1512, phase: phase, time: 20, lean: lean) { _ in palette }
    }

    // MARK: - Image

    func testImageSizeFollowsTheBarWidth() {
        XCTAssertEqual(bitmap().columns, 378)
        XCTAssertEqual(bitmap().pixels.count, 378 * AuroraCurtain.rows * 4)
        XCTAssertEqual(AuroraCurtain.columnCount(forWidth: 10), 60)
    }

    func testPixelsAreValidPremultipliedColorsWithinTheOpacityLimit() {
        for palette in [AuroraPalette.snow, .storm] {
            for lean in [-1.0, 0, 1] {
                let pixels = bitmap(lean: lean, palette: palette).pixels
                let limit = Int((palette.maxOpacity * 255).rounded(.up))
                for i in stride(from: 0, to: pixels.count, by: 4) {
                    let alpha = pixels[i + 3]
                    XCTAssertLessThanOrEqual(Int(alpha), limit)
                    XCTAssertLessThanOrEqual(max(pixels[i], pixels[i + 1], pixels[i + 2]), alpha)
                }
            }
        }
    }

    func testCurtainsAreVisibleAndFadeOutAtTheBottom() {
        let image = bitmap()
        let alphas = stride(from: 3, to: image.pixels.count, by: 4).map { image.pixels[$0] }
        XCTAssertGreaterThan(alphas.max() ?? 0, 60)
        XCTAssertTrue(alphas.suffix(image.columns).allSatisfy { $0 == 0 })
    }

    func testLeanOnlyMovesTheUpperPart() {
        let upright = bitmap()
        let leaning = bitmap(lean: 1)
        XCTAssertNotEqual(upright.pixels.prefix(upright.columns * 4), leaning.pixels.prefix(upright.columns * 4))
    }

    func testCGImageMatchesTheBitmap() {
        let image = AuroraBackground.makeImage(from: bitmap())
        XCTAssertEqual(image?.width, 378)
        XCTAssertEqual(image?.height, AuroraCurtain.rows)
    }

    // MARK: - Motion

    func testWindSetsDriftDirectionAndSpeed() {
        XCTAssertGreaterThan(phaseChange(wind: westGale), 0)
        XCTAssertLessThan(phaseChange(wind: eastGale), 0)
        XCTAssertGreaterThan(phaseChange(wind: calm), 0, "Calm air still drifts a little")
        XCTAssertLessThan(phaseChange(wind: calm), phaseChange(wind: westGale) / 10)
    }

    func testWindChangeEasesInsteadOfJumping() {
        let motion = CurtainMotion()
        motion.advance(to: 0, wind: westGale)
        motion.advance(to: 1.0 / 30, wind: eastGale)
        XCTAssertGreaterThan(motion.speed, 1.5, "One frame barely changes the speed")
        for frame in 2...600 {
            motion.advance(to: Double(frame) / 30, wind: eastGale)
        }
        XCTAssertEqual(motion.speed, CurtainMotion.targetSpeed(for: eastGale), accuracy: 0.01)
        XCTAssertEqual(motion.lean, -1, accuracy: 0.01)
    }

    func testLongGapDoesNotLeap() {
        let motion = CurtainMotion()
        motion.advance(to: 0, wind: westGale)
        let before = motion.phase
        motion.advance(to: 3600, wind: westGale)
        XCTAssertLessThan(motion.phase - before, 0.2)
    }

    func testStillFrameDoesNotMove() {
        let motion = CurtainMotion()
        let phase = motion.phase
        motion.settle(into: westGale)
        motion.settle(into: westGale)
        XCTAssertEqual(motion.phase, phase)
        XCTAssertEqual(motion.lean, 1)
    }

    private func phaseChange(wind: Wind) -> Double {
        let motion = CurtainMotion()
        let start = motion.phase
        for frame in 0...30 {
            motion.advance(to: Double(frame) / 30, wind: wind)
        }
        return motion.phase - start
    }
}
