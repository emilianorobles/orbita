import Foundation
import Testing
@testable import OrbitaCore

// Qué Live Activities tocan y qué hacer con las que hay (PLAN §7.3, D-031,
// D-076). Horario de 20:00 con 16 h de ayuno en Ciudad de México.

@Suite("Live Activity · qué cambios")
struct LiveActivityCueTests {
    let schedule = Fixture.schedule(at: 20, fasting: 960)
    /// Lunes 9 a la 13:00: ventana, el siguiente ayuno empieza a las 20:00.
    /// (A las 12:00 en punto terminó el ayuno del domingo: también es un cambio.)
    let noon = Fixture.date(2026, 11, 9, 13)
    let todayKey = SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday)

    @Test("Los 4 cambios siguientes, con lo que viene antes y después")
    func nextFour() throws {
        let cues = LiveActivityPlan.cues(for: Fixture.timeline([schedule]), now: noon)
        #expect(cues.map(\.kind) == [.fastStarts, .fastEnds, .fastStarts, .fastEnds])
        #expect(cues.map(\.date) == [
            Fixture.date(2026, 11, 9, 20), Fixture.date(2026, 11, 10, 12),
            Fixture.date(2026, 11, 10, 20), Fixture.date(2026, 11, 11, 12),
        ])

        let start = cues[0]
        #expect(start.fastStart == Fixture.date(2026, 11, 9, 20))
        #expect(start.fastEnd == Fixture.date(2026, 11, 10, 12))
        // La ventana que cierra empezó al terminar el ayuno de la noche anterior.
        #expect(start.windowStart == Fixture.date(2026, 11, 9, 12))
        #expect(start.windowEnd == nil)
        #expect(start.closingPhase == Fixture.date(2026, 11, 9, 12)...Fixture.date(2026, 11, 9, 20))
        #expect(start.openingPhase == Fixture.date(2026, 11, 9, 20)...Fixture.date(2026, 11, 10, 12))

        let end = cues[1]
        #expect(end.fastStart == Fixture.date(2026, 11, 9, 20))
        #expect(end.windowEnd == Fixture.date(2026, 11, 10, 20))
        #expect(end.windowStart == nil)
        #expect(end.closingPhase == Fixture.date(2026, 11, 9, 20)...Fixture.date(2026, 11, 10, 12))
        #expect(end.openingPhase == Fixture.date(2026, 11, 10, 12)...Fixture.date(2026, 11, 10, 20))
    }

    @Test("Un cambio de hace menos de 15 min sigue en la lista; uno de hace más, no")
    func lingerWindow() {
        let timeline = Fixture.timeline([schedule])
        let tenAfter = LiveActivityPlan.cues(for: timeline, now: Fixture.date(2026, 11, 9, 20, 10))
        #expect(tenAfter.first?.date == Fixture.date(2026, 11, 9, 20))
        // Además del que pasó, siguen 4 por delante.
        #expect(tenAfter.count == 5)

        let twentyAfter = LiveActivityPlan.cues(for: timeline, now: Fixture.date(2026, 11, 9, 20, 20))
        #expect(twentyAfter.first?.date == Fixture.date(2026, 11, 10, 12))
        #expect(twentyAfter.count == 4)
    }

    @Test("\"Hoy no ayuno\" no lleva actividad y la siguiente no tiene ventana anterior")
    func skippedDay() throws {
        let skipped = RecordSpec(
            slotKey: todayKey,
            origin: .schedule(Fixture.scheduleID),
            plannedStart: Fixture.date(2026, 11, 9, 20),
            plannedEnd: Fixture.date(2026, 11, 10, 12),
            status: .skipped,
            timeZoneID: Fixture.mexico.identifier
        )
        let cues = LiveActivityPlan.cues(for: Fixture.timeline([schedule], records: [skipped]), now: noon)
        #expect(!cues.contains { $0.fastStart == Fixture.date(2026, 11, 9, 20) })
        let first = try #require(cues.first)
        #expect(first.date == Fixture.date(2026, 11, 10, 20))
        #expect(first.kind == .fastStarts)
        // Antes venía un día sin ayuno: no hay ventana que llenar.
        #expect(first.closingPhase == nil)
    }

    @Test("\"Sigo ayunando\" no tiene fin: no hay actividad de fin")
    func openEnded() {
        let open = RecordSpec(
            slotKey: todayKey,
            origin: .schedule(Fixture.scheduleID),
            plannedStart: Fixture.date(2026, 11, 9, 20),
            plannedEnd: Fixture.date(2026, 11, 10, 12),
            status: .active,
            continuesPastPlan: true,
            timeZoneID: Fixture.mexico.identifier
        )
        let cues = LiveActivityPlan.cues(for: Fixture.timeline([schedule], records: [open]), now: Fixture.date(2026, 11, 10, 11))
        #expect(!cues.contains { $0.kind == .fastEnds && $0.fastStart == Fixture.date(2026, 11, 9, 20) })
    }

    @Test("Sin horario no hay nada")
    func noSchedule() {
        #expect(LiveActivityPlan.cues(for: Fixture.timeline([]), now: noon).isEmpty)
    }
}

