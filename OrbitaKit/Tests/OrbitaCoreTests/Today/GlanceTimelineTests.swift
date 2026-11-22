import Foundation
import Testing
@testable import OrbitaCore

/// Las pantallas de los widgets (#23, D-075). La prueba que importa: entre
/// dos pantallas no cambia nada que se lea. Se revisa minuto a minuto que el
/// estado de la última pantalla sea el mismo que el de ese minuto.
@Suite("Widgets · pantallas del timeline")
struct GlanceTimelineTests {
    /// A las 20:07 y no en punto: así los cambios no caen en las pantallas
    /// de cada 10 minutos, y un cambio exacto que falte se nota.
    let sixteen = Fixture.schedule(at: 20, 7, fasting: 16 * 60)

    func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        Fixture.date(2026, 11, day, hour, minute)
    }

    /// El ayuno del lunes 9 a las 20:07 asentado como se pida.
    func record(_ status: FastRecordStatus, actualStart: Date? = nil, continues: Bool = false) -> RecordSpec {
        RecordSpec(
            slotKey: SlotKey.schedule(Fixture.scheduleID, day: Fixture.monday),
            origin: .schedule(Fixture.scheduleID),
            plannedStart: at(9, 20, 7),
            plannedEnd: at(10, 12, 7),
            actualStart: actualStart,
            status: status,
            continuesPastPlan: continues,
            timeZoneID: Fixture.mexico.identifier
        )
    }

    /// Lo que se lee en un widget: el estado sin "la última hora", que el
    /// widget no muestra.
    func readable(_ timeline: FastingTimeline, at date: Date) -> TodayState.Status {
        switch TodayState.make(timeline: timeline, now: date).status {
        case .fasting(let goal, _, let continues): .fasting(goal: goal, isLastHour: false, continuesPastPlan: continues)
        case let other: other
        }
    }

    /// Minuto a minuto durante todo el horizonte: la pantalla vigente dice
    /// lo mismo que el estado real.
    func expectNothingMissed(_ timeline: FastingTimeline, from now: Date, sourceLocation: SourceLocation = #_sourceLocation) {
        let dates = GlanceTimeline.dates(for: timeline, from: now)
        var index = 0
        var minute = now
        while minute < now.addingTimeInterval(GlanceTimeline.horizon) {
            while index + 1 < dates.count, dates[index + 1] <= minute { index += 1 }
            let shown = readable(timeline, at: dates[index])
            let real = readable(timeline, at: minute)
            #expect(shown == real, "a las \(minute) se muestra la pantalla de \(dates[index])", sourceLocation: sourceLocation)
            if shown != real { return }
            minute = minute.addingTimeInterval(60)
        }
    }

    @Test("La primera pantalla es ahora; van en orden, sin repetir y dentro del horizonte")
    func shape() {
        let now = at(9, 14, 37)
        let dates = GlanceTimeline.dates(for: Fixture.timeline([sixteen]), from: now)
        #expect(dates.first == now)
        #expect(dates == dates.sorted())
        #expect(Set(dates).count == dates.count)
        #expect(dates.allSatisfy { $0 < now.addingTimeInterval(GlanceTimeline.horizon) })
    }

    @Test("Cada 10 minutos de reloj, para que el dial avance igual en todos los widgets")
    func alignedTicks() {
        let dates = GlanceTimeline.dates(for: Fixture.timeline([sixteen]), from: at(9, 14, 37))
        #expect(dates[1] == at(9, 14, 40))
        #expect(dates[2] == at(9, 14, 50))
        // Están todas las de :00, :10, :20... del horizonte.
        let ticks = dates.filter { Int($0.timeIntervalSinceReferenceDate) % 600 == 0 }
        #expect(ticks.count == Int(GlanceTimeline.horizon / GlanceTimeline.step))
    }

    @Test("El inicio del ayuno es una pantalla exacta")
    func exactStart() {
        let dates = GlanceTimeline.dates(for: Fixture.timeline([sixteen]), from: at(9, 14, 37))
        #expect(dates.contains(at(9, 20, 7)))
    }

    @Test("Ventana a ayuno: nada se pierde")
    func windowToFast() {
        expectNothingMissed(Fixture.timeline([sixteen]), from: at(9, 14, 37))
    }

    @Test("Ayuno a meta cumplida y a ventana una hora después: nada se pierde")
    func fastToWindow() {
        let timeline = Fixture.timeline([sixteen], records: [record(.active)])
        let dates = GlanceTimeline.dates(for: timeline, from: at(10, 9, 3))
        #expect(dates.contains(at(10, 12, 7)))
        #expect(dates.contains(at(10, 13, 7)))
        expectNothingMissed(timeline, from: at(10, 9, 3))
    }

    @Test("Ya en \"Ayunaste\": cambia a ventana una hora después de cumplir")
    func goalReachedNow() {
        let timeline = Fixture.timeline([sixteen])
        #expect(GlanceTimeline.dates(for: timeline, from: at(10, 12, 25)).contains(at(10, 13, 7)))
        expectNothingMissed(timeline, from: at(10, 12, 25))
    }

    @Test("Con \"Sigo ayunando\" las horas extra empiezan justo en la meta")
    func continuesPastPlan() {
        let timeline = Fixture.timeline([sixteen], records: [record(.active, continues: true)])
        #expect(GlanceTimeline.dates(for: timeline, from: at(10, 9, 3)).contains(at(10, 12, 7)))
        expectNothingMissed(timeline, from: at(10, 9, 3))
    }

    @Test("Con \"Empecé más tarde\" el fin se corre y la pantalla también")
    func startedLate() {
        let timeline = Fixture.timeline([sixteen], records: [record(.active, actualStart: at(9, 21, 34))])
        #expect(GlanceTimeline.dates(for: timeline, from: at(10, 9, 3)).contains(at(10, 13, 34)))
        expectNothingMissed(timeline, from: at(10, 9, 3))
    }

    @Test("\"Hoy no ayuno\": nada se pierde al empezar y terminar el descanso")
    func restDay() {
        let timeline = Fixture.timeline([sixteen], records: [record(.skipped)])
        let dates = GlanceTimeline.dates(for: timeline, from: at(9, 15, 12))
        #expect(dates.contains(at(9, 20, 7)))
        #expect(dates.contains(at(10, 12, 7)) == false) // fuera del horizonte de 12 h
        #expect(GlanceTimeline.dates(for: timeline, from: at(10, 6)).contains(at(10, 12, 7)))
        expectNothingMissed(timeline, from: at(9, 15, 12))
        expectNothingMissed(timeline, from: at(10, 6, 0))
    }

    @Test("Sin horario: una sola pantalla de \"Sin horario\" más las del dial")
    func noSchedule() {
        let timeline = Fixture.timeline([])
        #expect(readable(timeline, at: at(9, 14)) == .noSchedule)
        expectNothingMissed(timeline, from: at(9, 14))
    }
}
