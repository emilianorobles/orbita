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
    /// Un pedido de publicar: el motivo y lo que puede hacer con las Live Activities.
    struct Request: Sendable {
        var reason: PublishReason
        /// Corre dentro de un `LiveActivityIntent`: puede pedir actividades
        /// aunque la app no esté en primer plano [Docs Apple: `LiveActivityIntent`].
        var canRequestActivities = false
        /// "Mostrar la Live Activity" (#25, D-077).
        var showActivity = false
        #if DEBUG
        /// Pestaña Pruebas (#93, D-079): antes de publicar, limpia y arma este estado.
        var scenario: TestScenario?
        #endif

        /// Dos pedidos que esperan se vuelven uno: el motivo más nuevo y
        /// lo que pidió cualquiera de los dos, para no perder un "mostrar".
        func merged(with new: Request) -> Request {
            var merged = Request(
                reason: new.reason,
                canRequestActivities: canRequestActivities || new.canRequestActivities,
                showActivity: showActivity || new.showActivity
            )
            #if DEBUG
            merged.scenario = new.scenario ?? scenario
            #endif
            return merged
        }
    }

    /// Una pasada a la vez; los pedidos que llegan mientras corre se juntan
    /// en una sola pasada más (`PublishCoalescer`).
    private static let queue = PublishCoalescer<Request>(merge: { $0.merged(with: $1) }, pass: pass)

    /// Lo que hizo la Live Activity en la última pasada: lo lee el intent
    /// para contestar.
    private(set) static var lastLiveActivity: LiveActivityScheduler.Outcome?

    /// Vuelve cuando ya se publicó lo que había al llamar.
    static func publish(_ reason: PublishReason) async {
        await queue.publish(Request(reason: reason))
    }

    /// Desde un App Intent (#25): todos son `LiveActivityIntent`, así que la
    /// pasada puede pedir actividades. Devuelve lo que hizo con ellas.
    static func publishFromIntent(showActivity: Bool = false) async -> LiveActivityScheduler.Outcome? {
        lastLiveActivity = nil
        await queue.publish(Request(reason: .intent, canRequestActivities: true, showActivity: showActivity))
        return lastLiveActivity
    }

    #if DEBUG
    /// Desde la pestaña Pruebas: vuelve cuando el estado ya está en todas las superficies.
    static func publishScenario(_ scenario: TestScenario) async {
        var request = Request(reason: .command)
        request.scenario = scenario
        await queue.publish(request)
    }
    #endif

    private static func pass(_ request: Request) async {
        let reason = request.reason
        guard let commands = LocalStore.commands else { return }
        #if DEBUG
        if let scenario = request.scenario {
            await ScenarioCenter.shared.arrange(scenario, using: commands)
        }
        #endif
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
        // El control "Ayuno" (#26, D-078) no tiene línea de tiempo: solo cambia
        // si se recarga [Docs Apple: `ControlCenter`]. Se recarga en cada
        // pasada, no solo si cambió el snapshot, porque la fase cambia con la
        // hora aunque los datos sigan iguales.
        ControlCenter.shared.reloadControls(ofKind: ControlKind.fast)

        // 2. Live Activity (#24, D-076): pide las de los próximos cambios si
        //    la app está en primer plano y termina las que sobran o ya se
        //    desactualizaron, también desde el refresco en segundo plano.
        let canRequest = UIApplication.shared.applicationState == .active || request.canRequestActivities
        let live = await LiveActivityScheduler.reconcile(
            snapshot, now: now.date, timeZone: now.timeZone, canRequest: canRequest, showNow: request.showActivity
        )
        lastLiveActivity = live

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
