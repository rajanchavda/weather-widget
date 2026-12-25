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
    static let clearDay = AuroraPalette(low: [255, 206, 72], high: [255, 136, 116], density: 1.3, maxOpacity: 0.36)
    static let clearNight = AuroraPalette(low: [92, 226, 190], high: [112, 104, 232], density: 1.0, maxOpacity: 0.38)
    static let cloud = AuroraPalette(low: [112, 156, 220], high: [104, 132, 196], density: 0.75, maxOpacity: 0.38)
    static let rain = AuroraPalette(low: [74, 142, 255], high: [120, 104, 226], density: 1.0, maxOpacity: 0.45)
    static let snow = AuroraPalette(low: [150, 214, 250], high: [112, 176, 240], density: 1.0, maxOpacity: 0.36)
    static let storm = AuroraPalette(low: [126, 84, 214], high: [52, 36, 120], density: 1.25, maxOpacity: 0.45)
    /// Overcast and fog hide the sky, so they have no aurora. The colors only show while it fades out.
    static let none = AuroraPalette(low: cloud.low, high: cloud.high, density: cloud.density, maxOpacity: 0)
    static let unknown = AuroraPalette(low: [96, 156, 240], high: [96, 120, 214], density: 0.7, maxOpacity: 0.40)

    static func forWeather(code: Int, isNight: Bool) -> AuroraPalette {
        switch code {
        case 0, 1: return isNight ? .clearNight : .clearDay
        case 2: return .cloud
        case 3, 45, 48: return .none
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
