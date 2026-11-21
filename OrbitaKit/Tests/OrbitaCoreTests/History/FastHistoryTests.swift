import Foundation
@testable import OrbitaCore
import Testing

/// Horario de 20:00 a 12:00 (16 h) en Ciudad de México. Noviembre de 2026:
/// el lunes 2 empieza una semana y el domingo 8 la termina.
@Suite("Historial · ayunos y semanas")
struct FastHistoryTests {
    static let zone = Fixture.mexico.identifier

    /// El ayuno que empieza el `day` de noviembre a las 20:00.
    static func record(
        _ day: Int,
        status: FastRecordStatus = .completed,
        startHour: Int = 20,
        endAt end: (day: Int, hour: Int, minute: Int)? = nil,
        continues: Bool = false
    ) -> RecordSpec {
        RecordSpec(
            slotKey: "sched-a-2026-11-\(day)",
            origin: .schedule(Fixture.scheduleID),
            plannedStart: Fixture.date(2026, 11, day, 20),
            plannedEnd: Fixture.date(2026, 11, day + 1, 12),
            actualStart: startHour == 20 ? nil : Fixture.date(2026, 11, day, startHour),
            actualEnd: end.map { Fixture.date(2026, 11, $0.day, $0.hour, $0.minute) },
            status: status,
            continuesPastPlan: continues,
            timeZoneID: zone
        )
    }

    static func day(_ day: Int) -> LocalDay { LocalDay(year: 2026, month: 11, day: day) }

    @Test("Cada ayuno cuenta para el día en que termina y sale del más nuevo al más viejo")
    func pastFastsOrder() {
        let fasts = FastHistory.pastFasts([Self.record(3), Self.record(5), Self.record(4)])
        #expect(fasts.map(\.day) == [Self.day(6), Self.day(5), Self.day(4)])
        #expect(fasts.allSatisfy { $0.outcome == .completed && $0.duration == 16 * 3600 })
    }

    @Test("Lo que está en curso o abierto no es historia todavía")
    func activeIsNotHistory() {
        let fasts = FastHistory.pastFasts([
            Self.record(5, status: .active),
            Self.record(4, status: .active, continues: true),
            Self.record(3),
        ])
        #expect(fasts.map(\.id) == ["sched-a-2026-11-3"])
    }

    @Test("Cómo terminó: cumplido, horas extra, terminé antes y sin ayuno")
    func outcomes() throws {
        let fasts = FastHistory.pastFasts([
            Self.record(2),
            Self.record(3, endAt: (4, 13, 30), continues: true),
            Self.record(4, status: .endedEarly, endAt: (5, 10, 0)),
            Self.record(5, status: .skipped),
            // Empezó a las 21:00: cumple a las 13:00 (D-008).
            Self.record(6, startHour: 21),
        ])
        let byID = Dictionary(uniqueKeysWithValues: fasts.map { ($0.id, $0) })

        let extra = try #require(byID["sched-a-2026-11-3"])
        #expect(extra.outcome == .extra)
        #expect(extra.extra == 1.5 * 3600)

        let early = try #require(byID["sched-a-2026-11-4"])
        #expect(early.outcome == .endedEarly)
        #expect(early.completion == 14.0 / 16.0)
        #expect(early.extra == 0)

        let rest = try #require(byID["sched-a-2026-11-5"])
        #expect(rest.outcome == .notFasted)
        #expect(rest.duration == 0)
        #expect(rest.completion == nil)
        #expect(rest.day == Self.day(6))

        let late = try #require(byID["sched-a-2026-11-6"])
        #expect(late.outcome == .completed)
        #expect(late.occurrence.end == Fixture.date(2026, 11, 7, 13))
    }

    @Test("Las semanas empiezan en el primer día del calendario de la persona")
    func weeksFollowFirstWeekday() {
        // Terminan del martes 3 al lunes 9.
        let fasts = FastHistory.pastFasts((2...8).map { Self.record($0) })

        let monday = FastHistory.weeks(fasts, firstWeekday: 2)
        #expect(monday.map(\.start) == [Self.day(9), Self.day(2)])
        #expect(monday.map(\.end) == [Self.day(15), Self.day(8)])
        #expect(monday.map(\.fasts.count) == [1, 6])
        #expect(monday[1].fasts.first?.day == Self.day(8))

        let sunday = FastHistory.weeks(fasts, firstWeekday: 1)
        #expect(sunday.map(\.start) == [Self.day(8), Self.day(1)])
        #expect(sunday.map(\.fasts.count) == [2, 5])
    }

