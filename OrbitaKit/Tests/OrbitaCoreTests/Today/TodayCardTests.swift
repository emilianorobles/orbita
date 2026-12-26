import Foundation
import Testing
@testable import OrbitaCore

/// Horario de todas las pruebas: diario, de 20:00 a 12:00 (16 h), en Ciudad de México.
@Suite("Tarjeta del panel de Hoy")
struct TodayCardTests {
    let sixteen = Fixture.schedule(at: 20, fasting: 16 * 60)

    func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        Fixture.date(2026, 11, day, hour, minute)
    }

    /// El registro del ayuno que empieza el lunes 9 a las 20:00.
    func record(_ status: FastRecordStatus, actualEnd: Date? = nil, continues: Bool = false) -> RecordSpec {
        RecordSpec(
            slotKey: SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday),
            origin: .schedule(Fixture.scheduleID),
            plannedStart: at(9, 20),
            plannedEnd: at(10, 12),
            actualEnd: actualEnd,
            status: status,
            continuesPastPlan: continues,
            timeZoneID: Fixture.mexico.identifier
        )
    }

    func card(at date: Date, schedules: [ScheduleSpec]? = nil, records: [RecordSpec] = []) -> TodayCard {
        let timeline = Fixture.timeline(schedules ?? [sixteen], records: records)
        return TodayCard.make(state: TodayState.make(timeline: timeline, now: date), timeline: timeline, now: date)
    }

    @Test("Ayunando: el siguiente hito y su hora")
    func nextMilestone() {
        #expect(card(at: at(9, 22)) == .nextMilestone(BodyMilestone(kind: .digestion, offset: 4 * 3600, isReached: false), at: at(10, 0)))
        // Justo a la hora de un hito, sigue el que viene.
        #expect(card(at: at(10, 0)) == .nextMilestone(BodyMilestone(kind: .reserves, offset: 8 * 3600, isReached: false), at: at(10, 4)))
        #expect(card(at: at(10, 7, 59)) == .nextMilestone(BodyMilestone(kind: .fat, offset: 12 * 3600, isReached: false), at: at(10, 8)))
    }

    @Test("Sin hitos antes de la meta: el último que alcanzaste, también en la última hora")
    func currentMilestone() {
        let fat = TodayCard.currentMilestone(BodyMilestone(kind: .fat, offset: 12 * 3600, isReached: true), since: at(10, 8))
        #expect(card(at: at(10, 8)) == fat)
        #expect(card(at: at(10, 11, 30)) == fat)
    }

    @Test("Un ayuno más corto que el primer hito no se queda sin tarjeta")
    func shortFast() {
        let three = Fixture.schedule(at: 20, fasting: 3 * 60)
        #expect(card(at: at(9, 21), schedules: [three]) == .currentMilestone(BodyMilestone(kind: .start, offset: 0, isReached: true), since: at(9, 20)))
    }

    @Test("Horas extra: inicio, meta y siguiente")
    func extraHours() {
        #expect(card(at: at(10, 13), records: [record(.active, continues: true)])
            == .hours(.current, [.start(at(9, 20)), .goal(at(10, 12)), .nextStart(at(10, 20))]))
        // Ya pasó la hora del siguiente: empezaría al terminar, no hay hora que dar.
        #expect(card(at: at(10, 21), records: [record(.active, continues: true)])
            == .hours(.current, [.start(at(9, 20)), .goal(at(10, 12))]))
    }

    @Test("Meta cumplida: no repite la hora en que abrió la ventana")
    func goalReached() {
        #expect(card(at: at(10, 12, 30))
            == .hours(.lastAndNext, [.start(at(9, 20)), .nextStart(at(10, 20)), .nextGoal(at(11, 12))]))
    }

    @Test("Ventana: no repite cuándo empieza el siguiente")
    func window() {
        #expect(card(at: at(10, 16)) == .hours(.lastAndNext, [.start(at(9, 20)), .end(at(10, 12)), .nextGoal(at(11, 12))]))
        // Si terminaste antes, el fin es el real.
        #expect(card(at: at(10, 16), records: [record(.endedEarly, actualEnd: at(10, 10))])
            == .hours(.lastAndNext, [.start(at(9, 20)), .end(at(10, 10)), .nextGoal(at(11, 12))]))
    }

    @Test("Primer ayuno: su meta, su duración y el que le sigue")
    func firstFast() {
        let created = Fixture.schedule(at: 20, fasting: 16 * 60, createdAt: at(9, 21))
        #expect(card(at: at(9, 21), schedules: [created])
            == .hours(.first, [.goal(at(11, 12)), .duration(16 * 3600), .nextStart(at(11, 20))]))
    }

    @Test("Descanso, y la ventana que le sigue: la meta y la duración del siguiente ayuno")
    func restDay() {
        let next = TodayCard.hours(.next, [.goal(at(11, 12)), .duration(16 * 3600)])
        #expect(card(at: at(9, 23), records: [record(.skipped)]) == next)
        #expect(card(at: at(10, 13), records: [record(.skipped)]) == next)
    }

    @Test("Sin horario activo lleva a los horarios")
    func noSchedule() {
        #expect(card(at: at(9, 22), schedules: [Fixture.schedule(at: 20, fasting: 16 * 60, isActive: false)]) == .schedules)
    }
}
