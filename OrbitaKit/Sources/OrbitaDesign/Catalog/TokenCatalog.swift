import SwiftUI

/// Catálogo de todos los tokens de diseño, para revisarlos en previews y en
/// el iPhone (PLAN §9.4). Es una herramienta de desarrollo: sus textos son
/// nombres de tokens y muestras, por eso van con `verbatim` y no se traducen.
public struct TokenCatalog: View {
    @State private var progress = 0.6

    public init() {}

    public var body: some View {
        ZStack {
            SkyView(phase: .fasting(progress: progress))
                .ignoresSafeArea()
            ScrollView {
                VStack(spacing: 0) {
                    header
                    VStack(alignment: .leading, spacing: OrbitaSpace.cardGap) {
                        section("Colores") { colors }
                        section("Cielo") { skies }
                        section("Tipografía") { typography }
                        section("Profundidad y luz") { depth }
                        section("Aviso") { notice }
                        section("Espacio") { spacing }
                    }
                    .padding(.horizontal, OrbitaSpace.margin)
                    .padding(.top, OrbitaSpace.l)
                    .padding(.bottom, OrbitaSpace.xl)
                    .frame(maxWidth: .infinity)
                    .floorPanel()
                }
            }
            .scrollIndicators(.hidden)
        }
    }

    // MARK: Encabezado sobre el cielo

