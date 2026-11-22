import BackgroundTasks
import Foundation

/// El refresco en segundo plano (PLAN §7.1, S4, D-061): cuando iOS despierta
/// la app, se asienta y se publica. Es una oportunidad, no una cita: en el S4
/// corrió entre 15 s y 7.5 h después de la fecha mínima, así que nada que
/// tenga hora depende de él (los widgets llevan una entrada por cada cambio).
enum BackgroundRefresh {
    /// Debe coincidir con `BGTaskSchedulerPermittedIdentifiers` en
    /// `Config/Orbita-Info.plist`; si no, pedirlo falla.
    static let taskIdentifier = "com.emilianorobles.orbita.refresh"

    /// Lo mínimo que se le pide al sistema entre refrescos. Es un piso: iOS
    /// decide cuándo [Docs Apple: `BGTaskRequest.earliestBeginDate`].
    static let minimumInterval: TimeInterval = 15 * 60

    /// Lo que corre cuando iOS despierta la app. Un refresco corre una sola
    /// vez: desde aquí siempre se pide el siguiente.
    static func handle() async {
        // La pasada también termina las Live Activities desactualizadas o que
        // ya no corresponden (#24, D-076); en segundo plano no pide nuevas.
        await StatePublisher.publish(.backgroundRefresh)
        await submit(reason: "desde el refresco")
    }

    /// Al pasar a segundo plano, solo si no hay uno pendiente: pedir otro
    /// reemplaza al pendiente y empuja su fecha (S4).
    static func scheduleIfNeeded() async {
        let pending = await BGTaskScheduler.shared.pendingTaskRequests()
        guard !pending.contains(where: { $0.identifier == taskIdentifier }) else { return }
        await submit(reason: "al salir de la app")
    }

    /// Pide el siguiente refresco, no antes de `minimumInterval`. Usa
    /// `submitTaskRequest(_:)`, que reemplaza a `submit(_:)` desde iOS 27 y
    /// reporta todos los errores [SDK 27.2: `BGTaskScheduler.h`].
    static func submit(reason: String, now: Date = .now) async {
        let request = BGAppRefreshTaskRequest(identifier: taskIdentifier)
        let earliest = now.addingTimeInterval(minimumInterval)
        request.earliestBeginDate = earliest
        do {
            try await BGTaskScheduler.shared.submitTaskRequest(request)
            #if DEBUG
            RefreshSpike.log(.scheduled, "\(reason): no antes de \(RefreshSpike.time(earliest))", now: now)
            #endif
        } catch {
            #if DEBUG
            RefreshSpike.log(.failed, "\(reason): no se pudo pedir: \(error)", now: now)
            #endif
        }
    }
}
