import Foundation
import Testing
@testable import OrbitaCore

// Tablas de PLAN §13 para `FastingTimeline`. Todas en Ciudad de México
// (sin horario de verano) salvo donde se indica otra zona.

@Suite("Motor del ayuno · duraciones")
struct DurationTests {
    @Test("Horario de 20:00: ayuna al empezar, ventana al terminar", arguments: [720, 840, 960, 1080, 1200, 1435])
    func scheduledDurations(minutes: Int) throws {
        let timeline = Fixture.timeline([Fixture.schedule(at: 20, fasting: minutes)])
        let start = Fixture.date(2026, 11, 9, 20)
        let end = start.addingTimeInterval(Double(minutes) * 60)

        let fasting = timeline.phase(at: start.addingTimeInterval(60))
        #expect(fasting.isFasting)
        let occurrence = try #require(fasting.occurrence)
        #expect(occurrence.start == start)
        #expect(occurrence.end == end)
        #expect(occurrence.duration == Double(minutes) * 60)
        #expect(occurrence.completion == 1)

        // Al llegar al fin, el ayuno se da por completo sin tocar nada (D-041).
        let window = timeline.phase(at: end)
        #expect(window.windowEnd == Fixture.date(2026, 11, 10, 20))
        #expect(window.occurrence?.slotKey == occurrence.slotKey)
    }

    @Test("Planes de una vez de más de 24 h", arguments: [36, 48])
    func oneOffDurations(hours: Int) throws {
        let plan = OneOffSpec(id: Fixture.oneOffID, start: Fixture.date(2026, 11, 9, 18), durationMinutes: hours * 60)
        let timeline = Fixture.timeline([Fixture.schedule(at: 20, fasting: 960)], oneOffs: [plan])
        let end = plan.start.addingTimeInterval(Double(hours) * 3600)

        guard case .fastingExtended(let occurrence) = timeline.phase(at: plan.start.addingTimeInterval(3600)) else {
            Issue.record("Esperaba fastingExtended")
            return
        }
        #expect(occurrence.duration == Double(hours) * 3600)
        #expect(occurrence.creditDay == LocalDay(end, in: Fixture.mexico))

        // Las ocurrencias del horario que pisa quedan suprimidas: a la mitad
        // del plan sigue siendo el plan, no el ayuno de las 20:00.
        #expect(timeline.phase(at: end.addingTimeInterval(-60)).occurrence?.origin == .oneOff(Fixture.oneOffID))

        // Al terminar, la ventana va hasta el siguiente horario que ya no pisa.
        let after = timeline.phase(at: end.addingTimeInterval(60))
        let nextStart = try #require(after.windowEnd)
        #expect(nextStart >= end)
        #expect(Fixture.calendar(Fixture.mexico).component(.hour, from: nextStart) == 20)
    }
}

@Suite("Motor del ayuno · medianoche")
struct MidnightTests {
    @Test("Un ayuno que cruza la medianoche cuenta para el día en que termina")
    func creditDay() throws {
        let timeline = Fixture.timeline([Fixture.schedule(at: 20, fasting: 960)])
        let occurrence = try #require(timeline.phase(at: Fixture.date(2026, 11, 9, 23)).occurrence)
        #expect(occurrence.slotKey.hasSuffix("2026-11-09"))
        #expect(occurrence.creditDay == LocalDay(year: 2026, month: 11, day: 10))
    }

    @Test("Un ayuno que termina antes de la medianoche cuenta para el mismo día")
    func sameDayCredit() throws {
        let timeline = Fixture.timeline([Fixture.schedule(at: 7, fasting: 960)])
        let occurrence = try #require(timeline.phase(at: Fixture.date(2026, 11, 9, 12)).occurrence)
        #expect(occurrence.end == Fixture.date(2026, 11, 9, 23))
        #expect(occurrence.creditDay == Fixture.monday)
    }

    @Test("La ventana cruza la medianoche hasta el siguiente inicio")
    func windowAcrossMidnight() {
        // 08:00 a 22:00; la ventana va de las 22:00 a las 08:00 del día siguiente.
        let timeline = Fixture.timeline([Fixture.schedule(at: 8, fasting: 840)])
        for hour in [22, 23] {
            let phase = timeline.phase(at: Fixture.date(2026, 11, 9, hour, 30))
            #expect(phase.windowEnd == Fixture.date(2026, 11, 10, 8))
            #expect(phase.occurrence?.end == Fixture.date(2026, 11, 9, 22))
        }
        #expect(timeline.phase(at: Fixture.date(2026, 11, 10, 3)).windowEnd == Fixture.date(2026, 11, 10, 8))
    }
}

