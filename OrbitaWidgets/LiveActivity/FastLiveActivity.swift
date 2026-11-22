import ActivityKit
import OrbitaCore
import OrbitaDesign
import OrbitaIntents
import OrbitaSurface
import SwiftUI
import WidgetKit

/// La Live Activity del ayuno (#24, D-031, D-076): aparece 30 min antes de
/// cada cambio, cuenta hacia él y, a la hora del cambio (`staleDate`), el
/// sistema la marca desactualizada y muestra el estado nuevo con "Listo".
///
/// Las vistas viven en `OrbitaDesign` (como las de los widgets, D-075); aquí
/// solo se arma la configuración y el botón con su intent. Se calculan de
/// las fechas del contenido y de `isStale`, nunca de un "estado del ayuno"
/// guardado (D-026). El dial se dibuja con la hora en que el sistema pinta la
/// vista; la cuenta y la barra corren solas.
struct FastLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FastActivityAttributes.self) { context in
            FastActivityLockScreen(glance(context)) { done(context) }
                .activityBackgroundTint(.orbita(.surface))
                .activitySystemActionForegroundColor(.orbita(.ink))
                // La pantalla de bloqueo puede estar en claro: la actividad va
                // siempre de noche, con su propio fondo (D-076).
                .environment(\.colorScheme, .dark)
                .modifier(FamilySwitch(context: context))
        } dynamicIsland: { context in
            let glance = glance(context)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    FastActivityExpandedLeading(glance)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    FastActivityExpandedTrailing(glance)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    FastActivityExpandedBottom(glance) { done(context) }
                }
            } compactLeading: {
                FastActivityRing(glance)
            } compactTrailing: {
                FastActivityCompactTrailing(glance)
            } minimal: {
                FastActivityRing(glance)
            }
            .keylineTint(.orbita(glance.phase == .fasting ? .fast : .window))
        }
        // La presentación chica: Apple Watch (Smart Stack) [Docs Apple:
        // `supplementalActivityFamilies(_:)`, iOS 18].
        .supplementalActivityFamilies([.small])
    }

    private func glance(_ context: ActivityViewContext<FastActivityAttributes>) -> FastActivityGlance {
        FastActivityGlance(
            cue: LiveActivityCue(context.attributes, context.state),
            streak: context.state.streak,
            isStale: context.isStale,
            now: .now
        )
    }

    private func done(_ context: ActivityViewContext<FastActivityAttributes>) -> some View {
        Button(intent: EndFastActivityIntent(activityID: context.activityID)) {
            FastActivityDoneLabel()
        }
        .buttonStyle(.plain)
    }
}

/// En el watch (`.small`) va la vista chica; en el iPhone, la de bloqueo.
private struct FamilySwitch: ViewModifier {
    let context: ActivityViewContext<FastActivityAttributes>
    @Environment(\.activityFamily) private var family

    func body(content: Content) -> some View {
        switch family {
        case .small:
            FastActivitySmall(
                FastActivityGlance(
                    cue: LiveActivityCue(context.attributes, context.state),
                    streak: context.state.streak,
                    isStale: context.isStale,
                    now: .now
                )
            ) {
                Button(intent: EndFastActivityIntent(activityID: context.activityID)) {
                    FastActivityDoneLabel()
                }
                .buttonStyle(.plain)
            }
            .padding(OrbitaSpace.s)
        default:
            content
        }
    }
}
