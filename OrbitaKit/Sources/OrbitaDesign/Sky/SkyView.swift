import SwiftUI

/// Cielo de fondo con `MeshGradient` de 3×3 (iOS 18, watchOS 11) [Docs Apple].
/// Es decorativo para VoiceOver: la fase se dice con texto en otra parte.
/// Para el fundido entre noche y día, `AnimatedSkyView`.
public struct SkyView: View {
    public var phase: SkyPhase
    /// Con encabezado: dónde amanece (D-084). `nil`: el cielo ocupa la pantalla.
    public var horizon: SkyHorizon?
    @Environment(\.colorScheme) private var colorScheme

    public init(phase: SkyPhase, horizon: SkyHorizon? = nil) {
        self.phase = phase
        self.horizon = horizon
    }

    public var body: some View {
        let appearance = Appearance(colorScheme)
        let colors = SkyPalette.colors(for: phase, appearance: appearance)
        Group {
            if let horizon {
                GeometryReader { geo in
                    // La última fila se repite: debajo del horizonte el color ya no cambia.
                    Self.mesh(rows: horizon.rows(in: geo.size.height), colors: colors + colors.suffix(3))
                        .frame(height: horizon.drawnHeight(in: geo.size.height))
                }
            } else {
                Self.mesh(rows: [0, SkyPalette.middleRow(for: phase, appearance: appearance), 1], colors: colors)
            }
        }
        .accessibilityHidden(true)
    }

    private static func mesh(rows: [Double], colors: [RGB]) -> MeshGradient {
        MeshGradient(
            width: 3,
            height: rows.count,
            points: rows.flatMap { y in [SIMD2(0, Float(y)), SIMD2(0.5, Float(y)), SIMD2(1, Float(y))] },
            colors: colors.map(\.color)
        )
    }
}

extension Appearance {
    init(_ colorScheme: ColorScheme) {
        self = colorScheme == .dark ? .dark : .light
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
