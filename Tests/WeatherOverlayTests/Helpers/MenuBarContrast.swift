import Foundation

/// WCAG contrast of menu bar text over two reference wallpapers. Colors are sRGB, 0-255.
enum MenuBarContrast {
    static let darkWallpaper = SIMD3<Double>(30, 40, 55)
    static let lightWallpaper = SIMD3<Double>(200, 215, 230)

    static func whiteText(on color: SIMD3<Double>) -> Double { 1.05 / (luminance(color) + 0.05) }
    static func blackText(on color: SIMD3<Double>) -> Double { (luminance(color) + 0.05) / 0.05 }

    private static func luminance(_ color: SIMD3<Double>) -> Double {
        func linear(_ channel: Double) -> Double {
            let c = channel / 255
            return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(color.x) + 0.7152 * linear(color.y) + 0.0722 * linear(color.z)
    }
}

extension SIMD3 where Scalar == Double {
    func covered(by color: SIMD3<Double>, opacity: Double) -> SIMD3<Double> {
        self + (color - self) * opacity
    }
}
