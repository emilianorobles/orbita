import AppIntents
import OrbitaCore
import OrbitaDesign
import OrbitaIntents
import OrbitaSurface
import SwiftUI
import WidgetKit

// Los controles del Centro de Control, la pantalla de bloqueo y el botón de
// Acción (#26, PLAN §11 M2, D-078) [Docs Apple: `ControlWidget`, iOS 18].
//
// Un control no tiene línea de tiempo: se actualiza solo cuando lo tocas,
// cuando la app pide recargarlo o con un push remoto [Docs Apple, "Creating
// controls to perform actions across the system"]. Por eso "Ayuno" dice la
// hora fija del siguiente cambio y no una cuenta, y `StatePublisher` lo
// recarga en cada pasada.

/// "Ayuno": qué fase va y cuándo cambia; al tocarlo abre la pestaña Ayuno,
/// donde están los ajustes del día con su confirmación.
struct FastControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: ControlKind.fast, provider: FastControlProvider()) { glance in
            ControlWidgetButton(action: OpenFastingIntent()) {
                Label {
                    Text(verbatim: glance.title)
                    if let detail = glance.detail(now: .now) {
                        Text(verbatim: detail)
                    }
                } icon: {
                    Image(systemName: glance.symbolName)
                }
            }
            .tint(.orbita(glance.accent))
        }
        .displayName("Ayuno")
        .description("Tu fase y cuándo cambia. Al tocarlo abre la pestaña Ayuno.")
    }
}

/// El valor de "Ayuno": el estado de ahora, calculado del snapshot como los
/// widgets (D-026). Sin snapshot, "Abre Órbita para empezar".
nonisolated struct FastControlProvider: ControlValueProvider {
    /// En la galería de controles: el ejemplo de los widgets.
    var previewValue: FastGlance {
        FastProvider.sample(now: .now).glance
    }

    func currentValue() async throws -> FastGlance {
        guard let store = SnapshotStore.appGroup(), let snapshot = try? store.read() else { return .needsApp }
        let now = Date.now
        // En la zona de ahora: los horarios son flotantes (D-024).
        let timeline = snapshot.timeline(in: .current)
        return FastGlance(state: TodayState.make(timeline: timeline, now: now), at: now)
    }
}

/// "Terminar el ayuno": un toque, sin abrir la app. Pensado para el botón de
/// Acción. Es el intent de Atajos y Siri (#25): corre en la app.
struct EndFastControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: ControlKind.endFast) {
            ControlWidgetButton(action: EndFastNowIntent()) {
                Label("Terminar el ayuno", systemImage: "stop.circle")
            }
            .tint(.orbita(.fast))
        }
        .displayName("Terminar el ayuno")
        .description("Termina tu ayuno a esta hora sin abrir la app. Lo corriges en Historial.")
    }
}

/// "Mostrar el ayuno": la Live Activity del siguiente cambio, ya (D-077).
struct ShowFastControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: ControlKind.showFast) {
            ControlWidgetButton(action: ShowFastLiveActivityIntent()) {
                Label("Mostrar el ayuno", systemImage: "rectangle.badge.checkmark")
            }
            .tint(.orbita(.fast))
        }
        .displayName("Mostrar el ayuno")
        .description("Pone en tu pantalla de bloqueo cuánto falta para tu siguiente cambio.")
    }
}

#if DEBUG
/// Solo Debug: si el contador del sistema cuenta dentro de un control. La
/// documentación no lo dice; en una Live Activity sí cuenta (D-076). Si
/// funciona en device, "Ayuno" puede mostrar la cuenta (D-078).
struct FastTimerProbeControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.emilianorobles.orbita.control.timerProbe", provider: FastControlProvider()) { glance in
            ControlWidgetButton(action: OpenFastingIntent()) {
                Label {
                    Text(verbatim: glance.title)
                    if let timer = glance.timer {
                        Text(timerInterval: timer.range.lowerBound...timer.range.upperBound, countsDown: timer.countsDown)
                    }
                } icon: {
                    Image(systemName: glance.symbolName)
                }
            }
        }
        .displayName(LocalizedStringResource(stringLiteral: "Prueba: cuenta"))
    }
}
#endif
