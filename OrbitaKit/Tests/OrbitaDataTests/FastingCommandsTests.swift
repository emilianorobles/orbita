import Foundation
import OrbitaCore
@testable import OrbitaData
import SwiftData
import Testing

/// Horario de todas las pruebas: diario, de 20:00 a 12:00 (16 h), creado el
/// sábado 7 de noviembre de 2026 a medianoche en Ciudad de México.
@Suite("Comandos del ayuno")
struct FastingCommandsTests {
    let container: ModelContainer
    let commands: FastingCommands

    init() throws {
        container = try OrbitaStore.inMemory()
        let context = ModelContext(container)
        context.insert(FastingSchedule(
            id: Fixture.scheduleID,
            name: "Diario",
            startMinuteOfDay: 20 * 60,
            fastingMinutes: 16 * 60,
            createdAt: Fixture.date(2026, 11, 7, 0)
        ))
        try context.save()
        commands = FastingCommands(modelContainer: container)
    }

    // MARK: - Ayudas

    /// Un instante en Ciudad de México (o en `zone`), con esa zona.
    func at(_ day: Int, _ hour: Int, _ minute: Int = 0, in zone: TimeZone = Fixture.mexico) -> Moment {
        Moment(date: Fixture.date(2026, 11, day, hour, minute, in: zone), timeZone: zone)
    }

    /// La llave del ayuno que empieza el `day` de noviembre.
    func slot(_ day: Int) -> String {
        SlotKey.schedule(Fixture.scheduleID, day: LocalDay(year: 2026, month: 11, day: day))
    }

    func records() throws -> [FastRecord] {
        try ModelContext(container).fetch(FetchDescriptor<FastRecord>(sortBy: [SortDescriptor(\.plannedStart)]))
    }

    func record(_ day: Int) throws -> FastRecord {
        try #require(try records().first { $0.slotKey == slot(day) })
    }

    func phase(at moment: Moment) async throws -> Phase {
        try await commands.timeline(around: moment).phase(at: moment.date)
    }

    // MARK: - Asentar

    @Test("Asentar guarda los ayunos que terminaron y repetirlo no duplica")
    func settleIsIdempotent() async throws {
        // Miércoles 11 a las 13:00: terminaron los del 7, 8, 9 y 10.
        let report = try await commands.settle(now: at(11, 13))
        #expect(report.completed == 4)
        #expect(report.pinned == 0)
        #expect(try records().map(\.status) == [.completed, .completed, .completed, .completed])
        #expect(try record(10).creditDay == LocalDay(year: 2026, month: 11, day: 11))

        let again = try await commands.settle(now: at(11, 13))
        #expect(again.isEmpty)
        #expect(try records().count == 4)
    }

    @Test("Un horario nuevo no inventa ayunos de antes de crearlo")
    func noInventedPast() async throws {
        let report = try await commands.settle(now: at(7, 19))
        #expect(report.isEmpty)
        #expect(try records().isEmpty)
    }

    @Test("El ayuno en curso se fija y se completa al pasar su fin")
    func pinsCurrent() async throws {
        try await commands.settle(now: at(9, 13))
        let report = try await commands.settle(now: at(9, 22))
        #expect(report.pinned == 1)
        #expect(try record(9).status == .active)
        #expect(try record(9).creditDay == LocalDay(year: 2026, month: 11, day: 10))

        let next = try await commands.settle(now: at(10, 13))
        #expect(next.completed == 1)
        #expect(try record(9).status == .completed)
    }

    @Test("Un viaje no mueve el fin del ayuno que ya empezó (D-059)")
    func travelKeepsEnd() async throws {
        // La app te ve en Ciudad de México antes del ayuno...
        try await commands.settle(now: at(9, 19))
        // ...y la siguiente vez ya estás en Madrid: 10:00 del 10 allá son las 03:00 en México.
        let madrid = at(10, 10, in: Fixture.madrid)
        let report = try await commands.settle(now: madrid)
        #expect(report.pinnedInPreviousZone == 1)
        #expect(report.pinned == 1)

        let pinned = try record(9)
        #expect(pinned.timeZoneID == "America/Mexico_City")
        #expect(pinned.plannedEnd == Fixture.date(2026, 11, 10, 12))

        // El fin sigue siendo las 12:00 de México (19:00 en Madrid), no las 12:00 de Madrid.
        let phase = try await phase(at: madrid)
        #expect(phase.fastingOccurrence?.end == Fixture.date(2026, 11, 10, 19, in: Fixture.madrid))
    }

    @Test("Sin viaje, asentar con la misma zona no fija nada con otra")
    func sameZoneNoPreviousPass() async throws {
        try await commands.settle(now: at(9, 19))
        let report = try await commands.settle(now: at(9, 21))
        #expect(report.pinned == 1)
        #expect(report.pinnedInPreviousZone == 0)
    }

    // MARK: - Empecé más tarde

    @Test("Empecé más tarde corre el fin y repetirlo no cambia nada (D-008)")
    func startedLate() async throws {
        let now = at(9, 22)
        #expect(try await commands.startedLate(slotKey: slot(9), at: Fixture.date(2026, 11, 9, 21), now: now) == .applied)
        #expect(try record(9).actualStart == Fixture.date(2026, 11, 9, 21))
        #expect(try await phase(at: now).fastingOccurrence?.end == Fixture.date(2026, 11, 10, 13))

        #expect(try await commands.startedLate(slotKey: slot(9), at: Fixture.date(2026, 11, 9, 21), now: now) == .unchanged)
        // Al asentar primero, también quedaron completos los del 7 y el 8.
        #expect(try records().filter { $0.slotKey == slot(9) }.count == 1)
        #expect(try records().count == 3)
    }

