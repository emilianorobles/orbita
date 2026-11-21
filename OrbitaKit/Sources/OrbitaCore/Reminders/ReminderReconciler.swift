import Foundation

/// Lo que `ReminderReconciler` necesita del sistema de avisos. En la app lo
/// cumple un adaptador sobre `UNUserNotificationCenter`; en las pruebas, un
/// programador falso (PLAN §13).
public protocol ReminderScheduling: Sendable {
    /// Si hay permiso para programar (`.authorized`, `.provisional` o
    /// `.ephemeral`). Sin permiso, `add` falla (S7).
    func canSchedule() async -> Bool
    /// Identificadores de todos los avisos pendientes de la app.
    func pendingIdentifiers() async -> [String]
    func remove(identifiers: [String]) async
    /// Programa el aviso. Si ya hay uno pendiente con el mismo identificador,
    /// lo reemplaza.
    func add(_ reminder: Reminder) async throws
}

/// Deja programados exactamente los avisos deseados (D-064).
public enum ReminderReconciler {
    /// Qué cambiar para pasar de los pendientes a los deseados.
    public struct Changes: Equatable, Sendable {
        /// Avisos nuestros que ya no van.
        public var remove: [String]
        /// Todos los deseados, en el orden en que se programan.
        public var add: [Reminder]
    }

    public enum Outcome: Equatable, Sendable {
        /// Sin permiso: no se intentó nada. No es un error.
        case notAuthorized
        /// Se aplicaron los cambios; `failed` cuenta los `add` que fallaron.
        case applied(removed: Int, scheduled: Int, failed: Int)
    }

    /// La diferencia, pura.
    ///
    /// - Solo se borran los pendientes con `Reminder.idPrefix` que no están en
    ///   los deseados. Los demás se reemplazan al volver a programarlos, así
    ///   nunca hay un momento sin avisos.
    /// - Se programan del más lejano al más cercano y los que se repiten al
    ///   final: si algún día un error pasa el límite de iOS, iOS conserva los
    ///   últimos programados, que son los más urgentes (S7).
    public static func changes(desired: [Reminder], pending: [String]) -> Changes {
        let wanted = Set(desired.map(\.id))
        let remove = pending.filter { $0.hasPrefix(Reminder.idPrefix) && !wanted.contains($0) }.sorted()
        let add = desired.sorted { lhs, rhs in
            if lhs.repeats != rhs.repeats { return !lhs.repeats }
            return (lhs.fireDate, lhs.id) > (rhs.fireDate, rhs.id)
        }
        return Changes(remove: remove, add: add)
    }

    /// Lee el permiso y los pendientes, borra los que sobran y programa los deseados.
    @discardableResult
    public static func reconcile(_ desired: [Reminder], using scheduler: some ReminderScheduling) async -> Outcome {
        guard await scheduler.canSchedule() else { return .notAuthorized }
        let changes = changes(desired: desired, pending: await scheduler.pendingIdentifiers())
        if !changes.remove.isEmpty {
            await scheduler.remove(identifiers: changes.remove)
        }
        var failed = 0
        for reminder in changes.add {
            do {
                try await scheduler.add(reminder)
            } catch {
                failed += 1
            }
        }
        return .applied(removed: changes.remove.count, scheduled: changes.add.count - failed, failed: failed)
    }
}
