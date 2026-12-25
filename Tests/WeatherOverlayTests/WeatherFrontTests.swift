import XCTest
@testable import WeatherOverlayCore

final class WeatherFrontTests: XCTestCase {
    private let westWind = Wind(speedKmh: 20, directionDegrees: 270)
    private let eastWind = Wind(speedKmh: 20, directionDegrees: 90)

    private func scene(_ code: Int, night: Bool = false, rain: Bool = false, preview: Bool = false) -> AuroraScene {
        AuroraScene(weatherCode: code, isNight: night, showsRain: rain, isPreview: preview)
    }

    /// A front that has been showing clear weather since 0.
    private func settledFront(hasData: Bool = true) -> WeatherFront {
        let front = WeatherFront()
        front.update(to: scene(0), wind: westWind, hasData: hasData, isStill: false, now: 0)
        return front
    }

    // MARK: - Coverage

    func testSweepStartsHiddenAndEndsCovered() {
        for direction in [1.0, -1] {
            for lag in [0, WeatherChange.effectsLag] {
                let change = WeatherChange(style: .sweep, duration: 3, direction: direction)
                for position in [0.0, 0.5, 1] {
                    XCTAssertEqual(change.coverage(at: position, progress: 0, lag: lag), 0)
                    XCTAssertEqual(change.coverage(at: position, progress: 1, lag: lag), 1, accuracy: 0.0001)
                }
            }
        }
    }

    func testSweepEntersFromTheWindwardSide() {
        let fromLeft = WeatherChange(style: .sweep, duration: 3, direction: 1)
        XCTAssertGreaterThan(fromLeft.coverage(at: 0.1, progress: 0.4), fromLeft.coverage(at: 0.9, progress: 0.4))
        let fromRight = WeatherChange(style: .sweep, duration: 3, direction: -1)
        XCTAssertLessThan(fromRight.coverage(at: 0.1, progress: 0.4), fromRight.coverage(at: 0.9, progress: 0.4))
    }

    func testEffectsTrailTheColor() {
        let change = WeatherChange(style: .sweep, duration: 3, direction: 1)
        XCTAssertGreaterThan(
            change.coverage(at: 0.4, progress: 0.4),
            change.coverage(at: 0.4, progress: 0.4, lag: WeatherChange.effectsLag)
        )
    }

    func testFadeIsTheSameEverywhere() {
        let change = WeatherChange(style: .fade, duration: 1.5, direction: 1)
        XCTAssertEqual(change.coverage(at: 0, progress: 0.3), change.coverage(at: 1, progress: 0.3))
    }

    // MARK: - Choosing the change

    func testNewWeatherSweepsWithTheWind() {
        let front = settledFront()
        front.update(to: scene(61, rain: true), wind: eastWind, hasData: true, isStill: false, now: 60)
        XCTAssertEqual(front.change, WeatherChange(style: .sweep, duration: 3, direction: -1))
    }

    func testNightfallFades() {
        let front = settledFront()
        front.update(to: scene(0, night: true), wind: westWind, hasData: true, isStill: false, now: 60)
        XCTAssertEqual(front.change.style, .fade)
        XCTAssertEqual(front.change.duration, 1.5)
    }

    func testRainStartingUnderTheSameCodeSweeps() {
        let front = WeatherFront()
        front.update(to: scene(61), wind: westWind, hasData: true, isStill: false, now: 0)
        front.update(to: scene(61, rain: true), wind: westWind, hasData: true, isStill: false, now: 60)
        XCTAssertEqual(front.change.style, .sweep)
    }

    func testFirstWeatherAfterLaunchDoesNotSweepHoweverLateItArrives() {
        let front = settledFront(hasData: false)
        front.update(to: scene(71), wind: westWind, hasData: true, isStill: false, now: 60)
        XCTAssertEqual(front.change.style, .fade)
    }

    func testWeatherCatchingUpAfterWakeDoesNotSweep() {
        let front = settledFront()
        front.update(to: scene(71), wind: westWind, hasData: true, isStill: false, now: 3)
        XCTAssertEqual(front.change.style, .fade)
    }

    func testHoverPreviewSweepsQuicklyInAndOut() {
        let front = settledFront()
        front.update(to: scene(71, preview: true), wind: westWind, hasData: true, isStill: false, now: 2)
        XCTAssertEqual(front.change, WeatherChange(style: .sweep, duration: 1, direction: 1))
        front.update(to: scene(0), wind: westWind, hasData: true, isStill: false, now: 4)
        XCTAssertEqual(front.change, WeatherChange(style: .sweep, duration: 1, direction: 1))
    }

    func testStillFramesNeverSweep() {
        let front = settledFront()
        front.update(to: scene(71), wind: westWind, hasData: true, isStill: true, now: 60)
        XCTAssertEqual(front.change.style, .fade)
    }

    func testOnlyRainyCodesDrawRain() {
        for code in [51, 55, 56, 67, 80, 82, 95, 99] { XCTAssertTrue(AuroraScene.isRainy(code), "\(code)") }
        for code in [0, 3, 45, 48, 71, 77, 85, 86] { XCTAssertFalse(AuroraScene.isRainy(code), "\(code)") }
    }

    // MARK: - Colors

    func testColorsSweepAcrossAndSettle() {
        let front = settledFront()
        front.update(to: scene(71), wind: westWind, hasData: true, isStill: false, now: 60)

        XCTAssertEqual(front.palettes(at: 60)(0.5), .clearDay)
        let midway = front.palettes(at: 61.5)
        XCTAssertEqual(midway(0).low.x, AuroraPalette.snow.low.x, accuracy: 0.0001)
        XCTAssertEqual(midway(1), .clearDay)
        XCTAssertEqual(front.palettes(at: 63)(1), .snow)
    }

    func testAuroraIsGoneOnceOvercastHasTakenOver() {
        let front = settledFront()
        front.update(to: scene(3), wind: westWind, hasData: true, isStill: false, now: 60)
        XCTAssertTrue(front.showsAurora(at: 61.5))
        XCTAssertFalse(front.showsAurora(at: 63))
        front.update(to: scene(0), wind: westWind, hasData: true, isStill: false, now: 90)
        XCTAssertTrue(front.showsAurora(at: 90.1))
    }

    func testRepeatedUpdatesDoNotRestartTheChange() {
        let front = settledFront()
        for now in [60.0, 61, 62] {
            front.update(to: scene(71), wind: westWind, hasData: true, isStill: false, now: now)
        }
        XCTAssertEqual(front.palettes(at: 63)(1), .snow)
    }

    func testInterruptedChangeContinuesFromWhatIsOnScreen() {
        let front = settledFront()
        front.update(to: scene(71), wind: westWind, hasData: true, isStill: false, now: 60)
        let before = front.palettes(at: 61.5)
        front.update(to: scene(95), wind: westWind, hasData: true, isStill: false, now: 61.5)
        let after = front.palettes(at: 61.5)
        for position in [0.0, 0.3, 0.6, 1] {
            XCTAssertEqual(before(position), after(position))
        }
        XCTAssertEqual(front.palettes(at: 65)(0.5), .storm)
    }
}
