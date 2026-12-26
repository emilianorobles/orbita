import SwiftUI

extension View {
    /// Resplandor del color dado (`glow.*`). Baja solo con Increase Contrast.
    public func glow(_ spec: GlowSpec, color: Color) -> some View {
        modifier(GlowModifier(spec: spec, color: color))
    }

    /// `shadow.onSky`: sombra suave para texto e íconos sobre el cielo.
    public func shadowOnSky() -> some View {
        shadow(color: .black.opacity(OnSky.shadowOpacity), radius: OnSky.shadowRadius, y: OnSky.shadowY)
    }

    /// Texto principal sobre el cielo: blanco con `shadow.onSky`.
    public func onSkyPrimary() -> some View {
        foregroundStyle(.white).shadowOnSky()
    }

    /// Texto secundario sobre el cielo: blanco completo, y al 75 % (90 % con
    /// Increase Contrast) solo de noche en oscuro (`skyPhase(_:)`, D-081).
    public func onSkySecondary() -> some View {
        modifier(OnSkySecondaryModifier())
    }

    /// `surface.flat`: tarjeta sólida con borde de 1 pt y **sin sombra**.
    public func surfaceFlat(cornerRadius: CGFloat = OrbitaSpace.cardRadius) -> some View {
        modifier(SurfaceFlatModifier(cornerRadius: cornerRadius))
    }

    /// Panel "suelo": fondo `background` con esquinas superiores de 34 pt.
    public func floorPanel() -> some View {
        background(
            UnevenRoundedRectangle(topLeadingRadius: OrbitaSpace.floorRadius, topTrailingRadius: OrbitaSpace.floorRadius)
                .fill(.orbita(.background))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    /// Suelo por debajo del panel: al llegar al final y rebotar, o bajo la
    /// barra de pestañas, se ve suelo y no cielo. Va después de `floorPanel()`.
    public func floorOverscroll() -> some View {
        background(alignment: .bottom) {
            Rectangle()
                .fill(.orbita(.background))
                .frame(height: OrbitaSpace.floorOverscroll)
                .offset(y: OrbitaSpace.floorOverscroll)
                .accessibilityHidden(true)
        }
    }

    /// `glass.control`: Liquid Glass `regular` e interactivo, solo para controles
    /// (D-019). Sobre el cielo se tiñe de índigo al 45 %. Con Reduce Transparency
    /// e Increase Contrast el sistema lo adapta solo [HIG Materials].
    public func glassControl(onSky: Bool = false, in shape: some Shape = .capsule) -> some View {
        glassEffect(
            onSky
                ? .regular.tint(.orbita(.glassTint).opacity(OnSky.glassTintOpacity)).interactive()
                : .regular.interactive(),
            in: shape
        )
    }
}

struct GlowModifier: ViewModifier {
    let spec: GlowSpec
    let color: Color
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let adjusted = spec.adjusted(increasedContrast: contrast == .increased)
        content.shadow(color: color.opacity(adjusted.opacity), radius: adjusted.radius)
    }
}

struct OnSkySecondaryModifier: ViewModifier {
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.skyPhase) private var skyPhase

    func body(content: Content) -> some View {
        let opacity = OnSky.secondaryOpacity(on: skyPhase, appearance: Appearance(colorScheme), increasedContrast: contrast == .increased)
        content.foregroundStyle(.white.opacity(opacity)).shadowOnSky()
    }
}

struct SurfaceFlatModifier: ViewModifier {
    let cornerRadius: CGFloat
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        // Con Increase Contrast el borde sube a `inkSecondary` (D-055).
        let border: ColorToken = contrast == .increased ? .inkSecondary : .hairline
        content
            .background(.orbita(.surface), in: shape)
            .overlay(shape.strokeBorder(.orbita(border), lineWidth: OrbitaSpace.hairline))
    }
}