@Suite("Live Activity · qué hacer")
struct LiveActivityReconcileTests {
    let schedule = Fixture.schedule(at: 20, fasting: 960)
    let noon = Fixture.date(2026, 11, 9, 13)

    func cues(at now: Date) -> [LiveActivityCue] {
        LiveActivityPlan.cues(for: Fixture.timeline([schedule]), now: now)
    }

    func existing(_ cue: LiveActivityCue, _ state: LiveActivityPlan.Existing.State, id: String? = nil) -> LiveActivityPlan.Existing {
        .init(id: id ?? "\(cue.kind)-\(cue.date.timeIntervalSinceReferenceDate)", cue: cue, state: state)
    }

    @Test("Sin nada pedido: 4, cada una 30 min antes y desactualizada a la hora del cambio")
    func fromScratch() {
        let cues = cues(at: noon)
        let decision = LiveActivityPlan.reconcile(cues: cues, existing: [], requested: [], now: noon, canRequest: true)
        #expect(decision.request.count == 4)
        #expect(decision.end.isEmpty)
        #expect(decision.request.map(\.start) == cues.map { $0.date.addingTimeInterval(-30 * 60) })
        #expect(decision.request.map(\.staleDate) == cues.map(\.date))
    }

    @Test("Fuera de primer plano no se pide nada")
    func backgroundNeverRequests() {
        let decision = LiveActivityPlan.reconcile(cues: cues(at: noon), existing: [], requested: [], now: noon, canRequest: false)
        #expect(decision.request.isEmpty)
    }

    @Test("Una que ya está se queda y no se pide otra igual")
    func keepsExisting() {
        let cues = cues(at: noon)
        let decision = LiveActivityPlan.reconcile(
            cues: cues, existing: [existing(cues[0], .pending)], requested: [cues[0].key], now: noon, canRequest: true
        )
        #expect(decision.end.isEmpty)
        #expect(decision.kept == [cues[0].key])
        #expect(decision.request.map(\.cue) == Array(cues[1...]))
    }

    @Test("Dos actividades del mismo cambio: se termina una")
    func duplicates() {
        let cues = cues(at: noon)
        let decision = LiveActivityPlan.reconcile(
            cues: cues,
            existing: [existing(cues[0], .pending, id: "a"), existing(cues[0], .pending, id: "b")],
            requested: [cues[0].key], now: noon, canRequest: true
        )
        #expect(decision.end == ["b"])
        #expect(decision.request.count == 3)
    }

    @Test("Un ajuste del día: la actividad que ya no corresponde se termina y se pide la nueva")
    func adjustedDay() {
        let now = Fixture.date(2026, 11, 9, 22)
        // "Empecé más tarde" a las 21:00: el fin pasa de las 12:00 a las 13:00.
        let late = RecordSpec(
            slotKey: SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday),
            origin: .schedule(Fixture.scheduleID),
            plannedStart: Fixture.date(2026, 11, 9, 20),
            plannedEnd: Fixture.date(2026, 11, 10, 12),
            actualStart: Fixture.date(2026, 11, 9, 21),
            status: .active,
            timeZoneID: Fixture.mexico.identifier
        )
        let before = cues(at: now)
        let after = LiveActivityPlan.cues(for: Fixture.timeline([schedule], records: [late]), now: now)
        #expect(after[0].date == Fixture.date(2026, 11, 10, 13))

