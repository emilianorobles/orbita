import Foundation
import Testing
@testable import OrbitaCore

@Suite("LocalDay")
struct LocalDayTests {
    @Test("El 9 de noviembre de 2026 es lunes")
    func weekday() {
        #expect(Fixture.monday.weekday == 2)
        #expect(LocalDay(year: 2026, month: 11, day: 15).weekday == 1)
    }

    @Test("El mismo instante es otro día según la zona")
    func dependsOnZone() {
        // 03:00 UTC del 10: en Ciudad de México son las 21:00 del 9; en Madrid, las 04:00 del 10.
        let instant = Fixture.date(2026, 11, 10, 3, in: Fixture.utc)
        #expect(LocalDay(instant, in: Fixture.mexico) == Fixture.monday)
        #expect(LocalDay(instant, in: Fixture.madrid) == LocalDay(year: 2026, month: 11, day: 10))
    }

    @Test("Sumar días cruza meses, años y cambios de horario")
    func adding() {
        #expect(LocalDay(year: 2026, month: 12, day: 31).adding(days: 1) == LocalDay(year: 2027, month: 1, day: 1))
        #expect(LocalDay(year: 2026, month: 3, day: 8).adding(days: -1) == LocalDay(year: 2026, month: 3, day: 7))
        #expect(LocalDay(year: 2026, month: 3, day: 1).days(to: LocalDay(year: 2026, month: 4, day: 1)) == 31)
    }

    @Test("Se escribe AAAA-MM-DD, como en las llaves")
    func description() {
        #expect(Fixture.monday.description == "2026-11-09")
        #expect(SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday) == "sched-00000000-0000-0000-0000-0000000000a1-2026-11-09")
    }

    @Test("Una hora que no existe se recorre lo que dura el salto")
    func springGap() {
        // Nueva York, 8 de marzo de 2026: de 02:00 se salta a 03:00.
        let day = LocalDay(year: 2026, month: 3, day: 8)
        let date = day.date(atMinute: 2 * 60 + 30, in: Fixture.calendar(Fixture.newYork))
        #expect(date == Fixture.date(2026, 3, 8, 3, 30, in: Fixture.newYork))
    }

    @Test("Una hora repetida usa la primera vez")
    func fallRepeat() {
        // Nueva York, 1 de noviembre de 2026: de 02:00 se regresa a 01:00.
        let day = LocalDay(year: 2026, month: 11, day: 1)
        let date = day.date(atMinute: 90, in: Fixture.calendar(Fixture.newYork))
        // La primera 01:30 todavía es horario de verano (UTC-4): 05:30 UTC.
        #expect(date == Fixture.date(2026, 11, 1, 5, 30, in: Fixture.utc))
    }

    @Test("Máscara de días de la semana")
    func weekdays() {
        #expect(Weekdays.weekdays.contains(weekday: 2))
        #expect(!Weekdays.weekdays.contains(weekday: 1))
        #expect(Weekdays.weekend.contains(weekday: 7))
        #expect(Weekdays.everyDay.rawValue == 0b111_1111)
    }

    @Test("La llave entera va y vuelve, se ordena y rechaza días que no existen")
    func key() {
        #expect(Fixture.monday.key == 20_261_109)
        #expect(LocalDay(key: 20_261_109) == Fixture.monday)
        #expect(LocalDay(year: 2026, month: 12, day: 31).key < LocalDay(year: 2027, month: 1, day: 1).key)
        #expect(LocalDay(key: 20_261_131) == nil)
        #expect(LocalDay(key: 20_270_229) == nil)
        #expect(LocalDay(key: 20_281_300) == nil)
        #expect(LocalDay(key: 20_280_229) == LocalDay(year: 2028, month: 2, day: 29))
    }
}
