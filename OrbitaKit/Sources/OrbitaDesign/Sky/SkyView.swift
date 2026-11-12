import SwiftUI

/// Cielo de fondo con `MeshGradient` de 3×3 (iOS 18, watchOS 11) [Docs Apple].
/// Es decorativo para VoiceOver: la fase se dice con texto en otra parte.
/// Las transiciones animadas entre fases llegan con Hoy (#17).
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
            points: Self.points,
            colors: SkyPalette.colors(for: phase, appearance: colorScheme == .dark ? .dark : .light).map(\.color)
        )
        .accessibilityHidden(true)
    }

    private static let points: [SIMD2<Float>] = [
        [0, 0], [0.5, 0], [1, 0],
        [0, 0.5], [0.5, 0.5], [1, 0.5],
        [0, 1], [0.5, 1], [1, 1],
    ]
}
