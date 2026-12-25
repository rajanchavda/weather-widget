import SwiftUI

/// Reveals an effect layer, or wipes it away, along with the weather change in progress.
private struct WeatherChangeMask: ViewModifier, Animatable {
    let front: WeatherFront
    let isLeaving: Bool
    var progress: Double

    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    private static let stopCount = 24

    func body(content: Content) -> some View {
        content.mask(
            LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing)
        )
    }

    private var stops: [Gradient.Stop] {
        (0...Self.stopCount).map { index in
            let position = Double(index) / Double(Self.stopCount)
            let coverage = front.change.coverage(at: position, progress: progress, lag: WeatherChange.effectsLag)
            return Gradient.Stop(
                color: .black.opacity(isLeaving ? 1 - coverage : coverage),
                location: position
            )
        }
    }
}

extension AnyTransition {
    /// Reads the change from `front` as it runs, so arriving and leaving layers always agree
    /// on direction and style. The timing comes from the animation around the change.
    static func weatherChange(_ front: WeatherFront) -> AnyTransition {
        .asymmetric(
            insertion: .modifier(
                active: WeatherChangeMask(front: front, isLeaving: false, progress: 0),
                identity: WeatherChangeMask(front: front, isLeaving: false, progress: 1)
            ),
            removal: .modifier(
                active: WeatherChangeMask(front: front, isLeaving: true, progress: 1),
                identity: WeatherChangeMask(front: front, isLeaving: true, progress: 0)
            )
        )
    }
}
