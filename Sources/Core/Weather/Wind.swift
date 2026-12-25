import Foundation

struct Wind: Equatable {
    let speedKmh: Double
    /// Where the wind comes from, in degrees: 0 north, 90 east, 180 south, 270 west.
    let directionDegrees: Double

    /// Used until the first reading arrives, or when a reading has no wind.
    static let lightBreeze = Wind(speedKmh: 10, directionDegrees: 270)
    /// Speeds above this look the same.
    static let maxVisibleSpeedKmh = 60.0

    init(speedKmh: Double, directionDegrees: Double) {
        self.speedKmh = speedKmh
        self.directionDegrees = directionDegrees
    }

    init(speedKmh: Double?, directionDegrees: Double?) {
        self.init(
            speedKmh: speedKmh ?? Self.lightBreeze.speedKmh,
            directionDegrees: directionDegrees ?? Self.lightBreeze.directionDegrees
        )
    }

    /// 1 when the wind pushes things right (from the west), -1 when it pushes them left.
    /// A due north or south wind has no sideways part; it counts as pushing right.
    var pushDirection: Double {
        // The tolerance absorbs sin(180°), which is not exactly zero.
        sin(directionDegrees * .pi / 180) > 1e-9 ? -1 : 1
    }

    /// 0 for calm air to 1 for a gale.
    var strength: Double {
        min(max(speedKmh, 0), Self.maxVisibleSpeedKmh) / Self.maxVisibleSpeedKmh
    }
}