@Suite("Motor del ayuno · zonas horarias")
struct TimeZoneTests {
    @Test("El horario es flotante: 20:00 son las 20:00 de donde estés")
    func floatingSchedule() throws {
        let schedule = Fixture.schedule(at: 20, fasting: 960)
        // La del día 9: la del 8 también toca esa mañana porque termina a las 12:00.
        let inMexico = try #require(Fixture.timeline([schedule], in: Fixture.mexico)
            .occurrences(in: DateInterval(start: Fixture.date(2026, 11, 9, 0), duration: 86_400))
            .first { $0.slotKey.hasSuffix("2026-11-09") })
        let inMadrid = try #require(Fixture.timeline([schedule], in: Fixture.madrid)
            .occurrences(in: DateInterval(start: Fixture.date(2026, 11, 9, 0, in: Fixture.madrid), duration: 86_400))
            .first { $0.slotKey.hasSuffix("2026-11-09") })
        #expect(inMexico.start == Fixture.date(2026, 11, 9, 20, in: Fixture.mexico))
        #expect(inMadrid.start == Fixture.date(2026, 11, 9, 20, in: Fixture.madrid))
        #expect(inMadrid.start != inMexico.start)
    }

    @Test("Viajar con un ayuno fijado conserva su fin absoluto (D-024, D-059)")
    func travelKeepsAbsoluteEnd() throws {
        let schedule = Fixture.schedule(at: 20, fasting: 960)
        // Empieza a las 20:00 en Ciudad de México; la app lo ve y lo fija.
        let atHome = Fixture.timeline([schedule], in: Fixture.mexico)
        let started = try #require(atHome.phase(at: Fixture.date(2026, 11, 9, 21)).occurrence)
        let pinned = started.pinnedAsActive()
        #expect(pinned.status == .active)
        #expect(pinned.timeZoneID == "America/Mexico_City")

        // Aterriza en Madrid a media mañana del 10 (03:00 en Ciudad de México).
        let landed = Fixture.date(2026, 11, 10, 10, in: Fixture.madrid)
        let abroad = Fixture.timeline([schedule], records: [pinned], in: Fixture.madrid)
        let phase = abroad.phase(at: landed)
        #expect(phase.isFasting)
        #expect(phase.occurrence?.end == Fixture.date(2026, 11, 10, 12, in: Fixture.mexico))
        #expect(phase.occurrence?.creditDay == LocalDay(year: 2026, month: 11, day: 10))

        // Sin fijarlo, el horario flotante lo movería a las 12:00 de Madrid:
        // por eso la app debe fijar el ayuno en curso.
        let unpinned = Fixture.timeline([schedule], in: Fixture.madrid).phase(at: landed)
        #expect(unpinned.occurrence?.end == Fixture.date(2026, 11, 10, 12, in: Fixture.madrid))
    }

    @Test("El día de crédito usa la zona del registro, no la actual")
    func creditDayUsesRecordZone() {
        // Termina a las 23:30 del 10 en Ciudad de México: en Madrid ya es el 11.
        let record = RecordSpec(
            slotKey: SlotKey.schedule(Fixture.scheduleID, day: LocalDay(year: 2026, month: 11, day: 10)),
            origin: .schedule(Fixture.scheduleID),
            plannedStart: Fixture.date(2026, 11, 10, 7, 30),
            plannedEnd: Fixture.date(2026, 11, 10, 23, 30),
            status: .completed,
            timeZoneID: "America/Mexico_City"
        )
        let timeline = Fixture.timeline([], records: [record], in: Fixture.madrid)
        let occurrence = timeline.occurrences(in: DateInterval(start: record.plannedStart, end: record.plannedEnd)).first
        #expect(occurrence?.creditDay == LocalDay(year: 2026, month: 11, day: 10))
    }
}

/// Un caso de horario de verano: el ayuno de 20:00 a 12:00 que empieza `day`.
struct DSTCase: Sendable, CustomTestStringConvertible {
    let zoneID: String
    let day: LocalDay
    let realHours: Double
    var testDescription: String { "\(zoneID) \(day): \(realHours) h" }
}

