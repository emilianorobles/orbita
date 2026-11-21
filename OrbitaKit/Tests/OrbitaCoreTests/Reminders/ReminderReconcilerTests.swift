import Foundation
import Testing
@testable import OrbitaCore

/// Programador falso: guarda los pendientes en memoria y anota el orden en
/// que llegan los `add`, como haría `UNUserNotificationCenter` (PLAN §13).
actor FakeReminderScheduler: ReminderScheduling {
    var authorized: Bool
    /// Identificador → fecha. El mismo identificador reemplaza.
    private(set) var pending: [String: Date]
    private(set) var added: [String] = []
    private(set) var removed: [String] = []
    private(set) var calls: [String] = []
    /// Identificadores cuyo `add` falla.
    var failing: Set<String> = []

    init(authorized: Bool = true, pending: [String: Date] = [:]) {
        self.authorized = authorized
        self.pending = pending
    }

    func canSchedule() async -> Bool {
        calls.append("canSchedule")
        return authorized
    }

    func pendingIdentifiers() async -> [String] {
        calls.append("pending")
        return Array(pending.keys)
    }

    func remove(identifiers: [String]) async {
        calls.append("remove")
        removed += identifiers
        for id in identifiers { pending[id] = nil }
    }

    struct Failure: Error {}

    func add(_ reminder: Reminder) async throws {
        calls.append("add")
        if failing.contains(reminder.id) { throw Failure() }
        added.append(reminder.id)
        pending[reminder.id] = reminder.fireDate
    }

    func setFailing(_ ids: Set<String>) { failing = ids }
}

@Suite("Avisos · reconcile")
struct ReminderReconcilerTests {
    let schedule = Fixture.schedule(at: 20, fasting: 960)
    let noon = Fixture.date(2026, 11, 9, 12)
    var desired: [Reminder] { FastReminderPlan.reminders(for: Fixture.timeline([schedule]), now: noon) }

    func reminder(_ id: String, at date: Date, repeats: Bool = false) -> Reminder {
        Reminder(id: id, kind: .fastComplete, fireDate: date, timing: .absolute, repeats: repeats, slotKey: "x", fastStart: date, fastEnd: date)
    }

    @Test("La diferencia solo borra los nuestros que ya no van")
    func changesRemoveOnlyOurs() {
        let keep = reminder("orbita.fast.complete.a", at: noon)
        let changes = ReminderReconciler.changes(
            desired: [keep],
            pending: ["orbita.fast.complete.a", "orbita.fast.complete.old", "spike-s7-1", "otra"]
        )
        #expect(changes.remove == ["orbita.fast.complete.old"])
        #expect(changes.add == [keep])
    }

    @Test("Se programan del más lejano al más cercano y los que se repiten al final")
    func changesOrder() {
        let near = reminder("orbita.a", at: noon)
        let far = reminder("orbita.b", at: noon.addingTimeInterval(86_400))
        let daily = reminder("orbita.c", at: noon.addingTimeInterval(-60), repeats: true)
        let changes = ReminderReconciler.changes(desired: [near, daily, far], pending: [])
        #expect(changes.add.map(\.id) == ["orbita.b", "orbita.a", "orbita.c"])
    }

    @Test("Sin permiso no se intenta nada")
    func notAuthorized() async {
        let scheduler = FakeReminderScheduler(authorized: false, pending: ["orbita.viejo": noon])
        let outcome = await ReminderReconciler.reconcile(desired, using: scheduler)
        #expect(outcome == .notAuthorized)
        #expect(await scheduler.calls == ["canSchedule"])
        #expect(await scheduler.pending.keys.sorted() == ["orbita.viejo"])
    }

    @Test("Deja exactamente los deseados y no toca los ajenos")
    func appliesDesired() async {
        let scheduler = FakeReminderScheduler(pending: ["orbita.fast.complete.viejo": noon, "spike-s7-9": noon])
        let outcome = await ReminderReconciler.reconcile(desired, using: scheduler)
        #expect(outcome == .applied(removed: 1, scheduled: 21, failed: 0))
        #expect(await scheduler.pending.keys.sorted() == (desired.map(\.id) + ["spike-s7-9"]).sorted())
        // Primero borra, luego programa: el borrado no se lleva lo nuevo (S7, prueba D).
        #expect(await scheduler.calls.prefix(3) == ["canSchedule", "pending", "remove"])
        // El más urgente se programa al último.
        #expect(await scheduler.added.last == desired.first?.id)
        #expect(await scheduler.added.first == desired.last?.id)
    }

    @Test("Correr dos veces no duplica ni borra de más")
    func idempotent() async {
        let scheduler = FakeReminderScheduler()
        await ReminderReconciler.reconcile(desired, using: scheduler)
        let second = await ReminderReconciler.reconcile(desired, using: scheduler)
        #expect(second == .applied(removed: 0, scheduled: 21, failed: 0))
        #expect(await scheduler.pending.count == 21)
        #expect(await scheduler.removed.isEmpty)
        // Sin nada que borrar no se llama a `remove`.
        #expect(await !scheduler.calls.contains("remove"))
    }

    @Test("Un ajuste del día reemplaza el aviso en lugar de duplicarlo")
    func adjustmentReplaces() async throws {
        let scheduler = FakeReminderScheduler()
        await ReminderReconciler.reconcile(desired, using: scheduler)

        let key = SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday)
        let late = RecordSpec(
            slotKey: key, origin: .schedule(Fixture.scheduleID),
            plannedStart: Fixture.date(2026, 11, 9, 20), plannedEnd: Fixture.date(2026, 11, 10, 12),
            actualStart: Fixture.date(2026, 11, 9, 21), status: .active, timeZoneID: Fixture.mexico.identifier
        )
        let now = Fixture.date(2026, 11, 9, 22)
        let adjusted = FastReminderPlan.reminders(for: Fixture.timeline([schedule], records: [late]), now: now)
        let outcome = await ReminderReconciler.reconcile(adjusted, using: scheduler)

        // La "Última llamada" de hoy ya pasó: es lo único que se borra. La
        // ventana avanzó 10 h y entra la del día 16.
        #expect(outcome == .applied(removed: 1, scheduled: adjusted.count, failed: 0))
        #expect(await scheduler.removed == [Reminder.id(.lastCall, slotKey: key)])
        #expect(await scheduler.pending.count == adjusted.count)
        let completeID = Reminder.id(.fastComplete, slotKey: key)
        #expect(await scheduler.pending[completeID] == Fixture.date(2026, 11, 10, 13))
    }

    @Test("Si un aviso falla, los demás se programan igual")
    func failureContinues() async {
        let scheduler = FakeReminderScheduler()
        let broken = desired[3].id
        await scheduler.setFailing([broken])
        let outcome = await ReminderReconciler.reconcile(desired, using: scheduler)
        #expect(outcome == .applied(removed: 0, scheduled: 20, failed: 1))
        #expect(await scheduler.pending[broken] == nil)
        #expect(await scheduler.pending.count == 20)
    }

    @Test("Sin avisos deseados se borran todos los nuestros")
    func emptyRemovesOurs() async {
        let scheduler = FakeReminderScheduler(pending: ["orbita.a": noon, "orbita.b": noon, "ajeno": noon])
        let outcome = await ReminderReconciler.reconcile([], using: scheduler)
        #expect(outcome == .applied(removed: 2, scheduled: 0, failed: 0))
        #expect(await scheduler.pending.keys.sorted() == ["ajeno"])
    }
}
