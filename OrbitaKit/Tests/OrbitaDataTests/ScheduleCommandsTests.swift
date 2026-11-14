import Foundation
import OrbitaCore
@testable import OrbitaData
import SwiftData
import Testing

/// Crear el primer horario desde una base vacía, como en el onboarding (#15).
@Suite("Comandos de horarios")
struct ScheduleCommandsTests {
    let container: ModelContainer
    let commands: FastingCommands
    /// 20:00 a 12:00, el horario del dial por defecto.
    let sixteen = DialSelection(startMinute: 20 * 60, durationMinutes: 16 * 60)

    init() throws {
        container = try OrbitaStore.inMemory()
        commands = FastingCommands(modelContainer: container)
    }

    /// Lunes 9 de noviembre de 2026 en Ciudad de México.
    func at(_ hour: Int, _ minute: Int = 0, day: Int = 9) -> Moment {
        Moment(date: Fixture.date(2026, 11, day, hour, minute), timeZone: Fixture.mexico)
    }

    func schedules() throws -> [FastingSchedule] {
        try ModelContext(container).fetch(FetchDescriptor<FastingSchedule>())
    }

    @Test("Una base vacía no tiene horario; al crearlo, sí")
    func createFirst() async throws {
        #expect(try await commands.hasSchedule() == false)
        let outcome = try await commands.createSchedule(name: "Mi horario", selection: sixteen, now: at(15))
        #expect(outcome == .applied)
        #expect(try await commands.hasSchedule())

        let saved = try #require(try schedules().first)
        #expect(saved.name == "Mi horario")
        #expect(saved.startMinuteOfDay == 20 * 60)
        #expect(saved.fastingMinutes == 16 * 60)
        #expect(saved.weekdays == Weekdays.everyDay.rawValue)
        #expect(saved.isActive)
        #expect(saved.createdAt == at(15).date)
    }

    @Test("Creado antes del inicio, el primer ayuno es el de hoy")
    func firstFastToday() async throws {
        try await commands.createSchedule(name: "Mi horario", selection: sixteen, now: at(15))
        let tonight = at(20, 30)
        guard case .fasting(let occurrence) = try await commands.timeline(around: tonight).phase(at: tonight.date) else {
            Issue.record("A las 20:30 ya debía estar ayunando")
            return
        }
        #expect(occurrence.start == at(20).date)
    }

    @Test("Creado después del inicio, el primer ayuno es el de mañana")
    func firstFastTomorrow() async throws {
        let created = at(21)
        try await commands.createSchedule(name: "Mi horario", selection: sixteen, now: created)
        guard case .window(let until, let after) = try await commands.timeline(around: created).phase(at: created.date) else {
            Issue.record("A las 21:00 del día en que lo creas no hay ayuno")
            return
        }
        #expect(until == at(20, day: 10).date)
        #expect(after == nil)
    }

    @Test("El mismo toque que llega dos veces crea un solo horario")
    func doubleTap() async throws {
        let id = UUID()
        #expect(try await commands.createSchedule(name: "Mi horario", selection: sixteen, now: at(15), commandID: id) == .applied)
        #expect(try await commands.createSchedule(name: "Mi horario", selection: sixteen, now: at(15), commandID: id) == .alreadyApplied)
        #expect(try schedules().count == 1)
    }

    @Test("Borrar todo deja la base vacía y los mismos comandos siguen sirviendo")
    func deleteAllKeepsStoreUsable() async throws {
        try await commands.createSchedule(name: "Mi horario", selection: sixteen, now: at(15))
        try await commands.settle(now: at(10, day: 11))
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<FastRecord>()) > 0)

        try OrbitaStore.deleteAll(in: container)
        #expect(try await commands.hasSchedule() == false)
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<FastRecord>()) == 0)

        // Como el onboarding después de borrar la base en Debug.
        #expect(try await commands.createSchedule(name: "Otra vez", selection: sixteen, now: at(15, day: 12), commandID: UUID()) == .applied)
        #expect(try schedules().map(\.name) == ["Otra vez"])
    }

    @Test("Un horario sin días se rechaza y no guarda nada")
    func noWeekdays() async throws {
        await #expect(throws: FastCommandError.noWeekdays) {
            try await commands.createSchedule(name: "Mi horario", selection: sixteen, weekdays: [], now: at(15), commandID: UUID())
        }
        #expect(try schedules().isEmpty)
        #expect(try ModelContext(container).fetchCount(FetchDescriptor<ProcessedCommand>()) == 0)
    }
}
