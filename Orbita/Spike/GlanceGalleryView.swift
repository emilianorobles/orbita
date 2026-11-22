#if DEBUG
import OrbitaCore
import OrbitaDesign
import SwiftUI

/// Solo Debug: los cuatro tamaños del widget del ayuno (#23) en cada estado
/// de Hoy, con los demos de `TodayDemo`, para revisarlos en el simulador sin
/// agregarlos a la pantalla de inicio. `ORBITA_TAB=widgets` abre esta pestaña
/// y `ORBITA_GLANCE=<estado>` deja solo ese estado (los de `TodayDemo`, `app`
/// o `live` para la Live Activity, #24).
/// Los modos teñido y "vibrant" solo se ven en un widget de verdad.
/// Herramienta de desarrollo: textos con `verbatim`, sin traducir.
struct GlanceGalleryView: View {
    /// Tamaños de los widgets en un iPhone 17, para la galería.
    private enum Size {
        static let small = CGSize(width: 170, height: 170)
        static let medium = CGSize(width: 364, height: 170)
        static let circular = CGSize(width: 76, height: 76)
        static let rectangular = CGSize(width: 172, height: 76)
        static let corner: CGFloat = 22
        static let margin: CGFloat = 16
    }

    private static let states: [(name: String, title: String)] = [
        ("fasting", "Ayunando"), ("lastHour", "Última hora"), ("extra", "Horas extra"), ("goal", "Ayuno cumplido"),
        ("window", "Ventana"), ("first", "Primer ayuno"), ("rest", "Hoy no ayuno"), ("none", "Sin horario"),
    ]

    private let only = ProcessInfo.processInfo.environment["ORBITA_GLANCE"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: OrbitaSpace.xl) {
                    ForEach(Self.states.filter { only == nil || only == $0.name }, id: \.name) { state in
                        if let glance = glance(state.name) {
                            section(state.title, glance)
                        }
                    }
                    if only == nil || only == "app" {
                        section("Sin datos", .needsApp)
                    }
                    // La Live Activity (#24): bloqueo, isla y watch.
                    if only == nil || only == "live" {
                        LiveActivityGallery()
                    }
                    // Para comparar: la cuenta con todo del mismo tamaño.
                    if let only, only != "live", let glance = glance(only) {
                        section("\(only) · segundos del mismo tamaño", glance)
                            .environment(\.glanceSeconds, nil)
                    }
                }
                .padding(OrbitaSpace.margin)
            }
            .background(Color.black.opacity(0.92))
            .navigationTitle(Text(verbatim: "Widgets"))
        }
    }

    private func glance(_ name: String) -> FastGlance? {
        let now = Date.now
        guard let timeline = TodayDemo.timeline(for: name, now: now) else { return nil }
        return FastGlance(state: TodayState.make(timeline: timeline, now: now), at: now)
    }

    private func section(_ title: String, _ glance: FastGlance) -> some View {
        let now = Date.now
        return VStack(alignment: .leading, spacing: OrbitaSpace.s) {
            Text(verbatim: title)
                .orbitaText(.eyebrow)
                .foregroundStyle(.white.opacity(0.7))
            HStack(alignment: .top, spacing: OrbitaSpace.m) {
                home(FastGlanceSmall(glance, now: now), glance, size: Size.small)
                VStack(alignment: .leading, spacing: OrbitaSpace.m) {
                    FastGlanceCircular(glance, now: now)
                        .frame(width: Size.circular.width, height: Size.circular.height)
                    FastGlanceRectangular(glance, now: now)
                        .frame(width: Size.rectangular.width, height: Size.rectangular.height)
                }
                .foregroundStyle(.white)
            }
            home(FastGlanceMedium(glance, now: now), glance, size: Size.medium)
        }
    }

    private func home(_ content: some View, _ glance: FastGlance, size: CGSize) -> some View {
        content
            .padding(Size.margin)
            .frame(width: size.width, height: size.height)
            .background { FastGlanceSky(glance) }
            .clipShape(RoundedRectangle(cornerRadius: Size.corner, style: .continuous))
    }
}
#endif
