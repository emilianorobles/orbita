import SwiftUI

/// Cielo de fondo con `MeshGradient` de 3×3 (iOS 18, watchOS 11) [Docs Apple].
/// Es decorativo para VoiceOver: la fase se dice con texto en otra parte.
/// Para el fundido entre noche y día, `AnimatedSkyView`.
public struct SkyView: View {
    public var phase: SkyPhase
    @Environment(\.colorScheme) private var colorScheme

    public init(phase: SkyPhase) {
        self.phase = phase
    }

    public var body: some View {
        MeshGradient(
            width: 3,
            height: 3,
            points: Self.points(middleRow: Float(SkyPalette.middleRow(for: phase))),
            colors: SkyPalette.colors(for: phase, appearance: colorScheme == .dark ? .dark : .light).map(\.color)
        )
        .accessibilityHidden(true)
    }

    private static func points(middleRow y: Float) -> [SIMD2<Float>] {
        [
            [0, 0], [0.5, 0], [1, 0],
            [0, y], [0.5, y], [1, y],
            [0, 1], [0.5, 1], [1, 1],
        ]
    }
}

extension EnvironmentValues {
    /// El cielo que hay detrás del texto. `nil`: cielo de noche.
    @Entry var skyPhase: SkyPhase?
}

extension View {
    /// Dice qué cielo hay detrás, para que `onSkySecondary()` y los números
    /// del dial usen la opacidad que se lee sobre él (D-081). Va en el
    /// contenedor que tiene el cielo y el texto.
    public func skyPhase(_ phase: SkyPhase) -> some View {
        environment(\.skyPhase, phase)
    }
}
