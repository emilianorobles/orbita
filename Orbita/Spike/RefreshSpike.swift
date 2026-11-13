#if DEBUG
import ActivityKit
import BackgroundTasks
import Foundation
import OrbitaSurface
import WidgetKit

/// Spike S4 (#8): ¿iOS despierta la app con un `BGAppRefreshTask` firmado con
/// la cuenta gratuita? Y si la despierta, ¿puede terminar las Live Activities
/// desactualizadas sin abrir la app? (lo que dejó pendiente S1, D-031).
///
/// Cada paso se anota en la bitácora del App Group (`RefreshLogStore`) para
/// revisarla al día siguiente en la pantalla del spike o en su widget.
/// Herramienta de desarrollo: solo existe en Debug.
enum RefreshSpike {
    /// Debe coincidir con `BGTaskSchedulerPermittedIdentifiers` en
    /// `Config/Orbita-Info.plist`; si no, `submit` falla.
    static let taskIdentifier = "com.emilianorobles.orbita.refresh"

    /// Lo mínimo que se le pide al sistema entre refrescos. Es un piso, no
    /// una cita: iOS decide cuándo, y pueden pasar horas [Docs Apple].
    static let minimumInterval: TimeInterval = 15 * 60

    /// Pide el siguiente refresco. Pedirlo de nuevo reemplaza al que sigue
    /// pendiente; solo puede haber un refresco programado a la vez [Docs Apple: `submit(_:)`].
    /// Usa `submitTaskRequest`, que reemplaza a `submit` desde iOS 27 y
    /// reporta todos los errores (aviso del compilador con el SDK 27.2).
    static func schedule(reason: String, now: Date = .now) async {
        let request = BGAppRefreshTaskRequest(identifier: taskIdentifier)
        let earliest = now.addingTimeInterval(minimumInterval)
        request.earliestBeginDate = earliest
        do {
            try await BGTaskScheduler.shared.submitTaskRequest(request)
            // Breakpoint del spike S4: ponlo en la línea de abajo para forzar
            // el refresco desde la consola de Xcode (pasos en el PR).
            log(.scheduled, "\(reason): no antes de \(time(earliest))", now: now)
        } catch {
            log(.failed, "\(reason): submit falló: \(error)", now: now)
        }
    }

    /// Lo que corre cuando el sistema despierta la app. La app no abre
    /// ninguna ventana: todo pasa en segundo plano.
    static func handle(now: Date = .now) async {
        let (ended, total) = await endStaleActivities()
        log(.ran, "\(ended) desactualizadas terminadas de \(total) actividades", now: now)
        WidgetCenter.shared.reloadTimelines(ofKind: RefreshLogStore.widgetKind)
        // Un refresco solo corre una vez: hay que pedir el siguiente.
        await schedule(reason: "desde el refresco")
    }

    /// Termina las actividades `stale` y devuelve cuántas terminó y cuántas
    /// había. Corre fuera del MainActor y busca las actividades él mismo:
    /// `Activity` no es Sendable y no se debe pasar entre hilos (igual que en S1).
    @concurrent
    private nonisolated static func endStaleActivities() async -> (ended: Int, total: Int) {
        let all = Activity<FastActivityAttributes>.activities
        var ended = 0
        for activity in all where activity.activityState == .stale {
            await activity.end(nil, dismissalPolicy: .immediate)
            ended += 1
        }
        return (ended, all.count)
    }

    static func log(_ kind: RefreshLogEntry.Kind, _ detail: String, now: Date = .now) {
        guard let container = AppGroup.containerURL() else { return }
        try? RefreshLogStore.append(RefreshLogEntry(date: now, kind: kind, detail: detail), in: container)
    }

    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).second(.twoDigits))
    }
}
#endif
