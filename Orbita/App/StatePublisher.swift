import Foundation
import OrbitaCore
import OrbitaData
import OrbitaSurface
import UIKit
import WidgetKit

/// El único que reparte el estado del ayuno a las superficies (PLAN §7.1,
/// D-028, D-074). Cada cambio sigue un solo camino: comando, luego
/// `publish(_:)`, luego widgets, Live Activity, avisos y watch. Ninguna vista
/// llama a los widgets ni a los avisos por su cuenta.
///
/// Se publica después de cada comando, al abrir la app, al volver a primer
/// plano, cuando Hoy ve cambiar la fase y en el refresco en segundo plano.
enum StatePublisher {
    /// Una pasada a la vez; los pedidos que llegan mientras corre se juntan
    /// en una sola pasada más (`PublishCoalescer`).
    private static let queue = PublishCoalescer<PublishReason>(pass: pass)

    /// Vuelve cuando ya se publicó lo que había al llamar.
    static func publish(_ reason: PublishReason) async {
        await queue.publish(reason)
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

        // 2. Live Activity (#24, D-076): pide las de los próximos cambios si
        //    la app está en primer plano y termina las que sobran o ya se
        //    desactualizaron, también desde el refresco en segundo plano.
        let canRequest = UIApplication.shared.applicationState == .active
        let live = await LiveActivityScheduler.reconcile(snapshot, now: now.date, timeZone: now.timeZone, canRequest: canRequest)

        // 3. Avisos (#21, D-072), calculados desde el snapshot como cualquier
        //    otra superficie y en la zona de ahora. Los de 30 min solo de los
        //    cambios que no avisa una Live Activity.
        let reminders = FastReminderPlan.reminders(
            for: snapshot.timeline(in: now.timeZone),
            now: now.date,
            options: .init(liveActivityCovers: live.covered)
        )
        let outcome = await ReminderReconciler.reconcile(reminders, using: NotificationCenterScheduler())

        // 4. Watch: `WatchBridge.send(snapshot)` llega con #50.

        #if DEBUG
        ReminderDebug.logPass(outcome, next: reminders.first)
        PublishDebug.log(reason, widgetsReloaded: changed, snapshot: snapshot)
        LiveActivityDebug.log(live, canRequest: canRequest, now: now.date)
        #endif
    }
}