        let decision = LiveActivityPlan.reconcile(
            cues: after, existing: [existing(before[0], .pending, id: "old")], requested: [before[0].key], now: now, canRequest: true
        )
        #expect(decision.end == ["old"])
        #expect(decision.request.first?.cue == after[0])
    }

    @Test("Terminar a los 5 min de empezar quita la actividad de \"empezó tu ayuno\"")
    func endedRightAfterStart() {
        let start = Fixture.date(2026, 11, 9, 20)
        let end = Fixture.date(2026, 11, 9, 20, 5)
        let ended = RecordSpec(
            slotKey: SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday),
            origin: .schedule(Fixture.scheduleID),
            plannedStart: start,
            plannedEnd: Fixture.date(2026, 11, 10, 12),
            actualEnd: end,
            status: .endedEarly,
            timeZoneID: Fixture.mexico.identifier
        )
        // Lo que había en pantalla: la del inicio, que ya muestra el ayuno en
        // curso, y la del fin del plan, pedida a mano.
        let before = cues(at: end)
        let started = existing(before[0], .stale, id: "inicio")
        let planned = existing(before[1], .active, id: "fin")

        for seconds in [0.0, 1, 600] {
            let now = end.addingTimeInterval(seconds)
            let after = LiveActivityPlan.cues(for: Fixture.timeline([schedule], records: [ended]), now: now)
            let decision = LiveActivityPlan.reconcile(
                cues: after, existing: [started, planned], requested: [started.cue.key, planned.cue.key], now: now, canRequest: true
            )
            #expect(Set(decision.end) == ["inicio", "fin"])
            #expect(decision.update.isEmpty)
            #expect(!decision.kept.contains(started.cue.key))
        }
    }

    @Test("Se termina 15 min después del cambio, no antes")
    func endsAfterLinger() {
        let change = Fixture.date(2026, 11, 9, 20)
        let cue = cues(at: noon)[0]
        let tenAfter = change.addingTimeInterval(10 * 60)
        let keep = LiveActivityPlan.reconcile(
            cues: cues(at: tenAfter), existing: [existing(cue, .stale, id: "x")], requested: [cue.key], now: tenAfter, canRequest: false
        )
        #expect(keep.end.isEmpty)
        #expect(keep.kept.contains(cue.key))

        let fifteenAfter = change.addingTimeInterval(15 * 60)
        let end = LiveActivityPlan.reconcile(
            cues: cues(at: fifteenAfter), existing: [existing(cue, .stale, id: "x")], requested: [cue.key], now: fifteenAfter, canRequest: false
        )
        #expect(end.end == ["x"])
    }

    @Test("Una que la persona quitó no se vuelve a pedir")
    func dismissedStaysDismissed() {
        let now = Fixture.date(2026, 11, 9, 19, 40)
        let cues = cues(at: now)
        let decision = LiveActivityPlan.reconcile(
            cues: cues, existing: [existing(cues[0], .ended)], requested: [cues[0].key], now: now, canRequest: true
        )
        #expect(!decision.request.contains { $0.cue == cues[0] })
        #expect(decision.request.count == 3)
    }

    @Test("A menos de 30 min del cambio se pide sin programar")
    func insideLead() {
        let now = Fixture.date(2026, 11, 9, 19, 45)
        let decision = LiveActivityPlan.reconcile(cues: cues(at: now), existing: [], requested: [], now: now, canRequest: true)
        #expect(decision.request.first?.start == nil)
        #expect(decision.request.first?.staleDate == Fixture.date(2026, 11, 9, 20))
        #expect(decision.request.dropFirst().allSatisfy { $0.start != nil })
    }

    @Test("Nunca más de 4 entre pendientes y activas, contando las de prueba")
    func capacity() {
        let cues = cues(at: noon)
        let rehearsal = LiveActivityPlan.Existing(
            id: "r", cue: .init(kind: .fastEnds, date: noon.addingTimeInterval(300), fastStart: noon, fastEnd: noon.addingTimeInterval(300)),
            state: .pending, isRehearsal: true
        )
        let decision = LiveActivityPlan.reconcile(
            cues: cues, existing: [rehearsal, existing(cues[0], .pending)], requested: [cues[0].key], now: noon, canRequest: true
        )
        #expect(decision.end.isEmpty)
        #expect(decision.request.map(\.cue) == [cues[1], cues[2]])
    }

    @Test("La de prueba se termina 15 min después de su cambio")
    func rehearsalEnds() {
        let rehearsal = LiveActivityPlan.Existing(
            id: "r", cue: .init(kind: .fastEnds, date: noon, fastStart: noon.addingTimeInterval(-3600), fastEnd: noon),
            state: .stale, isRehearsal: true
        )
        let now = noon.addingTimeInterval(16 * 60)
        let decision = LiveActivityPlan.reconcile(cues: cues(at: now), existing: [rehearsal], requested: [], now: now, canRequest: false)
        #expect(decision.end == ["r"])
    }

    @Test("Si cambia lo que muestra: la pendiente se pide de nuevo y la activa se actualiza")
    func changedContent() {
        let cues = cues(at: noon)
        var old = cues[0]
        old.windowStart = Fixture.date(2026, 11, 9, 13)
        let pending = LiveActivityPlan.reconcile(
            cues: cues, existing: [existing(old, .pending, id: "p")], requested: [cues[0].key], now: noon, canRequest: true
        )
        #expect(pending.end == ["p"])
        #expect(pending.request.first?.cue == cues[0])

        let now = Fixture.date(2026, 11, 9, 19, 40)
        let active = LiveActivityPlan.reconcile(
            cues: self.cues(at: now), existing: [existing(old, .active, id: "a")], requested: [cues[0].key], now: now, canRequest: true
        )
        #expect(active.end.isEmpty)
        #expect(active.update == [.init(id: "a", cue: cues[0])])
    }

    @Test("La bitácora olvida lo que pasó hace más de 15 min y los avisos solo cubren lo que viene")
    func ledgerAndCovered() {
        let cues = cues(at: noon)
        let past = LiveActivityPlan.Key(kind: .fastEnds, date: noon.addingTimeInterval(-20 * 60))
        let recent = LiveActivityPlan.Key(kind: .fastEnds, date: noon.addingTimeInterval(-5 * 60))
        let pruned = LiveActivityPlan.prune([past, recent, cues[0].key], now: noon)
        #expect(pruned == [recent, cues[0].key])

        let covered = LiveActivityPlan.covered(kept: [cues[1].key], requested: [recent, cues[0].key], now: noon)
        #expect(covered == [cues[0].key, cues[1].key])
    }
}

