import Foundation
import Testing
@testable import OrbitaCore

/// Horario diario de 20:00 a 12:00 (16 h), en Ciudad de México.
@Suite("Ajustes del día y hitos")
struct FastAdjustmentTests {
    let sixteen = Fixture.schedule(at: 20, fasting: 16 * 60)
    var key: String { SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday) }

    func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        Fixture.date(2026, 11, day, hour, minute)
    }

    /// El registro del ayuno que empieza el lunes 9 a las 20:00.
    func record(_ status: FastRecordStatus, actualStart: Date? = nil, actualEnd: Date? = nil, continues: Bool = false) -> RecordSpec {
        RecordSpec(
            slotKey: key,
            origin: .schedule(Fixture.scheduleID),
            plannedStart: at(9, 20),
            plannedEnd: at(10, 12),
            actualStart: actualStart,
            actualEnd: actualEnd,
            status: status,
            continuesPastPlan: continues,
            timeZoneID: Fixture.mexico.identifier
        )
    }

    func adjustments(at date: Date, records: [RecordSpec] = []) -> [FastAdjustment] {
        let timeline = Fixture.timeline([sixteen], records: records)
        return FastAdjustment.available(for: TodayState.make(timeline: timeline, now: date), timeline: timeline, now: date)
    }

    @Test("Ayunando: empecé más tarde, terminar ahora con su crédito y hoy no ayuno")
    func fasting() {
        // Lunes 9 a las 24:00: 4 de 16 h.
        #expect(adjustments(at: at(10, 0)) == [
            .startedLate(slotKey: key, earliest: at(9, 20), current: at(9, 20)),
            .endNow(slotKey: key, credit: 0.25),
            .skip(slotKey: key),
        ])
    }

    @Test("El id de Terminar ahora no cambia aunque avance el crédito")
    func stableID() {
        #expect(adjustments(at: at(10, 0))[1].id == adjustments(at: at(10, 0, 1))[1].id)
        #expect(adjustments(at: at(10, 0))[1] != adjustments(at: at(10, 1))[1])
    }

    @Test("Si ya empezaste más tarde, el crédito cuenta desde el inicio real")
    func startedLate() {
        let late = [record(.active, actualStart: at(9, 22))]
        #expect(adjustments(at: at(10, 2), records: late) == [
            .startedLate(slotKey: key, earliest: at(9, 20), current: at(9, 22)),
            .endNow(slotKey: key, credit: 0.25),
            .skip(slotKey: key),
        ])
    }

    @Test("En horas extra solo queda terminar")
    func extraHours() {
        #expect(adjustments(at: at(10, 13), records: [record(.active, continues: true)]) == [.endExtra(slotKey: key)])
    }

    @Test("Después de cumplir: sigo ayunando; por la tarde, también hoy no ayuno del siguiente")
    func afterGoal() {
        let tuesday = SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday.adding(days: 1))
        #expect(adjustments(at: at(10, 12, 30), records: [record(.completed)]) == [
            .continuePastPlan(slotKey: key),
            .skip(slotKey: tuesday),
        ])
    }

    @Test("Si terminaste antes no se ofrece seguir ayunando")
    func afterEndingEarly() {
        let tuesday = SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday.adding(days: 1))
        #expect(adjustments(at: at(10, 11), records: [record(.endedEarly, actualEnd: at(10, 10))]) == [.skip(slotKey: tuesday)])
    }

    @Test("Hoy no ayuno se puede deshacer antes de empezar y durante el descanso")
    func undoSkip() {
        let skipped = [record(.skipped)]
        // A las 15:00 sigue la ventana del ayuno del domingo: también ofrece seguirlo.
        #expect(adjustments(at: at(9, 15), records: skipped).last == .unskip(slotKey: key))
        #expect(adjustments(at: at(9, 22), records: skipped) == [.unskip(slotKey: key)])
    }

    @Test("El ayuno de mañana todavía no se puede saltar")
    func tomorrowIsNotToday() {
        // Un ayuno de 1 h, de 20:00 a 21:00. A las 22:00 el siguiente es el de mañana.
        let short = Fixture.schedule(at: 20, fasting: 60)
        let timeline = Fixture.timeline([short])
        let now = at(9, 22)
        let offered = FastAdjustment.available(for: TodayState.make(timeline: timeline, now: now), timeline: timeline, now: now)
        #expect(offered == [.continuePastPlan(slotKey: key)])
    }

    @Test("Hitos: los fijos antes de la meta y la meta al final")
    func milestones() {
        let sixteenHours = BodyTimeline.milestones(planned: 16 * 3600, elapsed: 9 * 3600)
        #expect(sixteenHours.map(\.kind) == [.start, .digestion, .reserves, .fat, .goal])
        #expect(sixteenHours.map(\.isReached) == [true, true, true, false, false])
        #expect(sixteenHours.map(\.offset) == [0, 4, 8, 12, 16].map { $0 * 3600 })

        // Un ayuno de 8 h: la meta reemplaza al hito de las 8 h.
        let eight = BodyTimeline.milestones(planned: 8 * 3600, elapsed: 8 * 3600)
        #expect(eight.map(\.kind) == [.start, .digestion, .goal])
        #expect(eight.map(\.isReached) == [true, true, true])
    }
}
