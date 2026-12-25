import Foundation

/// Draws the aurora curtains into a small RGBA image that the view stretches across the bar.
/// The stretching gives the soft edges, so no blur is needed.
enum AuroraCurtain {
    static let rows = 18
    static let pointsPerColumn = 4.0
    private static let foldCount = 3
    private static let columnsPerPhaseUnit = 30.0
    /// How far a gale pushes the top of a ray sideways, in columns.
    private static let maxShear = 33.0

    struct Bitmap {
        let columns: Int
        /// Premultiplied RGBA, `columns` × `rows`, top row first.
        let pixels: [UInt8]
    }

    static func columnCount(forWidth width: Double) -> Int {
        max(60, Int((width / pointsPerColumn).rounded()))
    }

    /// - Parameters:
    ///   - phase: Distance drifted so far. Growing values move the folds right.
    ///   - time: Seconds, for the slow change of the folds' shape.
    ///   - lean: -1 (gale to the left) to 1 (gale to the right).
    ///   - paletteAt: Colors at a position across the bar, 0 (left) to 1 (right).
    static func render(
        width: Double,
        phase: Double,
        time: Double,
        lean: Double,
        paletteAt: (Double) -> AuroraPalette
    ) -> Bitmap {
        let columns = columnCount(forWidth: width)
        // Leaning rays read their fold from a neighboring column, so the folds are
        // computed once per column, with a margin, instead of once per pixel.
        let margin = Int(maxShear) + 2
        let folds = (0..<foldCount).map {
            Fold(index: $0, columns: columns, margin: margin, phase: phase, time: time)
        }
        let palettes = (0..<columns).map { paletteAt((Double($0) + 0.5) / Double(columns)) }
        var lowLight = [Double](repeating: 0, count: columns)
        var highLight = lowLight
        var pixels = [UInt8](repeating: 0, count: columns * rows * 4)

        for row in 0..<rows {
            let y = Double(row) / Double(rows - 1)
            let shift = Double(margin) - (1 - y) * min(max(lean, -1), 1) * maxShear
            let whole = Int(shift.rounded(.down))
            let part = shift - Double(whole)
            let bottomFade = 1 - smoothstep((y - 0.7) / 0.3)

            // Row by row with plain buffers: this runs 20 times a second.
            for x in 0..<columns {
                lowLight[x] = 0
                highLight[x] = 0
            }
            for fold in folds {
                fold.edge.withUnsafeBufferPointer { edges in
                    fold.light.withUnsafeBufferPointer { lights in
                        glowTable.withUnsafeBufferPointer { glows in
                            for x in 0..<columns {
                                let left = x + whole
                                let edge = edges[left] + (edges[left + 1] - edges[left]) * part
                                let light = lights[left] + (lights[left + 1] - lights[left]) * part
                                let index = Int((edge - y + glowRange) * glowScale)
                                let glow = glows[min(max(index, 0), glows.count - 1)]
                                let brightness = glow * light
                                lowLight[x] += brightness * glow
                                highLight[x] += brightness * (1.25 - glow)
                            }
                        }
                    }
                }
            }

            for x in 0..<columns {
                let total = lowLight[x] + highLight[x]
                let palette = palettes[x]
                let opacity = palette.maxOpacity * buildUp(total * palette.density) * bottomFade
                let color = palette.low + (palette.high - palette.low) * (highLight[x] / (total + 1e-4))
                let offset = (row * columns + x) * 4
                pixels[offset] = UInt8(color.x * opacity)
                pixels[offset + 1] = UInt8(color.y * opacity)
                pixels[offset + 2] = UInt8(color.z * opacity)
                pixels[offset + 3] = UInt8((255 * opacity).rounded(.up))
            }
        }
        return Bitmap(columns: columns, pixels: pixels)
    }

    static func smoothstep(_ value: Double) -> Double {
        let x = min(max(value, 0), 1)
        return x * x * (3 - 2 * x)
    }

    /// One curtain fold: where its lower edge hangs and how bright it is, per column.
    private struct Fold {
        var edge: [Double]
        var light: [Double]

        init(index: Int, columns: Int, margin: Int, phase: Double, time: Double) {
            let i = Double(index)
            let count = columns + margin * 2
            edge = [Double](repeating: 0, count: count)
            light = [Double](repeating: 0, count: count)
            for column in 0..<count {
                let position = Double(column - margin) / AuroraCurtain.columnsPerPhaseUnit
                let f = position * (1 + i * 0.45) + i * 2.1 - phase * (0.5 + i * 0.22)
                edge[column] = 0.62 - i * 0.13 + 0.2 * sin(f * 1.1 + sin(f * 0.53 + time * 0.13) * 1.4)
                let envelope = 0.3 + 0.7 * (0.5 + 0.5 * sin(f * 0.63 + i + time * 0.09))
                let rays = 0.55 + 0.45 * sin(f * 7 + 3 * sin(f * 1.7 + time * 0.2)) * sin(f * 3.1 - time * 0.35)
                light[column] = envelope * rays * (1 - i * 0.18)
            }
        }
    }

    /// Overlapping light approaches full strength without ever clipping.
    private static func buildUp(_ light: Double) -> Double {
        buildUpTable[min(Int(light * buildUpScale), buildUpTable.count - 1)]
    }

    private static let buildUpScale = 400.0
    private static let buildUpTable: [Double] = (0...3200).map { 1 - exp(-Double($0) / buildUpScale * 1.8) }

    /// Light fades slowly above a fold's lower edge and quickly below it.
    private static let glowRange = 1.25
    private static let glowScale = 400.0
    private static let glowTable: [Double] = (0...Int(glowRange * 2 * glowScale)).map {
        let distance = Double($0) / glowScale - glowRange
        return distance > 0 ? exp(-distance * 2.6) : exp(distance * 13)
    }
}

/// Carries the curtains' position from frame to frame, so a change in wind bends the
/// motion instead of making the folds jump.
final class CurtainMotion {
    /// Seconds over which the curtains settle into a new wind.
    static let easeDuration = 2.0
    /// Longer gaps (a hidden window, a hiccup) count as this much, so nothing leaps.
    static let maxStep = 0.1

    private(set) var phase = 8.0
    private(set) var time = 20.0
    private(set) var lean = 0.0
    private(set) var speed = 0.0
    private var lastFrame: Double?

    static func targetSpeed(for wind: Wind) -> Double {
        wind.pushDirection * (0.12 + 1.68 * wind.strength)
    }

    static func targetLean(for wind: Wind) -> Double {
        wind.pushDirection * wind.strength
    }

    func advance(to now: Double, wind: Wind) {
        guard let last = lastFrame else {
            settle(into: wind)
            lastFrame = now
            return
        }
        let step = min(max(now - last, 0), Self.maxStep)
        lastFrame = now
        let ease = 1 - exp(-step / Self.easeDuration)
        speed += (Self.targetSpeed(for: wind) - speed) * ease
        lean += (Self.targetLean(for: wind) - lean) * ease
        phase += speed * step
        time += step
    }

    /// Takes on a wind at once, without moving. Used for the first frame and for still frames.
    func settle(into wind: Wind) {
        speed = Self.targetSpeed(for: wind)
        lean = Self.targetLean(for: wind)
    }
}
