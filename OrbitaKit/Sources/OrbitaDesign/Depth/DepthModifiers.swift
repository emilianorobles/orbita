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
            floorShape
                .fill(.orbita(.background))
                .ignoresSafeArea(edges: .bottom)
        )
    }

    /// Un panel "suelo" que no se mueve y tiene el scroll adentro, como la
    /// lista de horarios: además del fondo, recorta lo que pasa por arriba
    /// con las mismas esquinas (D-084).
    public func floorPanelClipped() -> some View {
        floorPanel()
            // `mask` y no `clipShape`: la forma sí llega hasta el borde de abajo.
            .mask { floorShape.ignoresSafeArea(edges: .bottom) }
    }

    /// Un scroll con botones fijos abajo: el contenido se
    /// desvanece justo arriba de la barra, en vez de cortarse en una línea
    /// recta (D-084). Va antes del `safeAreaBar` de abajo.
    ///
    /// No usa el efecto de borde del sistema: el automático marca la línea y
    /// el suave (`scrollEdgeEffectStyle(.soft)` [Docs Apple, iOS 26]) deja ver
    /// el texto detrás de "Guardar" cuando está desactivado y es translúcido.
    @available(watchOS, unavailable)
    public func fadesAboveBottomBar() -> some View {
        scrollEdgeEffectHidden(true, for: .bottom)
            .mask {
                VStack(spacing: 0) {
                    Rectangle()
                    LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom)
                        .frame(height: OrbitaSpace.l)
                }
                .ignoresSafeArea(edges: .top)
            }
    }

    private var floorShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(topLeadingRadius: OrbitaSpace.floorRadius, topTrailingRadius: OrbitaSpace.floorRadius)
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
    /// o Increase Contrast el sistema lo adapta solo [HIG Materials], pero en
    /// claro lo deja casi blanco y el texto sobre el cielo también es blanco:
    /// ahí el índigo va sólido (D-084).
    public func glassControl(onSky: Bool = false, in shape: some Shape = .capsule) -> some View {
        modifier(GlassControlModifier(onSky: onSky, shape: shape))
    }
}

struct GlassControlModifier<S: Shape>: ViewModifier {
    let onSky: Bool
    let shape: S
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let solid = onSky && (reduceTransparency || contrast == .increased)
        content
            .background(.orbita(.glassTint).opacity(solid ? 1 : 0), in: shape)
            .glassEffect(glass(solid: solid), in: shape)
    }

    private func glass(solid: Bool) -> Glass {
        if solid { return .identity }
        return onSky
            ? .regular.tint(.orbita(.glassTint).opacity(OnSky.glassTintOpacity)).interactive()
            : .regular.interactive()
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