    @Test("Una semana cuenta sus ayunos sin los días sin ayuno")
    func weekCounts() throws {
        let fasts = FastHistory.pastFasts([
            Self.record(2),
            Self.record(3, status: .endedEarly, endAt: (4, 10, 0)),
            Self.record(4, status: .skipped),
            Self.record(5, endAt: (6, 14, 0), continues: true),
        ])
        let week = try #require(FastHistory.weeks(fasts, firstWeekday: 2).first)
        #expect(week.fastCount == 3)
        #expect(week.completedCount == 2)
    }

    @Test("El primer día de la semana de cualquier día")
    func weekStart() {
        #expect(FastHistory.weekStart(of: Self.day(8), firstWeekday: 2) == Self.day(2))
        #expect(FastHistory.weekStart(of: Self.day(9), firstWeekday: 2) == Self.day(9))
        #expect(FastHistory.weekStart(of: Self.day(8), firstWeekday: 1) == Self.day(8))
        #expect(FastHistory.weekStart(of: Self.day(7), firstWeekday: 1) == Self.day(1))
    }
}

@Suite("Historial · gráfica")
struct FastHistorySummaryTests {
    typealias T = FastHistoryTests

    @Test("Siete barras del más viejo al más nuevo, con hoy al final")
    func sevenDays() throws {
        let fasts = FastHistory.pastFasts([
            T.record(2),
            T.record(3, status: .endedEarly, endAt: (4, 9, 42)),
            T.record(4, endAt: (5, 14, 6), continues: true),
            T.record(6, status: .skipped),
        ])
        let summary = FastHistory.summary(fasts, days: 7, endingOn: T.day(9))
        #expect(summary.days.map(\.day) == (3...9).map(T.day))
        #expect(summary.days.map(\.outcome) == [.completed, .endedEarly, .extra, nil, .notFasted, nil, nil])
        #expect(summary.days[0].hours == 16)
        #expect(summary.days[0].goalHours == 16)
        #expect(abs(summary.days[1].hours - 13.7) < 0.001)
        #expect(abs(summary.days[2].hours - 18.1) < 0.001)
        #expect(summary.days[4].hours == 0)
        #expect(summary.days[4].goalHours == 0)

        #expect(summary.fastCount == 3)
        #expect(summary.completedCount == 2)
        #expect(abs(summary.totalHours - 47.8) < 0.001)
        #expect(abs(try #require(summary.averageHours) - 47.8 / 3) < 0.001)
        #expect(summary.goalHours == 16)
        #expect(!summary.isEmpty)
    }

    @Test("Lo que terminó antes del periodo no entra")
    func outsidePeriod() {
        let fasts = FastHistory.pastFasts([T.record(2), T.record(20)])
        let summary = FastHistory.summary(fasts, days: 7, endingOn: T.day(15))
        #expect(summary.isEmpty)
        #expect(summary.averageHours == nil)
        #expect(summary.goalHours == nil)
        #expect(summary.days.count == 7)
        #expect(summary.days.allSatisfy { $0.outcome == nil })
    }

    @Test("Treinta días cruzan de mes")
    func thirtyDays() {
        let fasts = FastHistory.pastFasts([T.record(2), T.record(29)])
        let summary = FastHistory.summary(fasts, days: 30, endingOn: T.day(30))
        #expect(summary.days.count == 30)
        #expect(summary.days.first?.day == LocalDay(year: 2026, month: 11, day: 1))
        #expect(summary.days.last?.day == T.day(30))
        #expect(summary.fastCount == 2)

        // Del 4 de noviembre al 3 de diciembre: el que terminó el 3 ya no entra.
        let december = FastHistory.summary(fasts, days: 30, endingOn: LocalDay(year: 2026, month: 12, day: 3))
        #expect(december.days.first?.day == T.day(4))
        #expect(december.fastCount == 1)
    }

