import Foundation
import OrbitaCore
@testable import OrbitaData
import SwiftData
import Testing

/// Mismo horario que los comandos del ayuno: diario de 20:00 a 12:00 (16 h),
/// creado el sábado 7 de noviembre de 2026 en Ciudad de México.
@Suite("Historial · comandos")
struct HistoryCommandsTests {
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

    func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Moment {
        Moment(date: Fixture.date(2026, 11, day, hour, minute), timeZone: Fixture.mexico)
    }

    func slot(_ day: Int) -> String {
        SlotKey.schedule(Fixture.scheduleID, day: LocalDay(year: 2026, month: 11, day: day))
    }

    func spec(_ day: Int) throws -> RecordSpec {
        try #require(try ModelContext(container).fetch(FetchDescriptor<FastRecord>()).first { $0.slotKey == slot(day) }).spec
    }

    @Test("El historial trae lo terminado con su nota, del más nuevo al más viejo")
    func historyListsEnded() async throws {
        // Miércoles 11 a las 22:00: terminaron los del 7 al 10 y el del 11 está en curso.
        let now = at(11, 22)
        try await commands.settle(now: now)
        try await commands.setNote(slotKey: slot(9), note: "Bien con agua", now: now)

        let history = try await commands.history(now: now)
        #expect(history.map(\.spec.slotKey) == [slot(10), slot(9), slot(8), slot(7)])
        #expect(history.first { $0.spec.slotKey == slot(9) }?.note == "Bien con agua")
    }

    @Test("Un ayuno que terminó antes hoy ya es historia; un descanso de hoy, todavía no")
    func historyToday() async throws {
        try await commands.endFast(slotKey: slot(9), at: Fixture.date(2026, 11, 10, 9), now: at(10, 9))
        #expect(try await commands.history(now: at(10, 9)).map(\.spec.slotKey).contains(slot(9)))

        try await commands.skip(slotKey: slot(10), now: at(10, 18))
        #expect(try await !commands.history(now: at(10, 22)).map(\.spec.slotKey).contains(slot(10)))
        #expect(try await commands.history(now: at(11, 13)).map(\.spec.slotKey).contains(slot(10)))
    }

    @Test("Los límites llegan hasta el inicio del ayuno siguiente")
    func limitsStopAtNextFast() async throws {
        try await commands.settle(now: at(11, 13))
        let limits = try #require(try await commands.editLimits(slotKey: slot(9), now: at(11, 13)))
        #expect(limits.start == Fixture.date(2026, 11, 9, 20)...Fixture.date(2026, 11, 10, 11, 59))
        #expect(limits.latestEnd == Fixture.date(2026, 11, 10, 20))

        // El más reciente: el siguiente es el de hoy, calculado todavía.
        let last = try #require(try await commands.editLimits(slotKey: slot(10), now: at(11, 13)))
        #expect(last.latestEnd == Fixture.date(2026, 11, 11, 13))
        #expect(try await commands.editLimits(slotKey: "sched-otro", now: at(11, 13)) == nil)
    }

    @Test("Corregir horas guarda terminé antes, cumplido u horas extra, y su día")
    func editFast() async throws {
        let now = at(11, 13)
        try await commands.settle(now: now)

        #expect(try await commands.editFast(slotKey: slot(9), start: Fixture.date(2026, 11, 9, 21), end: Fixture.date(2026, 11, 10, 11), now: now) == .applied)
        var edited = try spec(9)
        #expect(edited.status == .endedEarly)
        #expect(edited.actualStart == Fixture.date(2026, 11, 9, 21))
        #expect(edited.occurrence.completion == 14.0 / 16.0)

        #expect(try await commands.editFast(slotKey: slot(9), start: Fixture.date(2026, 11, 9, 21), end: Fixture.date(2026, 11, 10, 11), now: now) == .unchanged)

        // Horas extra el día anterior a medianoche: el día de crédito no cambia.
        #expect(try await commands.editFast(slotKey: slot(9), start: Fixture.date(2026, 11, 9, 20), end: Fixture.date(2026, 11, 10, 15), now: now) == .applied)
        edited = try spec(9)
        #expect(edited.status == .completed)
        #expect(edited.continuesPastPlan)
        #expect(PastFast(record: edited)?.outcome == .extra)

        // Asentar después no lo toca.
        try await commands.settle(now: at(12, 13))
        #expect(try spec(9) == edited)
    }

    @Test("Corregir horas rechaza lo imposible y no guarda nada")
    func editFastRejects() async throws {
        let now = at(11, 13)
        try await commands.settle(now: now)
        let before = try spec(9)
        await #expect(throws: FastCommandError.invalidTime) {
            try await commands.editFast(slotKey: slot(9), start: Fixture.date(2026, 11, 9, 19), end: Fixture.date(2026, 11, 10, 12), now: now)
        }
        await #expect(throws: FastCommandError.invalidTime) {
            try await commands.editFast(slotKey: slot(9), start: Fixture.date(2026, 11, 9, 20), end: Fixture.date(2026, 11, 10, 21), now: now)
        }
        await #expect(throws: FastCommandError.occurrenceNotFound) {
            try await commands.editFast(slotKey: "sched-otro", start: Fixture.date(2026, 11, 9, 20), end: Fixture.date(2026, 11, 10, 12), now: now)
        }
        try await commands.markNotFasted(slotKey: slot(8), now: now)
        await #expect(throws: FastCommandError.skipped) {
            try await commands.editFast(slotKey: slot(8), start: Fixture.date(2026, 11, 8, 20), end: Fixture.date(2026, 11, 9, 12), now: now)
        }
        #expect(try spec(9) == before)
    }

    @Test("No ayuné y sí ayuné, idempotentes")
    func notFastedAndBack() async throws {
        let now = at(11, 13)
        try await commands.settle(now: now)

        #expect(try await commands.markNotFasted(slotKey: slot(9), now: now) == .applied)
        #expect(try await commands.markNotFasted(slotKey: slot(9), now: now) == .unchanged)
        let rest = try #require(try ModelContext(container).fetch(FetchDescriptor<FastRecord>()).first { $0.slotKey == slot(9) })
        #expect(rest.status == .skipped)
        #expect(rest.creditDay == nil)

        #expect(try await commands.markFasted(slotKey: slot(9), now: now) == .applied)
        #expect(try await commands.markFasted(slotKey: slot(9), now: now) == .unchanged)
        #expect(try spec(9).status == .completed)
        #expect(try spec(9).occurrence.creditDay == LocalDay(year: 2026, month: 11, day: 10))
    }

    @Test("Lo que está en curso no se corrige desde el historial")
    func activeIsNotEditable() async throws {
        let now = at(11, 22)
        try await commands.settle(now: now)
        #expect(try await commands.editLimits(slotKey: slot(11), now: now) == nil)
        await #expect(throws: FastCommandError.invalidTime) {
            try await commands.markNotFasted(slotKey: slot(11), now: now)
        }
        // "Sí ayuné" de un descanso de hoy espera a que pase su plan.
        try await commands.skip(slotKey: slot(11), now: now)
        await #expect(throws: FastCommandError.invalidTime) {
            try await commands.markFasted(slotKey: slot(11), now: now)
        }
    }
}
