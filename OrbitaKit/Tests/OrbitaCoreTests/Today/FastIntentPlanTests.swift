import Foundation
import Testing
@testable import OrbitaCore

/// Horario diario de 20:00 a 12:00 (16 h), en Ciudad de México, como en
/// `FastAdjustmentTests`. Los intents usan la misma regla que la pestaña Ayuno.
@Suite("App Intents del ayuno")
struct FastIntentPlanTests {
    let sixteen = Fixture.schedule(at: 20, fasting: 16 * 60)
    var key: String { SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday) }
    var tuesdayKey: String { SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday.adding(days: 1)) }

    func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        Fixture.date(2026, 11, day, hour, minute)
    }

    func record(_ status: FastRecordStatus, slotKey: String? = nil, day: Int = 9, actualStart: Date? = nil, actualEnd: Date? = nil, continues: Bool = false) -> RecordSpec {
        RecordSpec(
            slotKey: slotKey ?? key,
            origin: .schedule(Fixture.scheduleID),
            plannedStart: at(day, 20),
            plannedEnd: at(day + 1, 12),
            actualStart: actualStart,
            actualEnd: actualEnd,
            status: status,
            continuesPastPlan: continues,
            timeZoneID: Fixture.mexico.identifier
        )
    }

    func resolve(_ action: FastIntentPlan.Action, at date: Date, records: [RecordSpec] = [], schedules: [ScheduleSpec]? = nil) -> FastIntentPlan.Outcome {
        let timeline = Fixture.timeline(schedules ?? [sixteen], records: records)
        return FastIntentPlan.resolve(action, timeline: timeline, now: date)
    }

    // MARK: - Terminar

    @Test("Terminar ayunando: endFast a esta hora con el crédito de la pestaña Ayuno")
    func endWhileFasting() {
        #expect(resolve(.endNow, at: at(10, 0)) == .endFast(slotKey: key, at: at(10, 0), credit: 0.25))
    }

    @Test("Terminar en horas extra: endFast con cuánto pasó de la meta")
    func endExtraHours() {
        let outcome = resolve(.endNow, at: at(10, 13), records: [record(.active, continues: true)])
        #expect(outcome == .endExtra(slotKey: key, at: at(10, 13), extra: 3600))
    }

    @Test("Terminar sin ayuno en curso: explica cuándo empieza el siguiente")
    func endWithoutFast() {
        // Martes 15:00: ventana hasta las 20:00.
        #expect(resolve(.endNow, at: at(10, 15)) == .notFasting(nextStart: at(10, 20)))
        // Día de descanso: el siguiente es el del martes.
        #expect(resolve(.endNow, at: at(9, 22), records: [record(.skipped)]) == .notFasting(nextStart: at(10, 20)))
    }

    @Test("Sin horario: lo dice, en los tres intents")
    func noSchedule() {
        for action in [FastIntentPlan.Action.endNow, .startedLate(at: nil), .skipToday] {
            #expect(resolve(action, at: at(10, 0), schedules: []) == .noSchedule)
        }
    }

    // MARK: - Empecé más tarde

    @Test("Empecé más tarde sin hora: ahora")
    func startedLateNow() {
        #expect(resolve(.startedLate(at: nil), at: at(9, 21)) == .startedLate(slotKey: key, at: at(9, 21)))
    }

    @Test("Empecé más tarde con hora: entre el inicio del plan y ahora")
    func startedLateAt() {
        #expect(resolve(.startedLate(at: at(9, 20, 30)), at: at(9, 23)) == .startedLate(slotKey: key, at: at(9, 20, 30)))
        // Antes del inicio del plan o en el futuro: explica el rango.
        let range = FastIntentPlan.Outcome.startOutOfRange(earliest: at(9, 20), latest: at(9, 23))
        #expect(resolve(.startedLate(at: at(9, 19)), at: at(9, 23)) == range)
        #expect(resolve(.startedLate(at: at(9, 23, 30)), at: at(9, 23)) == range)
    }

    @Test("Empecé más tarde antes de que empiece: no marca nada (como el aviso, D-072)")
    func startedLateTooEarly() {
        #expect(resolve(.startedLate(at: nil), at: at(10, 15)) == .notStartedYet(start: at(10, 20)))
    }

    @Test("Empecé más tarde después de la meta o en descanso: lo explica")
    func startedLateAfterwards() {
        #expect(resolve(.startedLate(at: nil), at: at(10, 13), records: [record(.active, continues: true)]) == .pastGoal)
        #expect(resolve(.startedLate(at: nil), at: at(9, 22), records: [record(.skipped)]) == .alreadyRestDay(until: at(10, 12)))
    }

    // MARK: - Hoy no ayuno

    @Test("Hoy no ayuno durante el ayuno: el que va")
    func skipOngoing() {
        #expect(resolve(.skipToday, at: at(10, 0)) == .skip(slotKey: key, isOngoing: true, start: at(9, 20)))
    }

    @Test("Hoy no ayuno antes de empezar: el que empieza hoy")
    func skipUpcoming() {
        #expect(resolve(.skipToday, at: at(10, 15)) == .skip(slotKey: tuesdayKey, isOngoing: false, start: at(10, 20)))
    }

    @Test("Hoy no ayuno con el día ya marcado: no cambia nada y lo dice")
    func skipAlreadyMarked() {
        // Antes de empezar, con el del martes ya marcado.
        let marked = [record(.skipped, slotKey: tuesdayKey, day: 10)]
        #expect(resolve(.skipToday, at: at(10, 15), records: marked) == .alreadyRestDay(until: at(11, 12)))
        // Durante el descanso.
        #expect(resolve(.skipToday, at: at(9, 22), records: [record(.skipped)]) == .alreadyRestDay(until: at(10, 12)))
    }

    @Test("Hoy no ayuno cuando ya no queda ayuno hoy: lo dice")
    func skipNothingLeft() {
        // Un ayuno de 1 h, de 20:00 a 21:00. A las 22:00 el siguiente es el de mañana.
        let short = Fixture.schedule(at: 20, fasting: 60)
        #expect(resolve(.skipToday, at: at(9, 22), schedules: [short]) == .nothingToSkip(nextStart: at(10, 20)))
    }

    @Test("Solo los ajustes cambian la base")
    func runsCommand() {
        #expect(FastIntentPlan.Outcome.skip(slotKey: key, isOngoing: true, start: at(9, 20)).runsCommand)
        #expect(!FastIntentPlan.Outcome.notFasting(nextStart: nil).runsCommand)
    }
}
