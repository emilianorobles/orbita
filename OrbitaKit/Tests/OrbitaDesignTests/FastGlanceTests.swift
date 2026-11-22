import Foundation
import OrbitaCore
import SwiftUI
import Testing
@testable import OrbitaDesign

/// Lo que muestra el widget del ayuno en cada estado de Hoy (#23, D-075).
@Suite("Widgets · qué muestra cada estado")
struct FastGlanceTests {
    let zone = TimeZone(identifier: "America/Mexico_City")!
    let calendar: Calendar
    let schedule = ScheduleSpec(id: UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!, startMinuteOfDay: 20 * 60, fastingMinutes: 16 * 60)

    init() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        self.calendar = calendar
    }

    func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute))!
    }

    func glance(at date: Date, records: [RecordSpec] = [], schedules: [ScheduleSpec]? = nil) -> FastGlance {
        let timeline = FastingTimeline(schedules: schedules ?? [schedule], records: records, calendar: calendar)
        return FastGlance(state: TodayState.make(timeline: timeline, now: date), at: date)
    }

    /// El ayuno del lunes 9 a las 20:00 asentado como se pida.
    func record(_ status: FastRecordStatus, actualEnd: Date? = nil, continues: Bool = false) -> RecordSpec {
        RecordSpec(
            slotKey: SlotKey.schedule(schedule.id, day: LocalDay(year: 2026, month: 11, day: 9)),
            origin: .schedule(schedule.id),
            plannedStart: at(9, 20),
            plannedEnd: at(10, 12),
            actualEnd: actualEnd,
            status: status,
            continuesPastPlan: continues,
            timeZoneID: zone.identifier
        )
    }

    @Test("Ayunando: cuenta hacia la meta, el medidor va del inicio a la meta y el cielo avanza")
    func fasting() {
        let shown = glance(at: at(10, 4))
        #expect(shown.kind == .fasting)
        #expect(shown.timer == GlanceTimer(range: at(9, 20)..<at(10, 12), countsDown: true))
        #expect(shown.target == at(10, 12))
        #expect(shown.progress == at(9, 20)...at(10, 12))
        #expect(shown.progressFraction(at: at(10, 4)) == 0.5)
        #expect(shown.fastProgress == 0.5)
        #expect(shown.isFasting)
        #expect(shown.dial != nil)
    }

    @Test("Horas extra: cuenta hacia arriba desde el inicio, sin medidor")
    func extraHours() {
        let shown = glance(at: at(10, 13), records: [record(.active, continues: true)])
        #expect(shown.kind == .extraHours)
        #expect(shown.timer?.countsDown == false)
        #expect(shown.timer?.range.lowerBound == at(9, 20))
        #expect(shown.progress == nil)
        #expect(shown.plannedDuration == TimeInterval(16 * 3600))
    }

    @Test("Recién cumplido: las horas fijas y el medidor de la ventana")
    func goalReached() {
        let shown = glance(at: at(10, 12, 20))
        #expect(shown.kind == .goalReached)
        #expect(shown.timer == nil)
        #expect(shown.fixedDuration == TimeInterval(16 * 3600))
        #expect(shown.target == at(10, 20))
        #expect(shown.progress == at(10, 12)...at(10, 20))
        #expect(!shown.isFasting)
    }

    @Test("Ventana: cuenta hacia el siguiente ayuno")
    func window() {
        let shown = glance(at: at(10, 15))
        #expect(shown.kind == .window)
        #expect(shown.timer == GlanceTimer(range: at(10, 12)..<at(10, 20), countsDown: true))
        #expect(shown.progressFraction(at: at(10, 16)) == 0.5)
    }

    @Test("Hoy no ayuno: la hora del siguiente ayuno, sin cuenta")
    func restDay() {
        let shown = glance(at: at(9, 23), records: [record(.skipped)])
        #expect(shown.kind == .restDay)
        #expect(shown.timer == nil)
        #expect(shown.target == at(10, 20))
    }

    @Test("Sin horario activo: sin dial ni cuenta")
    func noSchedule() {
        var inactive = schedule
        inactive.isActive = false
        let shown = glance(at: at(10, 15), schedules: [inactive])
        #expect(shown.kind == .noSchedule)
        #expect(shown.dial == nil)
        #expect(shown.timer == nil)
    }

    @Test("Las horas fijas se escriben como reloj")
    func clock() {
        #expect(GlanceFormat.clock(16 * 3600) == "16:00")
        #expect(GlanceFormat.clock(17 * 3600 + 5 * 60 + 40) == "17:05")
        #expect(GlanceFormat.clock(-30) == "0:00")
    }
}

/// Los segundos en chico solo cuando la cuenta lleva horas (D-075).
@Suite("Widgets · segundos de la cuenta")
struct GlanceTimerStyleTests {
    let now = Date(timeIntervalSinceReferenceDate: 816_000_000)

    /// Qué partes de la cuenta llevan otra letra.
    func smallFields(_ remaining: TimeInterval) -> [String] {
        let style = GlanceTimerStyle(.countdown(from: now, to: now.addingTimeInterval(remaining), now: now), secondsSize: .footnote)
        let output = style.format(now)
        return output.runs.filter { $0.font != nil }.map { String(output[$0.range].characters) }
    }

    @Test("Con horas, los segundos y sus dos puntos van en chico")
    func withHours() {
        #expect(smallFields(13 * 3600 + 45 * 60 + 20).joined() == ":20")
    }

    @Test("Sin horas, todo del mismo tamaño")
    func withoutHours() {
        #expect(smallFields(45 * 60 + 20).isEmpty)
    }

    @Test("Cambia de cifra cuando el contador del sistema")
    func sameTicks() {
        let timer = GlanceTimer.countdown(from: now, to: now.addingTimeInterval(3_700), now: now)
        let style = GlanceTimerStyle(timer, secondsSize: .footnote)
        let base = SystemFormatStyle.Timer(countingDownIn: timer.range)
        #expect(style.discreteInput(after: now) == base.discreteInput(after: now))
    }
}