@Suite("Motor del ayuno · horario de verano")
struct DaylightSavingTests {
    @Test("20:00 a 12:00 dura 15 h en primavera y 17 h en otoño (D-006)", arguments: [
        DSTCase(zoneID: "America/New_York", day: LocalDay(year: 2026, month: 3, day: 7), realHours: 15),
        DSTCase(zoneID: "America/New_York", day: LocalDay(year: 2026, month: 10, day: 31), realHours: 17),
        DSTCase(zoneID: "Europe/Madrid", day: LocalDay(year: 2026, month: 3, day: 28), realHours: 15),
        DSTCase(zoneID: "Europe/Madrid", day: LocalDay(year: 2026, month: 10, day: 24), realHours: 17),
    ])
    func wallClockEnd(_ dst: DSTCase) throws {
        let zone = Fixture.zone(dst.zoneID)
        let calendar = Fixture.calendar(zone)
        let timeline = Fixture.timeline([Fixture.schedule(at: 20, fasting: 960)], in: zone)
        let start = dst.day.date(atMinute: 20 * 60, in: calendar)
        let occurrence = try #require(timeline.phase(at: start.addingTimeInterval(3600)).occurrence)

        let end = try #require(occurrence.end)
        #expect(calendar.component(.hour, from: end) == 12)
        #expect(occurrence.duration == dst.realHours * 3600)
        #expect(occurrence.completion == 1)
        #expect(occurrence.creditDay == dst.day.adding(days: 1))
    }

    @Test("Un plan de una vez dura tiempo real aunque cambie el horario")
    func oneOffAcrossDST() throws {
        let start = Fixture.date(2026, 3, 7, 18, in: Fixture.newYork)
        let plan = OneOffSpec(id: Fixture.oneOffID, start: start, durationMinutes: 36 * 60)
        let timeline = Fixture.timeline([], oneOffs: [plan], in: Fixture.newYork)
        let occurrence = try #require(timeline.phase(at: start.addingTimeInterval(3600)).occurrence)
        #expect(occurrence.duration == TimeInterval(36 * 3600))
        // 36 h reales después de las 18:00 del 7 son las 07:00 del 9 (no las 06:00).
        #expect(occurrence.end == Fixture.date(2026, 3, 9, 7, in: Fixture.newYork))
    }

    @Test("Un horario en la hora que no existe empieza después del salto")
    func scheduleInSpringGap() throws {
        let timeline = Fixture.timeline([Fixture.schedule(at: 2, 30, fasting: 600)], in: Fixture.newYork)
        let day = DateInterval(start: Fixture.date(2026, 3, 8, 0, in: Fixture.newYork), duration: 20 * 3600)
        let occurrence = try #require(timeline.occurrences(in: day).first { $0.slotKey.hasSuffix("2026-03-08") })
        #expect(occurrence.start == Fixture.date(2026, 3, 8, 3, 30, in: Fixture.newYork))
        #expect(occurrence.end == Fixture.date(2026, 3, 8, 12, 30, in: Fixture.newYork))
    }
}

