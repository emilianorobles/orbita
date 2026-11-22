import Foundation
import Testing
@testable import OrbitaCore

// Qué avisos tocan (PLAN §7.4, D-064, D-072). Horario de 20:00 con 16 h de
// ayuno en Ciudad de México salvo donde se indica otra cosa.

@Suite("Avisos · qué toca")
struct FastReminderPlanTests {
    let schedule = Fixture.schedule(at: 20, fasting: 960)
    /// Lunes 9 a mediodía: ventana, el siguiente ayuno empieza a las 20:00.
    let noon = Fixture.date(2026, 11, 9, 12)

    @Test("Una semana de un horario diario da 21 avisos, 3 por ayuno")
    func weekOfDailySchedule() throws {
        let reminders = FastReminderPlan.reminders(for: Fixture.timeline([schedule]), now: noon)
        #expect(reminders.count == 21)
        #expect(reminders.count { $0.kind == .lastCall } == 7)
        #expect(reminders.count { $0.kind == .windowSoon } == 7)
        #expect(reminders.count { $0.kind == .fastComplete } == 7)

        let first = Array(reminders.prefix(3))
        #expect(first.map(\.kind) == [.lastCall, .windowSoon, .fastComplete])
        #expect(first[0].fireDate == Fixture.date(2026, 11, 9, 19, 30))
        #expect(first[1].fireDate == Fixture.date(2026, 11, 10, 11, 30))
        #expect(first[2].fireDate == Fixture.date(2026, 11, 10, 12))
        // Los tres son del mismo ayuno.
        #expect(Set(first.map(\.slotKey)).count == 1)
        #expect(first[2].fastStart == Fixture.date(2026, 11, 9, 20))
        #expect(first[2].fastDuration == 16 * 3600)
    }

    @Test("En orden, sin pasados y nada más allá de 7 días")
    func orderAndWindow() {
        let reminders = FastReminderPlan.reminders(for: Fixture.timeline([schedule]), now: noon)
        #expect(reminders.map(\.fireDate) == reminders.map(\.fireDate).sorted())
        #expect(reminders.allSatisfy { $0.fireDate > noon && $0.fireDate <= noon.addingTimeInterval(7 * 86_400) })
        #expect(!reminders.contains { $0.repeats })
    }

    @Test("Identificadores estables y con el prefijo de la app")
    func stableIdentifiers() {
        let reminders = FastReminderPlan.reminders(for: Fixture.timeline([schedule]), now: noon)
        #expect(Set(reminders.map(\.id)).count == reminders.count)
        #expect(reminders.allSatisfy { $0.id.hasPrefix(Reminder.idPrefix) })
        let key = SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday)
        #expect(reminders.first?.id == "orbita.fast.lastcall.\(key)")

