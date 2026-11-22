import Foundation
import OrbitaCore
import Testing
@testable import OrbitaDesign

// Qué muestra la Live Activity antes y después del cambio (#24, D-076).
// Ayuno de 20:00 a 12:00 y siguiente ayuno a las 20:00, en UTC.

@Suite("Live Activity · qué muestra")
struct FastActivityGlanceTests {
    let base = Date(timeIntervalSinceReferenceDate: 0)
    func at(_ hours: Double) -> Date { base.addingTimeInterval(hours * 3600) }

    var windowOpens: LiveActivityCue {
        .init(kind: .fastEnds, date: at(16), fastStart: at(0), fastEnd: at(16), windowEnd: at(24))
    }

    var fastStarts: LiveActivityCue {
        .init(kind: .fastStarts, date: at(24), fastStart: at(24), fastEnd: at(40), windowStart: at(16))
    }

    @Test("Antes de abrir la ventana: ayunando, cuenta al cambio y llena el ayuno")
    func beforeWindow() throws {
        let glance = FastActivityGlance(cue: windowOpens, streak: nil, isStale: false, now: at(15.5))
        #expect(glance.phase == .fasting)
        #expect(glance.nextIsWindow)
        #expect(glance.target == at(16))
        #expect(glance.range == at(0)...at(16))
        let timer = try #require(glance.timer)
        #expect(timer.countsDown)
        #expect(timer.range.upperBound == at(16))
        #expect(timer.range.lowerBound <= at(15.5))
        #expect(!glance.hasHours(at: at(15.5)))
        #expect(glance.tint == .fastGlow)
    }

    @Test("Desactualizada: ventana abierta, cuenta al siguiente ayuno")
    func staleWindow() throws {
        let glance = FastActivityGlance(cue: windowOpens, streak: 13, isStale: true, now: at(16.1))
        #expect(glance.phase == .window)
        #expect(!glance.nextIsWindow)
        #expect(glance.target == at(24))
        #expect(glance.range == at(16)...at(24))
        #expect(glance.hasHours(at: at(16.1)))
        #expect(glance.tint == .window)
        // El dial ya no está en el ayuno.
        #expect(glance.dial(calendar: utc).fastProgress == 1)
    }

    @Test("Sin un cambio después, desactualizada no cuenta nada")
    func staleWithoutNext() {
        var cue = windowOpens
        cue.windowEnd = nil
        let glance = FastActivityGlance(cue: cue, streak: nil, isStale: true, now: at(16.1))
        #expect(glance.target == nil)
        #expect(glance.timer == nil)
        #expect(glance.range == nil)
    }

    @Test("Antes de empezar el ayuno: ventana, cuenta al inicio y llena la ventana")
    func beforeFast() {
        let glance = FastActivityGlance(cue: fastStarts, streak: nil, isStale: false, now: at(23.5))
        #expect(glance.phase == .window)
        #expect(glance.target == at(24))
        #expect(glance.range == at(16)...at(24))
        let stale = FastActivityGlance(cue: fastStarts, streak: nil, isStale: true, now: at(24))
        #expect(stale.phase == .fasting)
        #expect(stale.target == at(40))
    }

    @Test("Si el sistema la dibuja tarde, el dial no pasa del cambio antes de desactualizarse")
    func dialClamped() {
        let late = FastActivityGlance(cue: windowOpens, streak: nil, isStale: false, now: at(17))
        #expect(late.dial(calendar: utc).fastProgress == 1)
        #expect(late.dial(calendar: utc).windowProgress == 0)
    }

    var utc: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }
}
