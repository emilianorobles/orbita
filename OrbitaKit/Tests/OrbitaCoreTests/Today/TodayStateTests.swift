import Foundation
import Testing
@testable import OrbitaCore

/// Horario de todas las pruebas: diario, de 20:00 a 12:00 (16 h), en Ciudad de México.
@Suite("Estado de Hoy")
struct TodayStateTests {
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

    func state(at date: Date, schedules: [ScheduleSpec]? = nil, records: [RecordSpec] = []) -> TodayState {
        TodayState.make(timeline: Fixture.timeline(schedules ?? [sixteen], records: records), now: date)
    }

    @Test("Ayunando: la meta, la parte recorrida y la ventana que sigue")
    func fasting() throws {
        let today = state(at: at(9, 22))
        #expect(today.status == .fasting(goal: at(10, 12), isLastHour: false, continuesPastPlan: false))
        #expect(today.nextStart == at(10, 20))
        let dial = try #require(today.dial)
        #expect(dial.fastStartMinute == 1200)
        #expect(dial.fastMinutes == 960)
        #expect(dial.fastProgress == 120.0 / 960)
        #expect(dial.nowMinute == 1320)
        #expect(dial.windowStartMinute == 2160)
        #expect(dial.windowMinutes == 480)
        #expect(dial.windowProgress == 0)
    }

    @Test("La última hora antes de la meta")
    func lastHour() {
        #expect(state(at: at(10, 11, 30)).status == .fasting(goal: at(10, 12), isLastHour: true, continuesPastPlan: false))
    }

    @Test("Recién cumplido se ofrece Sigo ayunando durante una hora")
    func goalReached() throws {
        let today = state(at: at(10, 12, 30))
        #expect(today.status == .goalReached(endedAt: at(10, 12), windowUntil: at(10, 20)))
        let dial = try #require(today.dial)
        #expect(dial.fastProgress == 1)
        #expect(dial.windowProgress == 30.0 / 480)
        #expect(state(at: at(10, 13, 30)).status == .window(until: at(10, 20)))
    }

    @Test("Terminé antes da una ventana sin Sigo ayunando")
    func endedEarly() throws {
        let today = state(at: at(10, 10, 30), records: [record(.endedEarly, actualEnd: at(10, 10))])
        #expect(today.status == .window(until: at(10, 20)))
        #expect(try #require(today.dial).fastProgress == 14.0 / 16)
    }

    @Test("Con Sigo ayunando, después de la meta cuentan las horas extra")
    func extraHours() throws {
        let open = [record(.active, continues: true)]
        let today = state(at: at(10, 13), records: open)
        #expect(today.status == .extraHours(goal: at(10, 12)))
        #expect(try #require(today.dial).extraMinutes == 60)
        // Marcado antes de llegar a la meta: sigue siendo un ayuno normal.
        #expect(state(at: at(10, 11), records: open).status == .fasting(goal: at(10, 12), isLastHour: true, continuesPastPlan: true))
    }

    @Test("El primer día cuenta hacia el primer ayuno")
    func firstFast() throws {
        let created = Fixture.schedule(at: 20, fasting: 16 * 60, createdAt: at(9, 21))
        let today = state(at: at(9, 21), schedules: [created])
        #expect(today.status == .firstFast(startsAt: at(10, 20)))
        #expect(today.occurrence?.start == at(10, 20))
        let dial = try #require(today.dial)
        #expect(dial.fastProgress == 0)
        #expect(dial.fastStartMinute == 1200)
    }

    @Test("Hoy no ayuno: descanso hasta el fin del plan y el siguiente ayuno")
    func restDay() {
        let today = state(at: at(9, 23), records: [record(.skipped)])
        #expect(today.status == .restDay(until: at(10, 12)))
        #expect(today.nextStart == at(10, 20))
        #expect(today.dial?.fastProgress == 0)
    }

    @Test("Después de Hoy no ayuno es una ventana normal, sin \"Ayunaste\" ni arco lleno")
    func afterRestDay() {
        let today = state(at: at(10, 12, 30), records: [record(.skipped)])
        #expect(today.status == .window(until: at(10, 20)))
        #expect(today.dial?.fastProgress == 0)
        #expect(today.dial?.extraMinutes == 0)
    }

    @Test("Sin horario activo no hay dial")
    func noSchedule() {
        let inactive = Fixture.schedule(at: 20, fasting: 16 * 60, isActive: false)
        let today = state(at: at(9, 22), schedules: [inactive])
        #expect(today.status == .noSchedule)
        #expect(today.dial == nil)
    }
}
