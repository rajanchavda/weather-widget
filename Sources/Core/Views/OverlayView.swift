import SwiftUI

enum OverlayAnimation {
    /// Effects are slow-moving, so 30 fps looks the same as the display's native rate
    /// (up to 120 Hz on ProMotion) at a fraction of the redraws.
    static let frameInterval: TimeInterval = 1.0 / 30.0

    /// Rain and snow start with a few particles and reach full strength over this long.
    static let particleRampDuration: TimeInterval = 4.0
    static let particleFadeInDuration: TimeInterval = 1.0

    /// Opacity multiplier for particle `index` of `count`, `elapsed` seconds after the effect appeared.
    /// Particles join one after another across the ramp, each fading in so none pops into view mid-fall.
    static func particleRampOpacity(index: Int, count: Int, elapsed: TimeInterval) -> Double {
        guard count > 0 else { return 1 }
        let start = particleRampDuration * Double(index) / Double(count)
        return min(max((elapsed - start) / particleFadeInDuration, 0), 1)
    }
}

@MainActor struct OverlayView: View {
    @ObservedObject var weatherManager: WeatherManager
    @ObservedObject var settings: OverlaySettings
    @ObservedObject private var benchClock = Bench.clock
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var freezeTimestamp: Date = Date()
    @State private var front = WeatherFront()
    @State private var curtainMotion = CurtainMotion()

    /// Eco Mode and the system's Reduce Motion setting both show one still frame.
    private var isStill: Bool {
        settings.ecoMode || reduceMotion
    }

    private var freezeDate: Date? {
        benchClock.date ?? (isStill ? freezeTimestamp : nil)
    }

    var body: some View {
        let scene = currentScene()
        front.update(
            to: scene,
            wind: weatherManager.wind,
            hasData: weatherManager.hasData,
            isStill: isStill,
            now: Date().timeIntervalSinceReferenceDate
        )
        // Linear, because the soft edge of the change is shaped by its mask.
        return overlay(scene: scene)
            .animation(.linear(duration: front.change.duration), value: scene)
            .animation(.easeInOut(duration: 0.5), value: settings.showAurora)
            .animation(.easeInOut(duration: 0.5), value: settings.showBottomLine)
            .animation(.easeInOut(duration: 0.3), value: settings.brightness)
            .onChange(of: scene) { _ in
                if isStill {
                    freezeTimestamp = Date()
                }
            }
            .onChange(of: isStill) { _ in
                freezeTimestamp = Date()
            }
    }

    private func overlay(scene: AuroraScene) -> some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                if settings.showAurora {
                    let code = scene.weatherCode

                    // The aurora toggle fades this group as a whole; the layers inside only
                    // move when the weather changes.
                    ZStack(alignment: .bottom) {
                        if !Bench.hideCurtain { AuroraBackground(
                            palette: scene.palette,
                            wind: weatherManager.wind,
                            front: front,
                            motion: curtainMotion,
                            freezeDate: freezeDate
                        ) }

                        if scene.isNight && code >= 0 && code <= 2 {
                            StarsView(width: geometry.size.width, height: geometry.size.height, freezeDate: freezeDate)
                                .transition(.weatherChange(front))
                        }

                        // Partly cloudy keeps the sun (or stars) behind its clouds; overcast hides them.
                        if code >= 0 && code <= 2 && !scene.isNight {
                            SunView(width: geometry.size.width, height: geometry.size.height, freezeDate: freezeDate)
                                .id("sun")
                                .transition(.weatherChange(front))
                        }

                        if let cover = CloudView.CloudCover(weatherCode: code) {
                            CloudView(width: geometry.size.width, height: geometry.size.height, cover: cover, isNight: scene.isNight, freezeDate: freezeDate)
                                .id("clouds-\(code)-\(scene.isNight)")
                                .transition(.weatherChange(front))
                        }

                        if code == 45 || code == 48 {
                            FogView(width: geometry.size.width, height: geometry.size.height / 2, isNight: scene.isNight, freezeDate: freezeDate)
                                .frame(height: geometry.size.height / 2)
                                .frame(maxHeight: .infinity, alignment: .top)
                                .clipped()
                                .id("fog")
                                .transition(.weatherChange(front))
                        }

                        if code >= 51 && code <= 55 && scene.showsRain {
                            RainView(width: geometry.size.width, height: geometry.size.height, intensity: .drizzle, freezeDate: freezeDate)
                                .id("rain-drizzle")
                                .transition(.weatherChange(front))
                        }

                        if code >= 56 && code <= 67 && scene.showsRain {
                            RainView(width: geometry.size.width, height: geometry.size.height, intensity: .light, freezeDate: freezeDate)
                                .id("rain-light")
                                .transition(.weatherChange(front))
                        }

                        if code >= 80 && code <= 82 && scene.showsRain {
                            RainView(width: geometry.size.width, height: geometry.size.height, intensity: .medium, freezeDate: freezeDate)
                                .id("rain-medium")
                                .transition(.weatherChange(front))
                        }

                        if code >= 95 && code <= 99 && scene.showsRain {
                            RainView(width: geometry.size.width, height: geometry.size.height, intensity: .heavy, freezeDate: freezeDate)
                                .id("rain-heavy")
                                .transition(.weatherChange(front))
                        }

                        if let intensity = SnowView.SnowIntensity(weatherCode: code) {
                            SnowView(width: geometry.size.width, height: geometry.size.height, intensity: intensity, freezeDate: freezeDate)
                                .id("snow-\(intensity)")
                                .transition(.weatherChange(front))
                        }
                    }
                    .transition(.opacity)
                }

                if settings.showBottomLine && weatherManager.hourlyTemps.count >= 12 {
                    TemperatureLineView(
                        temps: weatherManager.hourlyTemps,
                        width: geometry.size.width,
                        height: geometry.size.height
                    )
                    .transition(.opacity)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .opacity(settings.brightness)
        }
    }

    private func currentScene() -> AuroraScene {
        let code = getEffectiveWeatherCode()
        return AuroraScene(
            weatherCode: code,
            isNight: checkIsNight(),
            showsRain: AuroraScene.isRainy(code) && shouldShowRainAnimation(),
            isPreview: settings.isPreviewing
        )
    }

    private func checkIsNight() -> Bool {
        let isNight = settings.isPreviewing ? settings.previewIsNight : settings.manualIsNight
        if let nightValue = isNight {
            return nightValue
        }
        return weatherManager.isNight
    }

    private func getEffectiveWeatherCode() -> Int {
        let code = settings.isPreviewing ? settings.previewWeatherCode : settings.manualWeatherCode
        return code ?? weatherManager.weatherCode
    }

    /// Rain particles require precipitation, but aurora hover preview always shows them.
    private func shouldShowRainAnimation() -> Bool {
        if settings.isPreviewing { return true }
        return (weatherManager.currentPrecipitation ?? 0) > 0
    }
}
