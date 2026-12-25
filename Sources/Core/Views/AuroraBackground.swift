import SwiftUI

/// The aurora: curtains of light that hang from the top of the bar and drift with the wind.
struct AuroraBackground: View {
    let palette: AuroraPalette
    let wind: Wind
    let front: WeatherFront
    let motion: CurtainMotion
    let freezeDate: Date?

    var body: some View {
        if freezeDate != nil {
            Canvas { context, size in
                Bench.curtainFrames += 1; if let d = freezeDate { motion.advance(to: d.timeIntervalSinceReferenceDate, wind: wind) }
                draw(in: &context, size: size) { _ in palette }
            }
            // A new identity per palette lets one still frame fade into the next.
            .id(palette)
            .transition(.opacity)
        } else {
            TimelineView(.animation(minimumInterval: OverlayAnimation.frameInterval)) { timeline in
                Canvas { context, size in
                    let now = timeline.date.timeIntervalSinceReferenceDate
                    motion.advance(to: now, wind: wind)
                    Bench.curtainFrames += 1
                    draw(in: &context, size: size, paletteAt: front.palettes(at: now))
                }
            }
        }
    }

    private func draw(in context: inout GraphicsContext, size: CGSize, paletteAt: (Double) -> AuroraPalette) {
        guard size.width > 0, size.height > 0 else { return }
        let bitmap = AuroraCurtain.render(
            width: Double(size.width),
            phase: motion.phase,
            time: motion.time,
            lean: motion.lean,
            paletteAt: paletteAt
        )
        guard let image = Self.makeImage(from: bitmap) else { return }
        context.draw(
            Image(decorative: image, scale: 1).interpolation(.high),
            in: CGRect(origin: .zero, size: size)
        )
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