    @Test("Si un día tuvo dos ayunos, la barra suma las horas y muestra el que menos cumplió")
    func twoFastsOneDay() throws {
        let morning = RecordSpec(
            slotKey: "oneoff-b",
            origin: .oneOff(Fixture.oneOffID),
            plannedStart: Fixture.date(2026, 11, 4, 13),
            plannedEnd: Fixture.date(2026, 11, 4, 17),
            actualEnd: Fixture.date(2026, 11, 4, 16),
            status: .endedEarly,
            timeZoneID: T.zone
        )
        let fasts = FastHistory.pastFasts([T.record(3), morning])
        let summary = FastHistory.summary(fasts, days: 1, endingOn: T.day(4))
        let day = try #require(summary.days.first)
        #expect(day.hours == 19)
        #expect(day.goalHours == 20)
        #expect(day.outcome == .endedEarly)
        // La meta de la línea es la del ayuno más reciente.
        #expect(summary.goalHours == 4)
    }
}

@Suite("Historial · corregir un ayuno pasado")
struct PastFastEditTests {
    typealias T = FastHistoryTests
    static let now = Fixture.date(2026, 11, 9, 9)

    @Test("Los límites van del inicio del plan a su fin, y el fin hasta el siguiente ayuno")
    func limits() throws {
        let limits = try #require(PastFastEdit.limits(for: T.record(5), nextStart: Fixture.date(2026, 11, 6, 20), now: Self.now))
        #expect(limits.start == Fixture.date(2026, 11, 5, 20)...Fixture.date(2026, 11, 6, 11, 59))
        #expect(limits.latestEnd == Fixture.date(2026, 11, 6, 20))
        #expect(limits.end(forStart: Fixture.date(2026, 11, 5, 21)) == Fixture.date(2026, 11, 5, 21, 1)...Fixture.date(2026, 11, 6, 20))
        #expect(limits.naturalEnd(forStart: Fixture.date(2026, 11, 5, 21)) == Fixture.date(2026, 11, 6, 13))
    }

    @Test("Sin ayuno siguiente, el fin llega hasta ahora")
    func limitsUntilNow() throws {
        let limits = try #require(PastFastEdit.limits(for: T.record(8), nextStart: nil, now: Self.now))
        #expect(limits.latestEnd == Self.now)
        #expect(limits.start.upperBound == Fixture.date(2026, 11, 9, 8, 59))
    }

