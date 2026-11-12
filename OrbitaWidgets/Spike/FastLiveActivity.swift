import ActivityKit
import OrbitaDesign
import OrbitaSurface
import SwiftUI
import WidgetKit

/// Live Activity del ayuno, versión del spike S1 (#5). #24 la reemplaza con el
/// diseño final (cielo, dial compacto, racha). Textos en español con `verbatim`
/// porque es una prueba de comportamiento, no la interfaz final.
struct FastLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FastActivityAttributes.self) { context in
            LockScreenView(context: context)
                .activityBackgroundTint(.orbita(.surface))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.state.symbol)
                        .foregroundStyle(.orbita(context.state.tint))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Countdown(state: context.state, isStale: context.isStale)
                        .orbitaText(.bodyEmphasized)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(verbatim: context.state.headline(isStale: context.isStale))
                        .orbitaText(.footnote)
                }
            } compactLeading: {
                Image(systemName: context.state.symbol)
                    .foregroundStyle(.orbita(context.state.tint))
            } compactTrailing: {
                Countdown(state: context.state, isStale: context.isStale)
                    .frame(maxWidth: OrbitaSpace.minControl)
            } minimal: {
                Image(systemName: context.state.symbol)
                    .foregroundStyle(.orbita(context.state.tint))
            }
        }
    }
}

private struct LockScreenView: View {
    let context: ActivityViewContext<FastActivityAttributes>

    var body: some View {
        HStack(spacing: OrbitaSpace.m) {
            Image(systemName: context.state.symbol)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.orbita(context.state.tint))
            VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                Text(verbatim: "Spike S1 · \(context.attributes.experiment)")
                    .orbitaText(.eyebrow)
                    .foregroundStyle(.orbita(.inkSecondary))
                Text(verbatim: context.state.headline(isStale: context.isStale))
                    .orbitaText(.bodyEmphasized)
                    .foregroundStyle(.orbita(.ink))
            }
            Spacer()
            Countdown(state: context.state, isStale: context.isStale)
                .orbitaText(.title)
                .foregroundStyle(.orbita(.ink))
        }
        .padding(OrbitaSpace.cardPadding)
    }
}

/// Cuenta regresiva hasta el cambio. Al quedar desactualizada (`isStale`)
/// se oculta: el cambio ya pasó y el texto lo dice.
private struct Countdown: View {
    let state: FastActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        if isStale {
            Image(systemName: "checkmark.circle.fill")
        } else {
            Text(state.transitionDate, style: .timer)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }
    }
}

extension FastActivityAttributes.ContentState {
    var symbol: String {
        transition == .fastStart ? "moon.stars.fill" : "sun.max.fill"
    }

    var tint: ColorToken {
        transition == .fastStart ? .fast : .window
    }

    func headline(isStale: Bool) -> String {
        switch (transition, isStale) {
        case (.fastStart, false): "Tu ayuno empieza pronto"
        case (.fastStart, true): "Tu ayuno ya empezó"
        case (.windowOpen, false): "Tu ventana abre pronto"
        case (.windowOpen, true): "Tu ventana está abierta"
        }
    }
}
