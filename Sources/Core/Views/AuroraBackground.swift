import SwiftUI

/// The aurora: curtains of light that hang from the top of the bar and drift with the wind.
struct AuroraBackground: View {
    let palette: AuroraPalette
    let wind: Wind
    let front: WeatherFront
    let motion: CurtainMotion
    let freezeDate: Date?

    /// The curtains are soft and slow, so they need fewer frames than the particles.
    static let frameInterval: TimeInterval = 1.0 / 20.0

    var body: some View {
        GeometryReader { geometry in
            if freezeDate != nil {
                stillFrame(size: geometry.size)
                    // A new identity per palette lets one still frame fade into the next.
                    .id(palette)
                    .transition(.opacity)
            } else {
                TimelineView(.animation(minimumInterval: Self.frameInterval)) { timeline in
                    frame(at: timeline.date.timeIntervalSinceReferenceDate, size: geometry.size)
                }
            }
        }
    }

    private func stillFrame(size: CGSize) -> some View {
        Bench.curtainFrames += 1; if let d = freezeDate { motion.advance(to: d.timeIntervalSinceReferenceDate, wind: wind) }
        return curtain(size: size, isVisible: palette.maxOpacity > 0) { _ in palette }
    }

    private func frame(at now: TimeInterval, size: CGSize) -> some View {
        motion.advance(to: now, wind: wind)
        return curtain(size: size, isVisible: front.showsAurora(at: now), paletteAt: front.palettes(at: now))
    }

    /// A plain resizable image rather than a Canvas: the stretching is then left to the
    /// compositor instead of being redrawn on the CPU for every frame.
    @ViewBuilder
    private func curtain(size: CGSize, isVisible: Bool, paletteAt: (Double) -> AuroraPalette) -> some View {
        if isVisible, size.width > 0, size.height > 0, let image = Self.makeImage(from: AuroraCurtain.render(
            width: Double(size.width),
            phase: motion.phase,
            time: motion.time,
            lean: motion.lean,
            paletteAt: paletteAt
        )) {
            Image(decorative: image, scale: 1)
                .resizable()
                .interpolation(.medium)
                .frame(width: size.width, height: size.height)
        }
    }

    static func makeImage(from bitmap: AuroraCurtain.Bitmap) -> CGImage? {
        guard let provider = CGDataProvider(data: Data(bitmap.pixels) as CFData),
              let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGImage(
            width: bitmap.columns,
            height: AuroraCurtain.rows,
            bitsPerComponent: 8,
            bitsPerPixel: 32,
            bytesPerRow: bitmap.columns * 4,
            space: colorSpace,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider,
            decode: nil,
            shouldInterpolate: true,
            intent: .defaultIntent
        )
    }
}