    @Test("Solo se corrige un ayuno terminado")
    func onlyEnded() {
        #expect(PastFastEdit.limits(for: T.record(5, status: .active), nextStart: nil, now: Self.now) == nil)
        #expect(PastFastEdit.limits(for: T.record(5, status: .skipped), nextStart: nil, now: Self.now) == nil)
        #expect(throws: PastFastEdit.Rejection.notEditable) {
            try PastFastEdit.apply(start: Fixture.date(2026, 11, 5, 20), end: Fixture.date(2026, 11, 6, 12), to: T.record(5, status: .skipped), nextStart: nil, now: Self.now)
        }
    }

    @Test("Un fin antes del natural es terminé antes; en el natural, cumplido")
    func endedEarlyAndBack() throws {
        let early = try PastFastEdit.apply(
            start: Fixture.date(2026, 11, 5, 20), end: Fixture.date(2026, 11, 6, 10),
            to: T.record(5), nextStart: nil, now: Self.now
        )
        #expect(early.status == .endedEarly)
        #expect(early.actualEnd == Fixture.date(2026, 11, 6, 10))
        #expect(early.actualStart == nil)

        // Volver al fin natural deshace "Terminé antes".
        let back = try PastFastEdit.apply(
            start: Fixture.date(2026, 11, 5, 20), end: Fixture.date(2026, 11, 6, 12),
            to: early, nextStart: nil, now: Self.now
        )
        #expect(back.status == .completed)
        #expect(back.actualEnd == nil)
        #expect(back.continuesPastPlan == false)
    }

    @Test("Empezar más tarde corre el fin natural (D-008)")
    func laterStart() throws {
        let edited = try PastFastEdit.apply(
            start: Fixture.date(2026, 11, 5, 21), end: Fixture.date(2026, 11, 6, 13),
            to: T.record(5, status: .endedEarly, endAt: (6, 10, 0)), nextStart: nil, now: Self.now
        )
        #expect(edited.actualStart == Fixture.date(2026, 11, 5, 21))
        #expect(edited.status == .completed)
        #expect(edited.actualEnd == nil)
        #expect(edited.occurrence.end == Fixture.date(2026, 11, 6, 13))
    }

    @Test("Un fin a menos de un minuto del natural cuenta como cumplido")
    func tolerance() throws {
        let edited = try PastFastEdit.apply(
            start: Fixture.date(2026, 11, 5, 20), end: Fixture.date(2026, 11, 6, 12).addingTimeInterval(-30),
            to: T.record(5), nextStart: nil, now: Self.now
        )
        #expect(edited.status == .completed)
        #expect(edited.actualEnd == nil)
    }

    @Test("Un fin después del natural guarda horas extra (D-041)")
    func extraHours() throws {
        let edited = try PastFastEdit.apply(
            start: Fixture.date(2026, 11, 5, 20), end: Fixture.date(2026, 11, 6, 14),
            to: T.record(5), nextStart: Fixture.date(2026, 11, 6, 20), now: Self.now
        )
        #expect(edited.status == .completed)
        #expect(edited.continuesPastPlan)
        #expect(edited.actualEnd == Fixture.date(2026, 11, 6, 14))
        #expect(PastFast(record: edited)?.outcome == .extra)

        // Quitar las horas extra lo deja cumplido y cerrado.
        let back = try PastFastEdit.apply(
            start: Fixture.date(2026, 11, 5, 20), end: Fixture.date(2026, 11, 6, 12),
            to: edited, nextStart: nil, now: Self.now
        )
        #expect(back.continuesPastPlan == false)
        #expect(back.actualEnd == nil)
    }

    @Test("Rechaza horas fuera de los límites")
    func rejections() {
        let record = T.record(5)
        let next = Fixture.date(2026, 11, 6, 20)
        #expect(throws: PastFastEdit.Rejection.invalidStart) {
            try PastFastEdit.apply(start: Fixture.date(2026, 11, 5, 19), end: Fixture.date(2026, 11, 6, 12), to: record, nextStart: next, now: Self.now)
        }
        #expect(throws: PastFastEdit.Rejection.invalidStart) {
            try PastFastEdit.apply(start: Fixture.date(2026, 11, 6, 12), end: Fixture.date(2026, 11, 6, 13), to: record, nextStart: next, now: Self.now)
        }
        #expect(throws: PastFastEdit.Rejection.invalidEnd) {
            try PastFastEdit.apply(start: Fixture.date(2026, 11, 5, 21), end: Fixture.date(2026, 11, 5, 21), to: record, nextStart: next, now: Self.now)
        }
        #expect(throws: PastFastEdit.Rejection.invalidEnd) {
            try PastFastEdit.apply(start: Fixture.date(2026, 11, 5, 20), end: Fixture.date(2026, 11, 6, 21), to: record, nextStart: next, now: Self.now)
        }
        #expect(throws: PastFastEdit.Rejection.invalidEnd) {
            try PastFastEdit.apply(start: Fixture.date(2026, 11, 8, 20), end: Fixture.date(2026, 11, 9, 10), to: T.record(8), nextStart: nil, now: Self.now)
        }
    }

    @Test("No ayuné y sí ayuné")
    func notFastedAndBack() throws {
        let rest = try #require(PastFastEdit.notFasted(T.record(5, status: .endedEarly, startHour: 21, endAt: (6, 9, 0))))
        #expect(rest.status == .skipped)
        #expect(rest.actualStart == nil)
        #expect(rest.actualEnd == nil)
        #expect(rest.occurrence.creditDay == nil)
        #expect(PastFastEdit.notFasted(rest) == nil)
        #expect(PastFastEdit.notFasted(T.record(5, status: .active)) == nil)

        let back = try #require(PastFastEdit.fasted(rest, now: Self.now))
        #expect(back.status == .completed)
        #expect(back.occurrence.end == Fixture.date(2026, 11, 6, 12))
        #expect(PastFastEdit.fasted(back, now: Self.now) == nil)
        // Un día sin ayuno de hoy se deshace en Ayuno, no aquí.
        #expect(PastFastEdit.fasted(T.record(8, status: .skipped), now: Self.now) == nil)
    }
}
