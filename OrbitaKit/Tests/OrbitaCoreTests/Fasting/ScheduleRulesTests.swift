import Foundation
import Testing
@testable import OrbitaCore

@Suite("Reglas entre horarios")
struct ScheduleRulesTests {
    let a = UUID(uuidString: "00000000-0000-0000-0000-00000000000A")!
    let b = UUID(uuidString: "00000000-0000-0000-0000-00000000000B")!

    /// Un horario que empieza a `hour` y dura `hours`.
    func schedule(_ id: UUID, start hour: Int, hours: Int, days: Weekdays, isActive: Bool = true) -> ScheduleSpec {
        ScheduleSpec(id: id, startMinuteOfDay: hour * 60, fastingMinutes: hours * 60, weekdays: days, isActive: isActive)
    }

    // MARK: - Conflictos

    @Test("Dos horarios con un día en común chocan en ese día")
    func sharedDay() {
        let weekdays = schedule(a, start: 20, hours: 16, days: .weekdays)
        let longWednesday = schedule(b, start: 18, hours: 20, days: [.wednesday])
        #expect(ScheduleRules.conflicts(of: longWednesday, with: [weekdays]) == [ScheduleConflict(scheduleID: a, days: [.wednesday])])
    }

    @Test("Entre semana y fin de semana no chocan")
    func disjointDays() {
        let weekdays = schedule(a, start: 20, hours: 16, days: .weekdays)
        let weekend = schedule(b, start: 22, hours: 14, days: .weekend)
        #expect(ScheduleRules.conflicts(of: weekend, with: [weekdays]).isEmpty)
    }

    @Test("Un horario no choca consigo mismo ni con uno apagado")
    func selfAndInactive() {
        let mine = schedule(a, start: 20, hours: 16, days: .everyDay)
        let off = schedule(b, start: 20, hours: 16, days: .everyDay, isActive: false)
        #expect(ScheduleRules.conflicts(of: mine, with: [mine, off]).isEmpty)
    }

    // MARK: - Recortes

    @Test("Un ayuno largo del viernes recorta el del sábado temprano")
    func spillIntoNextDay() {
        // Viernes 20:00 + 16 h termina el sábado a las 12:00; el del sábado empieza a las 10:00.
        let weekdays = schedule(a, start: 20, hours: 16, days: .weekdays)
        let weekend = schedule(b, start: 10, hours: 14, days: .weekend)
        #expect(ScheduleRules.overlaps(of: weekdays, with: [weekend]) == [
            ScheduleOverlap(scheduleID: b, weekday: 7, minutes: 120, trimsCandidate: false),
        ])
        // Visto desde el otro horario, el recortado es él.
        #expect(ScheduleRules.overlaps(of: weekend, with: [weekdays]) == [
            ScheduleOverlap(scheduleID: a, weekday: 7, minutes: 120, trimsCandidate: true),
        ])
    }

    @Test("Si el siguiente empieza cuando ya terminó el anterior, no hay recorte")
    func noSpill() {
        let weekdays = schedule(a, start: 20, hours: 16, days: .weekdays)
        let weekend = schedule(b, start: 12, hours: 14, days: .weekend)
        #expect(ScheduleRules.overlaps(of: weekdays, with: [weekend]).isEmpty)
    }

    @Test("El recorte del sábado al domingo y del domingo al lunes da la vuelta a la semana")
    func wrapsAroundWeek() {
        // Domingo 22:00 + 20 h termina el lunes a las 18:00; el del lunes empieza a las 12:00.
        let sunday = schedule(a, start: 22, hours: 20, days: [.sunday])
        let monday = schedule(b, start: 12, hours: 4, days: [.monday])
        #expect(ScheduleRules.overlaps(of: sunday, with: [monday]) == [
            ScheduleOverlap(scheduleID: b, weekday: 2, minutes: 240, trimsCandidate: false),
        ])
    }

    @Test("Los días de una máscara, contados como Calendar")
    func weekdayList() {
        #expect(Weekdays.weekend.days == [1, 7])
        #expect(Weekdays(weekday: 4) == .wednesday)
    }
}
