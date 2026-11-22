import Foundation
import OrbitaCore
import OrbitaData
import OrbitaSurface
import WidgetKit

/// El único que reparte el estado del ayuno a las superficies (PLAN §7.1,
/// D-028, D-074). Cada cambio sigue un solo camino: comando, luego
/// `publish(_:)`, luego widgets, Live Activity, avisos y watch. Ninguna vista
/// llama a los widgets ni a los avisos por su cuenta.
///
/// Se publica después de cada comando, al abrir la app, al volver a primer
/// plano, cuando Hoy ve cambiar la fase y en el refresco en segundo plano.
enum StatePublisher {
    private static var running: Task<Void, Never>?
    /// Alguien pidió publicar mientras corría una pasada.
    private static var pendingReason: PublishReason?

    /// Una sola pasada a la vez (coalescencia). Si llegan más pedidos mientras
    /// corre, se juntan en **una** pasada más al terminar, con lo más nuevo de
    /// la base: diez cambios seguidos dan dos publicaciones, no diez, y dos
    /// pasadas encimadas nunca escriben datos viejos encima de los nuevos.
    /// Vuelve cuando ya se publicó lo que había al llamar.
    static func publish(_ reason: PublishReason) async {
        if let running {
            pendingReason = reason
            await running.value
            return
        }
        let task = Task {
            var next: PublishReason? = reason
            while let current = next {
                pendingReason = nil
                await pass(current)
                next = pendingReason
            }
            // En el mismo paso que la última revisión: nadie queda esperando
            // una pasada que ya no se va a hacer.
            running = nil
        }
        running = task
        await task.value
    }

    private static func pass(_ reason: PublishReason) async {
        guard let commands = LocalStore.commands else { return }
        let now = Moment.current()
        // Asentar primero: el ayuno en curso queda fijado (D-059) y lo que
        // terminó ya es historia (D-023).
        _ = try? await commands.settle(now: now)
        guard let timeline = try? await commands.timeline(around: now) else { return }
        let snapshot = SurfaceSnapshot(timeline: timeline, now: now.date, reason: reason)

        // 1. Widgets: el archivo del App Group y, si cambió algo, recargar.
        //    Fuera de primer plano cada recarga gasta del presupuesto del día
        //    [Docs Apple: WidgetKit, "Keeping a widget up to date"]. Si no se
        //    pudo escribir, se recarga igual: el widget lee lo que haya.
        let changed = (try? SnapshotStore.appGroup()?.write(snapshot)) ?? true
        if changed {
            WidgetCenter.shared.reloadAllTimelines()
        }

        // 2. Live Activity: `LiveActivityScheduler.reconcile(snapshot)` llega con #24.

        // 3. Avisos (#21, D-072), calculados desde el snapshot como cualquier
        //    otra superficie y en la zona de ahora.
        let reminders = FastReminderPlan.reminders(for: snapshot.timeline(in: now.timeZone), now: now.date)
        let outcome = await ReminderReconciler.reconcile(reminders, using: NotificationCenterScheduler())

        // 4. Watch: `WatchBridge.send(snapshot)` llega con #50.

        #if DEBUG
        ReminderDebug.logPass(outcome, next: reminders.first)
        PublishDebug.log(reason, widgetsReloaded: changed, snapshot: snapshot)
        #endif
    }
}
