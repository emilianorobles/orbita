#if DEBUG
import Foundation
@testable import OrbitaCore
import Testing

/// Las recetas de la pestaña Pruebas (#93, D-079). Qué fase dan ya
/// guardadas se prueba en `OrbitaDataTests`, con los comandos de verdad.
@Suite("Estados de prueba · recetas")
struct TestScenarioTests {
    let id = Fixture.scheduleID
    /// Lunes 9 de noviembre de 2026, 15:00:30.
    let now = Fixture.date(2026, 11, 9, 15).addingTimeInterval(30)

    private func steps(_ scenario: TestScenario, at date: Date? = nil) -> [TestScenario.Step] {
        scenario.steps(now: date ?? now, calendar: Fixture.calendar(Fixture.mexico), scheduleID: id)
    }

    private func startMinute(_ scenario: TestScenario, at date: Date? = nil) -> Int? {
        guard case .createSchedule(_, let selection, _, _)? = steps(scenario, at: date).first?.action else { return nil }
        #expect(selection.durationMinutes == 16 * 60)
        return selection.startMinute
    }

    /// Hora de inicio de cada estado a las 15:00:30.
    static let expectedStarts: [TestScenario: String] = [
        .fastSoon: "15:03", .justStarted: "14:58", .fasting: "07:00", .milestoneSoon: "03:03",
        .lastHour: "23:25", .windowSoon: "23:03", .goal: "22:50", .extra: "21:20",
        .rest: "13:00", .window: "19:00", .monthAway: "19:00", .twoSchedules: "19:00", .first: "21:00",
        .lastCallAlert: "15:33", .windowSoonAlert: "23:33",
    ]

    @Test("A las 15:00:30 cada estado pone el inicio donde toca", arguments: TestScenario.allCases)
    func startMinutes(scenario: TestScenario) {
        let start = startMinute(scenario).map { String(format: "%02d:%02d", $0 / 60, $0 % 60) }
        #expect(start == Self.expectedStarts[scenario])
    }

    @Test("Cerca de medianoche el inicio pasa al otro día sin salirse del reloj")
    func midnight() {
        // 23:59:30: "empieza en 2 min" es a las 0:02 del 10.
        let late = Fixture.date(2026, 11, 9, 23, 59).addingTimeInterval(30)
        #expect(startMinute(.fastSoon, at: late) == 2)
        // 0:01: "hace 2 min" es a las 23:59 del 8.
        #expect(startMinute(.justStarted, at: Fixture.date(2026, 11, 9, 0, 1)) == 23 * 60 + 59)
    }

    @Test("Los pasos van en orden y ninguno queda en el futuro", arguments: TestScenario.allCases)
    func ordered(scenario: TestScenario) {
        for hour in 0..<24 {
            let date = Fixture.date(2026, 11, 9, hour, 41)
            let dates = steps(scenario, at: date).map(\.date)
            #expect(dates == dates.sorted())
            #expect(dates.allSatisfy { $0 <= date })
        }
    }

    @Test("Sin horario no arma nada")
    func empty() {
        #expect(steps(.none).isEmpty)
    }

    @Test("Repetir la receta con otro id cambia todas las llaves")
    func freshKeys() {
        let calendar = Fixture.calendar(Fixture.mexico)
        let first = TestScenario.extra.steps(now: now, calendar: calendar, scheduleID: id)
        let second = TestScenario.extra.steps(now: now, calendar: calendar, scheduleID: Fixture.secondScheduleID)
        #expect(first.map(\.date) == second.map(\.date))
        #expect(zip(first, second).allSatisfy { $0.action != $1.action })
    }
}
#endif