        // Una hora después, los mismos avisos tienen los mismos identificadores.
        let later = FastReminderPlan.reminders(for: Fixture.timeline([schedule]), now: noon.addingTimeInterval(3600))
        #expect(later.map(\.id) == reminders.map(\.id))
    }

    @Test("Con la Live Activity en todos los cambios solo queda \"¡Ayuno completo!\"")
    func liveActivityCoversAll() {
        let timeline = Fixture.timeline([schedule])
        let all = Set(timeline.transitions(after: noon, limit: 40).map { LiveActivityPlan.Key(kind: $0.kind, date: $0.date) })
        let reminders = FastReminderPlan.reminders(for: timeline, now: noon, options: .init(liveActivityCovers: all))
        #expect(reminders.count == 7)
        #expect(reminders.allSatisfy { $0.kind == .fastComplete })
    }

    @Test("La Live Activity cubre solo sus cambios: los siguientes avisan por notificación")
    func liveActivityCoversSome() {
        let timeline = Fixture.timeline([schedule])
        let firstFour = timeline.transitions(after: noon, limit: 4).map { LiveActivityPlan.Key(kind: $0.kind, date: $0.date) }
        let reminders = FastReminderPlan.reminders(for: timeline, now: noon, options: .init(liveActivityCovers: Set(firstFour)))
        // Dos ayunos cubiertos (4 cambios): de 21 avisos se quitan 4.
        #expect(reminders.count == 17)
        #expect(!reminders.contains { $0.kind != .fastComplete && $0.fireDate < Fixture.date(2026, 11, 11, 11) })
        #expect(reminders.first { $0.kind == .lastCall }?.fireDate == Fixture.date(2026, 11, 11, 19, 30))
    }

    @Test("A menos de 30 min del inicio ya no hay \"Última llamada\"")
    func lastCallAlreadyPassed() {
        let now = Fixture.date(2026, 11, 9, 19, 45)
        let reminders = FastReminderPlan.reminders(for: Fixture.timeline([schedule]), now: now)
        let today = SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday)
        #expect(!reminders.contains { $0.slotKey == today && $0.kind == .lastCall })
        #expect(reminders.contains { $0.slotKey == today && $0.kind == .fastComplete })
    }

    @Test("Si pasan del tope, se quitan los más lejanos")
    func capKeepsSoonest() {
        let all = FastReminderPlan.reminders(for: Fixture.timeline([schedule]), now: noon)
        let capped = FastReminderPlan.reminders(for: Fixture.timeline([schedule]), now: noon, options: .init(cap: 5))
        #expect(capped == Array(all.prefix(5)))
        #expect(FastReminderPlan.reminders(for: Fixture.timeline([schedule]), now: noon, options: .init(cap: 0)).isEmpty)
    }

    @Test("Varios horarios cortos nunca pasan del tope de 48")
    func defaultCap() {
        // Siete horarios, uno por día, no alcanzan: el tope solo se prueba con
        // planes de una vez muy seguidos (36 planes de 2 h en 7 días).
        let plans = (0..<36).map { index in
            OneOffSpec(
                id: UUID(uuidString: String(format: "00000000-0000-0000-0000-%012d", index))!,
                start: noon.addingTimeInterval(Double(index) * 4 * 3600 + 3600),
                durationMinutes: 120
            )
        }
        let reminders = FastReminderPlan.reminders(for: Fixture.timeline([], oneOffs: plans), now: noon)
        #expect(reminders.count == 48)
    }

    @Test("Sin horario no hay avisos")
    func noSchedule() {
        #expect(FastReminderPlan.reminders(for: Fixture.timeline([]), now: noon).isEmpty)
    }
}

@Suite("Avisos · ajustes del día")
struct FastReminderAdjustmentTests {
    let schedule = Fixture.schedule(at: 20, fasting: 960)
    let noon = Fixture.date(2026, 11, 9, 12)
    var todayKey: String { SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday) }

    func record(_ status: FastRecordStatus, actualStart: Date? = nil, continues: Bool = false) -> RecordSpec {
        RecordSpec(
            slotKey: todayKey,
            origin: .schedule(Fixture.scheduleID),
            plannedStart: Fixture.date(2026, 11, 9, 20),
            plannedEnd: Fixture.date(2026, 11, 10, 12),
            actualStart: actualStart,
            status: status,
            continuesPastPlan: continues,
            timeZoneID: Fixture.mexico.identifier
        )
    }

    @Test("\"Hoy no ayuno\" quita los tres avisos de ese ayuno")
    func skippedDay() {
        let reminders = FastReminderPlan.reminders(for: Fixture.timeline([schedule], records: [record(.skipped)]), now: noon)
        #expect(!reminders.contains { $0.slotKey == todayKey })
        #expect(reminders.count == 18)
    }

    @Test("\"Empecé más tarde\" corre el fin y conserva los identificadores")
    func startedLate() throws {
        let now = Fixture.date(2026, 11, 9, 22)
        let plain = FastReminderPlan.reminders(for: Fixture.timeline([schedule], records: [record(.active)]), now: now)
        let late = FastReminderPlan.reminders(
            for: Fixture.timeline([schedule], records: [record(.active, actualStart: Fixture.date(2026, 11, 9, 21))]),
            now: now
        )
        #expect(late.map(\.id) == plain.map(\.id))
        let complete = try #require(late.first { $0.slotKey == todayKey && $0.kind == .fastComplete })
        #expect(complete.fireDate == Fixture.date(2026, 11, 10, 13))
        let soon = try #require(late.first { $0.slotKey == todayKey && $0.kind == .windowSoon })
        #expect(soon.fireDate == Fixture.date(2026, 11, 10, 12, 30))
    }

    @Test("\"Sigo ayunando\" no tiene fin: no hay aviso de fin")
    func continuesPastPlan() {
        let now = Fixture.date(2026, 11, 10, 13)
        let reminders = FastReminderPlan.reminders(
            for: Fixture.timeline([schedule], records: [record(.active, continues: true)]), now: now
        )
        #expect(!reminders.contains { $0.slotKey == todayKey })
    }

    @Test("Un ayuno tan corto que su fin queda a menos de 30 min no avisa la ventana")
    func shortFastSkipsWindowSoon() {
        let plan = OneOffSpec(id: Fixture.oneOffID, start: Fixture.date(2026, 11, 9, 15), durationMinutes: 20)
        let reminders = FastReminderPlan.reminders(for: Fixture.timeline([], oneOffs: [plan]), now: noon)
        #expect(reminders.map(\.kind) == [.lastCall, .fastComplete])
    }
}

