import Foundation

/// The lightest color a weather effect uses and the most opaque it gets, however many of its
/// shapes overlap. The menu bar draws white text over most wallpapers, so no effect is white:
/// each is a mid-tone that white and black text both stand out from. The contrast is checked
/// in `EffectTintTests`, over the aurora the effect appears with.
struct EffectTint: Hashable {
    /// sRGB, 0-255.
    let color: SIMD3<Double>
    /// Applied to the finished layer.
    let maxOpacity: Double

    // Broad shapes that text can sit entirely on.
    static let fogDay = EffectTint(color: [150, 164, 186], maxOpacity: 0.62)
    static let fogNight = EffectTint(color: [110, 128, 160], maxOpacity: 0.60)
    static let cloudFew = EffectTint(color: [140, 156, 186], maxOpacity: 0.34)
    static let cloudPartly = EffectTint(color: [140, 156, 186], maxOpacity: 0.48)
    static let cloudOvercast = EffectTint(color: [146, 156, 176], maxOpacity: 0.66)
    static let cloudNight = EffectTint(color: [115, 125, 158], maxOpacity: 0.65)
    static let cloudOvercastNight = EffectTint(color: [82, 90, 115], maxOpacity: 0.60)
    /// Top, middle and underside of a cloud. The underside is what black text has to stand out from.
    static let cloudShades = [1, 0.88, 0.75]
    static let lightning = EffectTint(color: [180, 170, 255], maxOpacity: 0.25)

    // Small or thin shapes that pass behind a letter or two.
    static let sun = EffectTint(color: [255, 170, 60], maxOpacity: 0.55)
    static let star = EffectTint(color: [150, 190, 255], maxOpacity: 0.55)
    static let snow = EffectTint(color: [120, 190, 250], maxOpacity: 0.56)
    static let rain = EffectTint(color: [130, 175, 245], maxOpacity: 0.70)
}
