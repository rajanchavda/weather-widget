import Foundation

/// What the overlay is showing. Two equal scenes look the same.
struct AuroraScene: Equatable {
    var weatherCode: Int
    var isNight: Bool
    var showsRain: Bool
    /// Hover preview from the Try Different Aurora menu.
    var isPreview: Bool

    var palette: AuroraPalette { .forWeather(code: weatherCode, isNight: isNight) }

    /// Codes that can draw falling rain.
    static func isRainy(_ code: Int) -> Bool {
        (51...67).contains(code) || (80...82).contains(code) || (95...99).contains(code)
    }

    func looksLike(_ other: AuroraScene) -> Bool {
        weatherCode == other.weatherCode && isNight == other.isNight && showsRain == other.showsRain
    }
}

/// How one scene gives way to the next.
struct WeatherChange: Equatable {
    enum Style: Equatable {
        /// Everywhere at once.
        case fade
        /// Across the bar, starting from the side the wind comes from.
        case sweep
    }

    var style: Style
    var duration: TimeInterval
    /// 1 enters from the left and moves right, -1 the other way.
    var direction: Double

    static let sweepDuration: TimeInterval = 3.0
    static let previewSweepDuration: TimeInterval = 1.0
    static let fadeDuration: TimeInterval = 1.5
    /// Width of the soft leading edge, as a share of the bar.
    static let edgeWidth = 0.25
    /// How far rain, snow and the other effects trail behind the color.
    static let effectsLag = 0.18

    /// How much of the new scene shows at `position` (0 left, 1 right), 0 to 1.
    func coverage(at position: Double, progress: Double, lag: Double = 0) -> Double {
        switch style {
        case .fade:
            return AuroraCurtain.smoothstep(progress)
        case .sweep:
            let traveled = direction < 0 ? 1 - position : position
            let front = progress * (1 + Self.edgeWidth + Self.effectsLag) - lag
            return AuroraCurtain.smoothstep((front - traveled) / Self.edgeWidth)
        }
    }
}

/// Remembers the scene on screen and decides how each new one arrives.
/// A plain class, not observed: it is updated while the overlay's body is evaluated.
final class WeatherFront {
    /// A scene that changes this soon after the overlay appears (launch, wake, a rebuilt
    /// window) is the current weather catching up, not new weather, so it does not sweep.
    static let settlingTime: TimeInterval = 10

    private struct Layer {
        let palette: AuroraPalette
        let change: WeatherChange
        let startedAt: TimeInterval
    }

    private(set) var change = WeatherChange(style: .fade, duration: WeatherChange.fadeDuration, direction: 1)
    private var scene: AuroraScene?
    private var appearedAt: TimeInterval = 0
    private var hadData = false
    private var basePalette = AuroraPalette.unknown
    private var layers: [Layer] = []

    /// Call with every evaluation of the overlay; repeated calls with the same scene do nothing.
    func update(to newScene: AuroraScene, wind: Wind, hasData: Bool, isStill: Bool, now: TimeInterval) {
        defer { hadData = hasData }
        guard let old = scene else {
            scene = newScene
            appearedAt = now
            basePalette = newScene.palette
            return
        }
        scene = newScene
        guard !newScene.looksLike(old) else { return }

        let isPreview = old.isPreview || newScene.isPreview
        let isSettling = !hadData || now - appearedAt < Self.settlingTime
        let isNewWeather = newScene.weatherCode != old.weatherCode || newScene.showsRain != old.showsRain
        let sweeps = !isStill && isNewWeather && (isPreview || !isSettling)
        dropFinishedLayers(at: now)
        change = WeatherChange(
            style: sweeps ? .sweep : .fade,
            duration: sweeps
                ? (isPreview ? WeatherChange.previewSweepDuration : WeatherChange.sweepDuration)
                : WeatherChange.fadeDuration,
            direction: wind.pushDirection
        )
        layers.append(Layer(palette: newScene.palette, change: change, startedAt: now))
    }

    /// The colors across the bar at `now`. A change that starts before the last one has
    /// finished is laid over it, so quick changes never snap.
    func palettes(at now: TimeInterval) -> (Double) -> AuroraPalette {
        dropFinishedLayers(at: now)
        let base = basePalette
        let active = layers.map { layer in
            (layer.palette, layer.change, min(max((now - layer.startedAt) / layer.change.duration, 0), 1))
        }
        return { position in
            active.reduce(base) { result, layer in
                result.mixed(with: layer.0, amount: layer.1.coverage(at: position, progress: layer.2))
            }
        }
    }

    /// False once overcast or fog has fully taken over.
    func showsAurora(at now: TimeInterval) -> Bool {
        dropFinishedLayers(at: now)
        return basePalette.maxOpacity > 0 || layers.contains { $0.palette.maxOpacity > 0 }
    }

    private func dropFinishedLayers(at now: TimeInterval) {
        while let first = layers.first, now - first.startedAt >= first.change.duration {
            basePalette = first.palette
            layers.removeFirst()
        }
    }
}
