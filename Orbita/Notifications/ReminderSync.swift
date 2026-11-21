import Foundation
import OrbitaCore
import OrbitaData

/// Reprograma los avisos del ayuno con lo que diga la base (D-032, D-064).
///
/// Mientras no exista `StatePublisher` (#22), la llaman Hoy al leer la base
/// (al abrir, al volver a la app, en cada cambio de fase y después de cada
/// ajuste del día), Horarios después de guardar o borrar y las acciones de
/// los avisos. #22 la cambia por `publish()`.
enum ReminderSync {
    private static var running: Task<Void, Never>?
    private static var needsAnotherPass = false

    /// Una sola pasada a la vez. Si alguien la pide mientras corre, se hace
    /// otra al terminar con lo más nuevo de la base: dos pasadas encimadas
    /// podrían volver a programar avisos de un horario que ya cambió.
    static func reconcile() async {
        if let running {
            needsAnotherPass = true
            await running.value
            return
        }
        let task = Task {
            repeat {
                needsAnotherPass = false
                await pass()
            } while needsAnotherPass
            // En el mismo paso que la última revisión: nadie queda esperando
            // una pasada que ya no se va a hacer.
            running = nil
        }
        running = task
        await task.value
    }

    private static func pass() async {
        guard let commands = LocalStore.commands else { return }
        let now = Moment.current()
        // Asentar fija el ayuno en curso: su aviso de fin queda absoluto (D-059).
        _ = try? await commands.settle(now: now)
        guard let timeline = try? await commands.timeline(around: now) else { return }
        let reminders = FastReminderPlan.reminders(for: timeline, now: now.date)
        let outcome = await ReminderReconciler.reconcile(reminders, using: NotificationCenterScheduler())
        #if DEBUG
        ReminderDebug.logPass(outcome, next: reminders.first)
        #endif
    }
}