@Suite("Motor del ayuno · ajustes del día")
struct DayAdjustmentTests {
    let schedule = Fixture.schedule(at: 20, fasting: 960)
    let slot = SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday)

    func record(
        actualStart: Date? = nil,
        actualEnd: Date? = nil,
        status: FastRecordStatus,
        continuesPastPlan: Bool = false
    ) -> RecordSpec {
        RecordSpec(
            slotKey: slot,
            origin: .schedule(Fixture.scheduleID),
            plannedStart: Fixture.date(2026, 11, 9, 20),
            plannedEnd: Fixture.date(2026, 11, 10, 12),
            actualStart: actualStart,
            actualEnd: actualEnd,
            status: status,
            continuesPastPlan: continuesPastPlan,
            timeZoneID: "America/Mexico_City"
        )
    }

    @Test("Empecé más tarde: el fin se corre y conserva la duración (D-008)")
    func startedLate() throws {
        let late = record(actualStart: Fixture.date(2026, 11, 9, 21), status: .active)
        let timeline = Fixture.timeline([schedule], records: [late])

        #expect(!timeline.phase(at: Fixture.date(2026, 11, 9, 20, 30)).isFasting)
        let fasting = timeline.phase(at: Fixture.date(2026, 11, 10, 12, 30))
        #expect(fasting.isFasting)
        #expect(fasting.occurrence?.end == Fixture.date(2026, 11, 10, 13))
        #expect(fasting.occurrence?.completion == 1)
        #expect(timeline.phase(at: Fixture.date(2026, 11, 10, 13)).windowEnd == Fixture.date(2026, 11, 10, 20))
    }

    @Test("Terminé antes: 14 de 16 h es 87.5 % (D-007)")
    func endedEarly() throws {
        let early = record(actualEnd: Fixture.date(2026, 11, 10, 10), status: .endedEarly)
        let timeline = Fixture.timeline([schedule], records: [early])

        let window = timeline.phase(at: Fixture.date(2026, 11, 10, 10, 30))
        #expect(window.windowEnd == Fixture.date(2026, 11, 10, 20))
        let occurrence = try #require(window.occurrence)
        #expect(occurrence.recordStatus == .endedEarly)
        #expect(occurrence.completion == 0.875)
        #expect(occurrence.creditDay == LocalDay(year: 2026, month: 11, day: 10))
    }

    @Test("Hoy no ayuno: descanso en las horas del plan, sin cambios que avisar")
    func skipped() throws {
        let timeline = Fixture.timeline([schedule], records: [record(status: .skipped)])

        guard case .restDay(let rest) = timeline.phase(at: Fixture.date(2026, 11, 9, 23)) else {
            Issue.record("Esperaba restDay")
            return
        }
        #expect(rest.creditDay == nil)
        #expect(timeline.phase(at: Fixture.date(2026, 11, 10, 12, 30)).windowEnd == Fixture.date(2026, 11, 10, 20))

        let next = try #require(timeline.transitions(after: Fixture.date(2026, 11, 9, 19), limit: 1).first)
        #expect(next.kind == .fastStarts)
        #expect(next.date == Fixture.date(2026, 11, 10, 20))
    }

    @Test("Sigo ayunando: el ayuno queda abierto y absorbe el siguiente (D-041, D-027)")
    func continuesPastPlan() throws {
        let open = record(status: .active, continuesPastPlan: true)
        let timeline = Fixture.timeline([schedule], records: [open])

        let afterPlan = timeline.phase(at: Fixture.date(2026, 11, 10, 15))
        #expect(afterPlan.isFasting)
        #expect(afterPlan.occurrence?.isOpenEnded == true)
        #expect(afterPlan.occurrence?.completion == nil)
        // A la hora del siguiente horario sigue siendo el mismo ayuno.
        #expect(timeline.phase(at: Fixture.date(2026, 11, 10, 21)).occurrence?.slotKey == slot)
        // Un ayuno abierto no tiene fin que avisar.
        #expect(timeline.transitions(after: Fixture.date(2026, 11, 10, 13), limit: 5)
            .allSatisfy { $0.occurrence.slotKey != slot })
    }

    @Test("Al cerrar las horas extra, el siguiente horario se recorta (D-027)")
    func overtimeThenTrim() throws {
        let closed = record(actualEnd: Fixture.date(2026, 11, 10, 22), status: .completed, continuesPastPlan: true)
        let timeline = Fixture.timeline([schedule], records: [closed])

        let first = try #require(timeline.phase(at: Fixture.date(2026, 11, 10, 21)).occurrence)
        #expect(first.slotKey == slot)
        #expect(first.completion == 26.0 / 16.0)

        let next = try #require(timeline.phase(at: Fixture.date(2026, 11, 10, 22, 30)).occurrence)
        #expect(next.slotKey != slot)
        #expect(next.start == Fixture.date(2026, 11, 10, 22))
        #expect(next.end == Fixture.date(2026, 11, 11, 12))
    }
}

@Suite("Motor del ayuno · varios horarios")
struct MultipleScheduleTests {
    @Test("Entre semana y fin de semana con horarios distintos")
    func weekdaysAndWeekend() throws {
        let workweek = Fixture.schedule(at: 20, fasting: 960, on: .weekdays)
        let weekend = Fixture.schedule(id: Fixture.secondScheduleID, at: 18, fasting: 840, on: .weekend)
        let timeline = Fixture.timeline([workweek, weekend])

        // Del lunes 9 a las 00:00 al lunes 16 a las 00:00 empiezan 7 ayunos.
        let week = DateInterval(start: Fixture.date(2026, 11, 9, 0), end: Fixture.date(2026, 11, 16, 0))
        let started = timeline.occurrences(in: week).filter { week.contains($0.start) }
        #expect(started.count == 7)
        #expect(started.filter { $0.origin == .schedule(Fixture.secondScheduleID) }.count == 2)

        let saturday = try #require(started.first { $0.slotKey.hasSuffix("2026-11-14") })
        #expect(saturday.start == Fixture.date(2026, 11, 14, 18))
    }