@Suite("Avisos · zonas horarias")
struct FastReminderTimeZoneTests {
    let schedule = Fixture.schedule(at: 20, fasting: 960)

    @Test("Un ayuno de horario sin asentar es flotante; uno fijado, absoluto")
    func floatingUntilPinned() throws {
        let home = Fixture.timeline([schedule])
        let pinned = try #require(home.phase(at: Fixture.date(2026, 11, 9, 21)).occurrence).pinnedAsActive()
        let now = Fixture.date(2026, 11, 9, 21)
        let reminders = FastReminderPlan.reminders(for: Fixture.timeline([schedule], records: [pinned]), now: now)

        let current = reminders.filter { $0.slotKey == pinned.slotKey }
        #expect(current.map(\.kind) == [.windowSoon, .fastComplete])
        #expect(current.allSatisfy { $0.timing == .absolute })
        #expect(reminders.filter { $0.slotKey != pinned.slotKey }.allSatisfy { $0.timing != .absolute })
    }

    @Test("Los planes de una vez son absolutos")
    func oneOffIsAbsolute() {
        let plan = OneOffSpec(id: Fixture.oneOffID, start: Fixture.date(2026, 11, 10, 18), durationMinutes: 36 * 60)
        let reminders = FastReminderPlan.reminders(for: Fixture.timeline([], oneOffs: [plan]), now: Fixture.date(2026, 11, 9, 12))
        #expect(reminders.count == 3)
        #expect(reminders.allSatisfy { $0.timing == .absolute })
    }

    @Test("Viajar: el ayuno fijado conserva su fin y los siguientes siguen la hora del lugar")
    func travel() throws {
        let pinned = try #require(Fixture.timeline([schedule]).phase(at: Fixture.date(2026, 11, 9, 21)).occurrence).pinnedAsActive()
        let landed = Fixture.date(2026, 11, 10, 10, in: Fixture.madrid)
        let reminders = FastReminderPlan.reminders(for: Fixture.timeline([schedule], records: [pinned], in: Fixture.madrid), now: landed)

        let complete = try #require(reminders.first { $0.slotKey == pinned.slotKey && $0.kind == .fastComplete })
        #expect(complete.fireDate == Fixture.date(2026, 11, 10, 12, in: Fixture.mexico))
        let nextCall = try #require(reminders.first { $0.kind == .lastCall })
        #expect(nextCall.fireDate == Fixture.date(2026, 11, 10, 19, 30, in: Fixture.madrid))
        guard case .floating(let components) = nextCall.timing else {
            Issue.record("Esperaba un aviso flotante")
            return
        }
        #expect(components.hour == 19 && components.minute == 30 && components.day == 10)
        #expect(components.timeZone == nil)
    }

    @Test("Las horas flotantes dan la misma fecha en su zona, también con horario de verano",
          arguments: [Fixture.mexico, Fixture.newYork, Fixture.madrid])
    func floatingMatchesFireDate(zone: TimeZone) {
        // Semanas con el cambio de otoño: Madrid el 25 de octubre y Nueva York el 1 de noviembre.
        for start in [Fixture.date(2026, 10, 22, 12, in: zone), Fixture.date(2026, 10, 29, 12, in: zone)] {
            let reminders = FastReminderPlan.reminders(for: Fixture.timeline([schedule], in: zone), now: start)
            // La ventana son 7 × 24 h reales: la semana del cambio de otoño
            // tiene una hora más y su último fin queda fuera.
            #expect(reminders.count >= 19)
            for reminder in reminders {
                guard case .floating(let components) = reminder.timing else {
                    Issue.record("Esperaba un aviso flotante")
                    continue
                }
                #expect(Fixture.calendar(zone).date(from: components) == reminder.fireDate)
            }
        }
    }
}
