#if DEBUG
import OrbitaCore
import OrbitaData
import OrbitaDesign
import SwiftUI

/// Solo Debug: los cuatro tamaños del widget del ayuno (#23) en cada estado
/// de Hoy, con los estados de Pruebas (#93) armados en una base en memoria,
/// para revisarlos juntos sin tocar tus datos. `ORBITA_TAB=widgets` abre esta
/// pestaña y `ORBITA_GLANCE=<estado>` deja solo ese estado (los nombres de
/// `TestScenario`, `app` o `live` para la Live Activity, #24).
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

    private static let states: [TestScenario] = [.fasting, .lastHour, .extra, .goal, .window, .first, .rest, .none]

    private let only = ProcessInfo.processInfo.environment["ORBITA_GLANCE"]
    @State private var glances: [TestScenario: FastGlance] = [:]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: OrbitaSpace.xl) {
                    ForEach(Self.states.filter { only == nil || only == $0.rawValue }) { state in
                        if let glance = glances[state] {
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
                    if let only = only.flatMap(TestScenario.init(rawValue:)), let glance = glances[only] {
                        section("\(only.title) · segundos del mismo tamaño", glance)
                            .environment(\.glanceSeconds, nil)
                    }
                }
                .padding(OrbitaSpace.margin)
            }
            .background(Color.black.opacity(0.92))
            .navigationTitle(Text(verbatim: "Widgets"))
        }
        .task { await load() }
    }

    private func load() async {
        for state in Self.states {
            let now = Moment.current()
            guard let timeline = await ScenarioCenter.preview(state, now: now) else { continue }
            glances[state] = FastGlance(state: TodayState.make(timeline: timeline, now: now.date), at: now.date)
        }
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