    @Test("Si se enciman, gana el que empezó y el siguiente se recorta")
    func overlapTrims() throws {
        // Lunes 20:00 + 20 h = martes 16:00; el del martes empieza 14:00.
        let monday = Fixture.schedule(at: 20, fasting: 1200, on: .monday)
        let tuesday = Fixture.schedule(id: Fixture.secondScheduleID, at: 14, fasting: 360, on: .tuesday)
        let timeline = Fixture.timeline([monday, tuesday])

        #expect(timeline.phase(at: Fixture.date(2026, 11, 10, 15)).occurrence?.origin == .schedule(Fixture.scheduleID))
        let trimmed = try #require(timeline.phase(at: Fixture.date(2026, 11, 10, 17)).occurrence)
        #expect(trimmed.origin == .schedule(Fixture.secondScheduleID))
        #expect(trimmed.start == Fixture.date(2026, 11, 10, 16))
        #expect(trimmed.plannedDuration == 4 * 3600)

        // Al terminar uno empieza el otro: primero el fin, luego el inicio.
        let changes = timeline.transitions(after: Fixture.date(2026, 11, 9, 19), limit: 4)
        #expect(changes.map(\.kind) == [.fastStarts, .fastEnds, .fastStarts, .fastEnds])
        #expect(changes[1].date == changes[2].date)
    }

    @Test("Si queda cubierto por completo, desaparece")
    func overlapRemoves() {
        let monday = Fixture.schedule(at: 20, fasting: 1200, on: .monday)
        let tuesday = Fixture.schedule(id: Fixture.secondScheduleID, at: 14, fasting: 60, on: .tuesday)
        let timeline = Fixture.timeline([monday, tuesday])
        let day = DateInterval(start: Fixture.date(2026, 11, 10, 0), duration: 86_400)
        #expect(timeline.occurrences(in: day).allSatisfy { $0.origin == .schedule(Fixture.scheduleID) })
    }
}

@Suite("Motor del ayuno · sin horario y transiciones")
struct EdgeTests {
    @Test("Sin horarios activos no hay fase de ayuno ni ventana")
    func noSchedule() {
        let at = Fixture.date(2026, 11, 9, 21)
        #expect(Fixture.timeline([]).phase(at: at) == .noSchedule)
        #expect(Fixture.timeline([Fixture.schedule(at: 20, fasting: 960, isActive: false)]).phase(at: at) == .noSchedule)
        #expect(Fixture.timeline([Fixture.schedule(at: 20, fasting: 960, on: [])]).phase(at: at) == .noSchedule)
    }

    @Test("Un horario nuevo no inventa ayunos de antes de crearlo")
    func createdAt() {
        let created = Fixture.date(2026, 11, 9, 21)
        let timeline = Fixture.timeline([Fixture.schedule(at: 20, fasting: 960, createdAt: created)])
        let phase = timeline.phase(at: Fixture.date(2026, 11, 9, 21, 30))
        #expect(phase == .window(until: Fixture.date(2026, 11, 10, 20), after: nil))
    }

    @Test("Transiciones en orden, después de la fecha y hasta el límite")
    func transitions() {
        let timeline = Fixture.timeline([Fixture.schedule(at: 20, fasting: 960)])
        let changes = timeline.transitions(after: Fixture.date(2026, 11, 9, 12), limit: 4)
        #expect(changes.map(\.date) == [
            Fixture.date(2026, 11, 9, 20),
            Fixture.date(2026, 11, 10, 12),
            Fixture.date(2026, 11, 10, 20),
            Fixture.date(2026, 11, 11, 12),
        ])
        #expect(changes.map(\.kind) == [.fastStarts, .fastEnds, .fastStarts, .fastEnds])
        #expect(timeline.transitions(after: Fixture.date(2026, 11, 9, 20), limit: 1).first?.kind == .fastEnds)
        #expect(timeline.transitions(after: .distantPast, limit: 0).isEmpty)
    }

    @Test("Un registro de un horario que ya no existe sigue en la historia")
    func orphanRecord() {
        let record = RecordSpec(
            slotKey: SlotKey.schedule(Fixture.secondScheduleID, day: Fixture.monday),
            origin: .schedule(Fixture.secondScheduleID),
            plannedStart: Fixture.date(2026, 11, 9, 6),
            plannedEnd: Fixture.date(2026, 11, 9, 18),
            status: .completed,
            timeZoneID: "America/Mexico_City"
        )
        let timeline = Fixture.timeline([Fixture.schedule(at: 20, fasting: 960)], records: [record])
        #expect(timeline.phase(at: Fixture.date(2026, 11, 9, 12)).occurrence?.slotKey == record.slotKey)
    }
}