@Suite("Live Activity · mostrar a mano (#25)")
struct LiveActivityShowTests {
    let schedule = Fixture.schedule(at: 20, fasting: 960)
    /// Lunes 9 a las 13:00: ventana; el siguiente cambio es el inicio de las 20:00.
    let noon = Fixture.date(2026, 11, 9, 13)

    func cues(at now: Date) -> [LiveActivityCue] {
        LiveActivityPlan.cues(for: Fixture.timeline([schedule]), now: now)
    }

    func existing(_ cue: LiveActivityCue, _ state: LiveActivityPlan.Existing.State, id: String) -> LiveActivityPlan.Existing {
        .init(id: id, cue: cue, state: state)
    }

    @Test("Sin nada: se pide ya la del siguiente cambio, sin programar, y luego las demás")
    func fromScratch() {
        let cues = cues(at: noon)
        let decision = LiveActivityPlan.reconcile(cues: cues, existing: [], requested: [], now: noon, canRequest: true, showNow: true)
        #expect(decision.shown == .requested(cues[0]))
        let first = decision.request.first
        #expect(first?.cue == cues[0])
        #expect(first?.start == nil)
        #expect(first?.isManual == true)
        #expect(first?.staleDate == cues[0].date)
        // No se pide dos veces el mismo cambio.
        #expect(decision.request.map(\.cue) == cues)
        #expect(decision.request.dropFirst().allSatisfy { !$0.isManual })
    }

    @Test("La programada que espera se termina y la de ahora la reemplaza")
    func replacesPending() {
        let cues = cues(at: noon)
        let decision = LiveActivityPlan.reconcile(
            cues: cues,
            existing: cues.enumerated().map { existing($1, .pending, id: "p\($0)") },
            requested: Set(cues.map(\.key)), now: noon, canRequest: true, showNow: true
        )
        #expect(decision.end == ["p0"])
        #expect(decision.request.map(\.cue) == [cues[0]])
        #expect(decision.shown == .requested(cues[0]))
        #expect(!decision.kept.contains(cues[0].key))
    }

    @Test("Si ya está en pantalla, no se pide otra")
    func alreadyShowing() {
        let now = Fixture.date(2026, 11, 9, 19, 40)
        let cues = cues(at: now)
        let decision = LiveActivityPlan.reconcile(
            cues: cues, existing: [existing(cues[0], .active, id: "a")], requested: [cues[0].key], now: now, canRequest: true, showNow: true
        )
        #expect(decision.shown == .alreadyShowing(cues[0]))
        #expect(decision.end.isEmpty)
        #expect(!decision.request.contains { $0.cue == cues[0] })
    }

    @Test("Aunque la persona haya quitado la programada, a mano sí se pide")
    func dismissedButAsked() {
        let cues = cues(at: noon)
        let decision = LiveActivityPlan.reconcile(
            cues: cues, existing: [existing(cues[0], .ended, id: "x")], requested: [cues[0].key], now: noon, canRequest: true, showNow: true
        )
        #expect(decision.shown == .requested(cues[0]))
    }

