import Foundation

/// Colors of the aurora curtains for one kind of weather. Channels run 0-255 in sRGB.
struct AuroraPalette: Hashable {
    /// The bright lower edge of each fold.
    var low: SIMD3<Double>
    /// The fading upper part.
    var high: SIMD3<Double>
    /// How quickly overlapping light builds up toward `maxOpacity`.
    var density: Double
    /// Upper limit, so menu bar text stays readable on light and dark wallpapers.
    var maxOpacity: Double

    // Coral over gold, because gold alone turns gray on a blue wallpaper and brown on a dark one.
    static let clearDay = AuroraPalette(low: [255, 210, 72], high: [255, 140, 124], density: 1.3, maxOpacity: 0.43)
    static let clearNight = AuroraPalette(low: [92, 226, 190], high: [112, 104, 232], density: 1.0, maxOpacity: 0.42)
    static let cloud = AuroraPalette(low: [176, 190, 210], high: [120, 146, 190], density: 0.75, maxOpacity: 0.40)
    static let fogDay = AuroraPalette(low: [226, 222, 214], high: [176, 186, 200], density: 0.8, maxOpacity: 0.36)
    static let fogNight = AuroraPalette(low: [122, 140, 172], high: [70, 86, 120], density: 0.8, maxOpacity: 0.40)
    static let rain = AuroraPalette(low: [74, 142, 255], high: [120, 104, 226], density: 1.0, maxOpacity: 0.45)
    static let snow = AuroraPalette(low: [232, 250, 255], high: [132, 214, 246], density: 1.0, maxOpacity: 0.36)
    static let storm = AuroraPalette(low: [126, 84, 214], high: [52, 36, 120], density: 1.25, maxOpacity: 0.45)
    static let unknown = AuroraPalette(low: [96, 156, 240], high: [96, 120, 214], density: 0.7, maxOpacity: 0.40)

    static func forWeather(code: Int, isNight: Bool) -> AuroraPalette {
        switch code {
        case 0, 1: return isNight ? .clearNight : .clearDay
        case 2, 3: return .cloud
        case 45, 48: return isNight ? .fogNight : .fogDay
        case 51...67, 80...82: return .rain
        case 71...77, 85...86: return .snow
        case 95...99: return .storm
        default: return .unknown
        }
    }

    func mixed(with other: AuroraPalette, amount: Double) -> AuroraPalette {
        AuroraPalette(
            low: low + (other.low - low) * amount,
            high: high + (other.high - high) * amount,
            density: density + (other.density - density) * amount,
            maxOpacity: maxOpacity + (other.maxOpacity - maxOpacity) * amount
        )
    }
}