    private var header: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.s) {
            Text(verbatim: "OrbitaDesign · #3").orbitaText(.eyebrow).onSkySecondary()
            Text(verbatim: "Catálogo de tokens").orbitaText(.title).onSkyPrimary()
            HStack(spacing: OrbitaSpace.m) {
                StarMarker(size: 18)
                Text(verbatim: "13:59").orbitaText(.display).onSkyPrimary()
            }
            Slider(value: $progress, in: 0...1) {
                Text(verbatim: "Progreso del ayuno")
            }
            .tint(.white)
            Text(verbatim: "Progreso del ayuno: \(Int(progress * 100)) %").orbitaText(.footnote).onSkySecondary()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, OrbitaSpace.marginWide)
        .padding(.top, OrbitaSpace.s)
        .padding(.bottom, OrbitaSpace.xl)
    }

    // MARK: Secciones

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.m) {
            Text(verbatim: title)
                .orbitaText(.eyebrow)
                .foregroundStyle(.orbita(.inkSecondary))
                .accessibilityAddTraits(.isHeader)
            content()
        }
        .padding(OrbitaSpace.cardPadding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .surfaceFlat()
    }

    private var colors: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.s) {
            ForEach(ColorToken.all) { token in
                HStack(spacing: OrbitaSpace.m) {
                    RoundedRectangle(cornerRadius: OrbitaSpace.s, style: .continuous)
                        .fill(.orbita(token))
                        .overlay(
                            RoundedRectangle(cornerRadius: OrbitaSpace.s, style: .continuous)
                                .strokeBorder(.orbita(.hairline), lineWidth: OrbitaSpace.hairline)
                        )
                        .frame(width: OrbitaSpace.minControl, height: OrbitaSpace.minControl)
                    VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                        Text(verbatim: token.name).orbitaText(.bodyEmphasized).foregroundStyle(.orbita(.ink))
                        Text(verbatim: "claro \(token.light) · oscuro \(token.dark)")
                            .orbitaText(.footnote)
                            .monospacedDigit()
                            .foregroundStyle(.orbita(.inkSecondary))
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var skies: some View {
        let phases: [(String, SkyPhase)] = [
            ("Ayuno 0 %", .fasting(progress: 0)),
            ("Ayuno 50 %", .fasting(progress: 0.5)),
            ("Ayuno 100 %", .fasting(progress: 1)),
            ("Ventana", .window),
        ]
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 140), spacing: OrbitaSpace.s)], spacing: OrbitaSpace.s) {
            ForEach(phases, id: \.0) { name, phase in
                SkyView(phase: phase)
                    .frame(height: 96)
                    .overlay(alignment: .bottomLeading) {
                        Text(verbatim: name).orbitaText(.bodyEmphasized).onSkyPrimary().padding(OrbitaSpace.s)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: OrbitaSpace.m, style: .continuous))
                    .accessibilityElement(children: .combine)
            }
        }
    }

    private var typography: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.m) {
            Text(verbatim: "16:00").orbitaText(.display).foregroundStyle(.orbita(.ink))
            BigNumber(Text(verbatim: "1,780"), unit: Text(verbatim: "kcal"), size: .large)
                .foregroundStyle(.orbita(.ink))
            BigNumber(Text(verbatim: "82.4"), unit: Text(verbatim: "kg"), size: .small)
                .foregroundStyle(.orbita(.ink))
            Text(verbatim: "Hoy").orbitaText(.title).foregroundStyle(.orbita(.ink))
            Text(verbatim: "Peso · tendencia").orbitaText(.eyebrow).foregroundStyle(.orbita(.inkSecondary))
            Text(verbatim: "Cuerpo: llevas 13 h 41 min de ayuno.").orbitaText(.body).foregroundStyle(.orbita(.ink))
            Text(verbatim: "Nota: termina a las 12:00.").orbitaText(.footnote).foregroundStyle(.orbita(.inkSecondary))
        }
    }

    private var depth: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.l) {
            // glow.arc + glow.sun sobre el cielo, como en el dial.
            ZStack {
                SkyView(phase: .fasting(progress: progress))
                ZStack {
                    Circle()
                        .stroke(.white.opacity(ArcMetrics.pendingOpacity), lineWidth: ArcMetrics.thickness)
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            // El degradado cubre solo lo recorrido: de `fast` a `fastGlow`.
                            AngularGradient(
                                colors: [.orbita(.fast.onSky), .orbita(.fastGlow.onSky)],
                                center: .center,
                                startAngle: .zero,
                                endAngle: .degrees(360 * progress)
                            ),
                            style: StrokeStyle(lineWidth: ArcMetrics.thickness, lineCap: .round)
                        )
                        .glow(Glow.arc, color: .orbita(.fastGlow.onSky))
                        .rotationEffect(.degrees(-90))
                    SunMarker()
                        .offset(y: -Self.dialRadius)
                        .rotationEffect(.degrees(360 * progress))
                }
                .frame(width: Self.dialRadius * 2, height: Self.dialRadius * 2)
            }
            .frame(height: Self.dialRadius * 2 + ArcMetrics.thickness * 2 + OrbitaSpace.l)
            .clipShape(RoundedRectangle(cornerRadius: OrbitaSpace.m, style: .continuous))
            .accessibilityElement()
            .accessibilityLabel(Text(verbatim: "glow.arc y glow.sun"))

            label("glow.star (vieja, media, de anoche)") {
                HStack(spacing: OrbitaSpace.l) {
                    StarMarker(size: 14, brightness: 0)
                    StarMarker(size: 18, brightness: 0.5)
                    StarMarker(size: 22, brightness: 1)
                }
                .padding(OrbitaSpace.s)
                .padding(.horizontal, OrbitaSpace.s)
                // Cielo de noche fijo: las estrellas solo existen de noche.
                .background {
                    SkyView(phase: .fasting(progress: 0)).clipShape(.capsule)
                }
            }

            label("glow.window") {
                Capsule()
                    .fill(.orbita(.window))
                    .frame(height: OrbitaSpace.xs)
                    .glow(Glow.window, color: .orbita(.window))
            }

            label("fill.gradient (agua, comida, movimiento, logro)") {
                HStack(spacing: OrbitaSpace.s) {
                    ForEach([ColorToken.water, .food, .move, .good]) { token in
                        RoundedRectangle(cornerRadius: OrbitaSpace.xs, style: .continuous)
                            .fill(.orbitaGradient(token))
                            .frame(height: OrbitaSpace.xl)
                    }
                }
            }

            label("glass.control sobre el cielo") {
                ZStack {
                    SkyView(phase: .window)
                    Button {} label: {
                        Label { Text(verbatim: "Ver mi horario") } icon: { Image(systemName: "calendar") }
                            .orbitaText(.bodyEmphasized)
                            .foregroundStyle(.white)
                            .padding(.horizontal, OrbitaSpace.cardPadding)
                            .frame(minHeight: OrbitaSpace.minControl)
                    }
                    .buttonStyle(.plain)
                    .glassControl(onSky: true)
                }
                .frame(height: 96)
                .clipShape(RoundedRectangle(cornerRadius: OrbitaSpace.m, style: .continuous))
            }

            label("surface.flat (sin sombra)") {
                Text(verbatim: "Tarjeta de contenido")
                    .orbitaText(.body)
                    .foregroundStyle(.orbita(.ink))
                    .padding(OrbitaSpace.cardPadding)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .surfaceFlat()
            }
        }
    }

    private var notice: some View {
        VStack(spacing: OrbitaSpace.s) {
            Notice(
                Text(verbatim: "Dos horarios se enciman el martes"),
                detail: Text(verbatim: "Se usa el que empieza primero. Puedes cambiarlo cuando quieras."),
                action: Notice.Action(Text(verbatim: "Revisar horarios")) {}
            )
            Notice(Text(verbatim: "Sin conexión"), detail: Text(verbatim: "La foto se analizará cuando vuelva la red."))
        }
    }

    private var spacing: some View {
        let values: [(String, CGFloat)] = [
            ("floorRadius", OrbitaSpace.floorRadius), ("cardRadius", OrbitaSpace.cardRadius),
            ("cardPadding", OrbitaSpace.cardPadding), ("cardGap", OrbitaSpace.cardGap),
            ("margin", OrbitaSpace.margin), ("marginWide", OrbitaSpace.marginWide),
            ("minControl", OrbitaSpace.minControl),
        ]
        return VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
            ForEach(values, id: \.0) { name, value in
                HStack {
                    Text(verbatim: name).orbitaText(.body)
                    Spacer()
                    Text(verbatim: "\(Int(value)) pt").orbitaText(.body).monospacedDigit()
                }
                .foregroundStyle(.orbita(.ink))
                .accessibilityElement(children: .combine)
            }
        }
    }

    /// Radio del dial de muestra.
    private static let dialRadius: CGFloat = 80

    private func label(_ name: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.s) {
            Text(verbatim: name).orbitaText(.footnote).foregroundStyle(.orbita(.inkSecondary))
            content()
        }
    }
}

#Preview("Claro") {
    TokenCatalog().preferredColorScheme(.light)
}

#Preview("Oscuro") {
    TokenCatalog().preferredColorScheme(.dark)
}