    @Test("Puede usar el lugar libre; con las 5 ocupadas no cabe")
    func room() {
        let cues = cues(at: noon)
        let rehearsals = (0..<4).map { index in
            LiveActivityPlan.Existing(
                id: "r\(index)",
                cue: .init(kind: .fastEnds, date: noon.addingTimeInterval(Double(300 + index)), fastStart: noon, fastEnd: noon.addingTimeInterval(300)),
                state: .active, isRehearsal: true
            )
        }
        let fits = LiveActivityPlan.reconcile(cues: cues, existing: rehearsals, requested: [], now: noon, canRequest: true, showNow: true)
        #expect(fits.shown == .requested(cues[0]))
        #expect(fits.request.count == 1)

        var full = rehearsals
        full.append(.init(
            id: "r4", cue: .init(kind: .fastEnds, date: noon.addingTimeInterval(310), fastStart: noon, fastEnd: noon.addingTimeInterval(310)),
            state: .active, isRehearsal: true
        ))
        let noRoom = LiveActivityPlan.reconcile(cues: cues, existing: full, requested: [], now: noon, canRequest: true, showNow: true)
        #expect(noRoom.shown == .noRoom)
        #expect(noRoom.request.isEmpty)
    }

    @Test("Sin horario no hay nada que mostrar")
    func nothingAhead() {
        let decision = LiveActivityPlan.reconcile(cues: [], existing: [], requested: [], now: noon, canRequest: true, showNow: true)
        #expect(decision.shown == .nothingAhead)
    }

    @Test("Sin poder pedir, no se contesta nada")
    func cannotRequest() {
        let decision = LiveActivityPlan.reconcile(cues: cues(at: noon), existing: [], requested: [], now: noon, canRequest: false, showNow: true)
        #expect(decision.shown == nil)
    }

    @Test("La pedida a mano no cubre el aviso de 30 min")
    func manualKeepsNotification() {
        let cues = cues(at: noon)
        let covered = LiveActivityPlan.covered(kept: [cues[1].key], requested: [cues[0].key, cues[1].key], manual: [cues[0].key], now: noon)
        #expect(covered == [cues[1].key])
    }
}

@Suite("Live Activity · dial")
struct LiveActivityDialTests {
    let calendar = Fixture.calendar(Fixture.mexico)
    let cue = LiveActivityCue(
        kind: .fastEnds,
        date: Fixture.date(2026, 11, 10, 12),
        fastStart: Fixture.date(2026, 11, 9, 20),
        fastEnd: Fixture.date(2026, 11, 10, 12),
        windowEnd: Fixture.date(2026, 11, 10, 20)
    )

    @Test("Ayunando: el arco recorrido; después del cambio, la ventana llenándose")
    func fastEnds() {
        let before = cue.dial(at: Fixture.date(2026, 11, 10, 11, 30), calendar: calendar)
        #expect(before.fastStartMinute == 20 * 60)
        #expect(before.fastMinutes == 960)
        #expect(abs(before.fastProgress - 930.0 / 960) < 0.0001)
        #expect(before.windowProgress == 0)
        #expect(before.windowMinutes == 480)

        let after = cue.dial(at: Fixture.date(2026, 11, 10, 14), calendar: calendar)
        #expect(after.fastProgress == 1)
        #expect(after.windowProgress == 0.25)
        #expect(after.nowMinute == 14 * 60)
    }

    @Test("Antes de empezar: la ventana anterior llenándose y el ayuno por delante")
    func fastStarts() {
        let start = LiveActivityCue(
            kind: .fastStarts,
            date: Fixture.date(2026, 11, 9, 20),
            fastStart: Fixture.date(2026, 11, 9, 20),
            fastEnd: Fixture.date(2026, 11, 10, 12),
            windowStart: Fixture.date(2026, 11, 9, 12)
        )
        let before = start.dial(at: Fixture.date(2026, 11, 9, 19, 30), calendar: calendar)
        #expect(before.fastProgress == 0)
        #expect(before.windowStartMinute == 12 * 60)
        #expect(before.windowMinutes == 480)
        #expect(abs(before.windowProgress - 450.0 / 480) < 0.0001)

        let after = start.dial(at: Fixture.date(2026, 11, 9, 20), calendar: calendar)
        #expect(after.fastProgress == 0)
        #expect(after.windowProgress == 0)
    }
}