    @Test("Empecé más tarde rechaza horas imposibles")
    func startedLateInvalid() async throws {
        let now = at(9, 22)
        await #expect(throws: FastCommandError.invalidTime) {
            try await commands.startedLate(slotKey: slot(9), at: Fixture.date(2026, 11, 9, 23), now: now)
        }
        await #expect(throws: FastCommandError.invalidTime) {
            try await commands.startedLate(slotKey: slot(9), at: Fixture.date(2026, 11, 9, 19), now: now)
        }
        await #expect(throws: FastCommandError.occurrenceNotFound) {
            try await commands.startedLate(slotKey: "sched-otro-2026-11-09", at: Fixture.date(2026, 11, 9, 21), now: now)
        }
    }

    // MARK: - Terminé antes

    @Test("Terminé antes deja crédito proporcional y su día (D-007)")
    func endedEarly() async throws {
        let now = at(10, 10)
        #expect(try await commands.endFast(slotKey: slot(9), at: now.date, now: now) == .applied)
        let ended = try record(9)
        #expect(ended.status == .endedEarly)
        #expect(ended.creditDay == LocalDay(year: 2026, month: 11, day: 10))
        #expect(ended.spec.occurrence.completion == 14.0 / 16.0)

        #expect(try await commands.endFast(slotKey: slot(9), at: now.date, now: now) == .unchanged)
        await #expect(throws: FastCommandError.invalidTime) {
            try await commands.endFast(slotKey: slot(9), at: Fixture.date(2026, 11, 10, 11), now: now)
        }
    }

    @Test("Terminé antes, dicho después del fin, corrige el registro")
    func endedEarlyAfterTheFact() async throws {
        let now = at(10, 13)
        #expect(try await commands.endFast(slotKey: slot(9), at: Fixture.date(2026, 11, 10, 11), now: now) == .applied)
        #expect(try record(9).status == .endedEarly)
        await #expect(throws: FastCommandError.alreadyEnded) {
            try await commands.endFast(slotKey: slot(9), at: Fixture.date(2026, 11, 10, 12, 30), now: now)
        }
    }

    // MARK: - Hoy no ayuno

    @Test("Hoy no ayuno da día de descanso y se puede deshacer")
    func skipAndUndo() async throws {
        let now = at(9, 18)
        #expect(try await commands.skip(slotKey: slot(9), now: now) == .applied)
        #expect(try await commands.skip(slotKey: slot(9), now: now) == .unchanged)
        #expect(try record(9).creditDay == nil)
        guard case .restDay = try await phase(at: at(9, 22)) else {
            Issue.record("Debía ser día de descanso")
            return
        }

        #expect(try await commands.unskip(slotKey: slot(9), now: now) == .applied)
        #expect(try !records().contains { $0.slotKey == slot(9) })
        #expect(try await phase(at: at(9, 22)).fastingOccurrence != nil)
    }

    @Test("Hoy no ayuno no aplica a un ayuno que ya terminó")
    func skipAfterEnd() async throws {
        await #expect(throws: FastCommandError.alreadyEnded) {
            try await commands.skip(slotKey: slot(9), now: at(10, 13))
        }
        try await commands.skip(slotKey: slot(10), now: at(10, 18))
        await #expect(throws: FastCommandError.alreadyEnded) {
            try await commands.unskip(slotKey: slot(10), now: at(11, 13))
        }
    }

    // MARK: - Sigo ayunando

    @Test("Sigo ayunando deja el ayuno abierto hasta que lo terminas (D-041)")
    func continuesPastPlan() async throws {
        #expect(try await commands.continuePastPlan(slotKey: slot(9), now: at(10, 11)) == .applied)
        #expect(try await commands.continuePastPlan(slotKey: slot(9), now: at(10, 11)) == .unchanged)

        // Pasado el fin del plan, asentar no lo cierra.
        let report = try await commands.settle(now: at(10, 15))
        #expect(report.completed == 0)
        #expect(try record(9).status == .active)
        #expect(try await phase(at: at(10, 15)).fastingOccurrence?.isOpenEnded == true)

        #expect(try await commands.endFast(slotKey: slot(9), at: Fixture.date(2026, 11, 10, 15), now: at(10, 15)) == .applied)
        let ended = try record(9)
        #expect(ended.status == .completed)
        #expect(ended.spec.occurrence.completion == 19.0 / 16.0)
    }

    // MARK: - Comandos repetidos

    @Test("El mismo comando que llega dos veces se aplica una")
    func commandIDOnce() async throws {
        let id = UUID()
        let now = at(10, 10)
        #expect(try await commands.endFast(slotKey: slot(9), at: now.date, now: now, commandID: id) == .applied)
        #expect(try await commands.endFast(slotKey: slot(9), at: Fixture.date(2026, 11, 10, 9), now: now, commandID: id) == .alreadyApplied)
        #expect(try record(9).actualEnd == now.date)
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<ProcessedCommand>()) == 1)
    }

    @Test("Un comando rechazado no guarda nada")
    func failedCommandSavesNothing() async throws {
        await #expect(throws: FastCommandError.invalidTime) {
            try await commands.startedLate(slotKey: slot(9), at: Fixture.date(2026, 11, 9, 23), now: at(9, 22), commandID: UUID())
        }
        #expect(try records().isEmpty)
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<ProcessedCommand>()) == 0)
    }
}

extension Phase {
    /// La ocurrencia si estás ayunando.
    var fastingOccurrence: FastOccurrence? {
        switch self {
        case .fasting(let occurrence), .fastingExtended(let occurrence): occurrence
        default: nil
        }
    }
}
