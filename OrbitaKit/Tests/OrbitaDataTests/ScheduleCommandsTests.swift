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

    // MARK: - Editar y borrar (#16)

    @Test("Dos horarios con un día en común no se guardan; con días distintos, sí")
    func conflict() async throws {
        try await commands.createSchedule(name: "Entre semana", selection: sixteen, weekdays: .weekdays, now: at(15))
        await #expect(throws: FastCommandError.scheduleConflict) {
            try await commands.createSchedule(name: "Miércoles largo", selection: sixteen, weekdays: [.wednesday], now: at(15))
        }
        #expect(try schedules().count == 1)
        try await commands.createSchedule(name: "Fin de semana", selection: sixteen, weekdays: .weekend, now: at(15))
        #expect(try await commands.schedules().map(\.name) == ["Entre semana", "Fin de semana"])
    }

    @Test("Editar las horas antes del inicio aplica desde hoy")
    func editBeforeStart() async throws {
        let id = UUID()
        try await commands.createSchedule(id: id, name: "Mi horario", selection: sixteen, now: at(10))
        let later = DialSelection(startMinute: 22 * 60, durationMinutes: 14 * 60)
        #expect(try await commands.updateSchedule(id: id, name: "Tarde", selection: later, weekdays: .everyDay, now: at(15)) == .applied)

        let saved = try #require(try await commands.schedules().first)
        #expect(saved.name == "Tarde")
        #expect(saved.selection == later)
        #expect(saved.spec.createdAt == at(15).date)

        // A las 20:30 todavía no ayunas; a las 22:30, sí.
        guard case .window = try await commands.timeline(around: at(20, 30)).phase(at: at(20, 30).date) else {
            Issue.record("A las 20:30 ya no debía haber ayuno")
            return
        }
        guard case .fasting(let occurrence) = try await commands.timeline(around: at(22, 30)).phase(at: at(22, 30).date) else {
            Issue.record("A las 22:30 debía estar ayunando")
            return
        }
        #expect(occurrence.start == at(22).date)
    }

    @Test("Editar durante un ayuno no lo cambia ni inventa otro")
    func editWhileFasting() async throws {
        let id = UUID()
        try await commands.createSchedule(id: id, name: "Mi horario", selection: sixteen, now: at(10))
        // A las 21:00 ya ayunas desde las 20:00; mueves el horario a las 19:00 con 14 h.
        let earlier = DialSelection(startMinute: 19 * 60, durationMinutes: 14 * 60)
        try await commands.updateSchedule(id: id, name: "Mi horario", selection: earlier, weekdays: .everyDay, now: at(21))

        guard case .fasting(let current) = try await commands.timeline(around: at(21, 30)).phase(at: at(21, 30).date) else {
            Issue.record("El ayuno en curso debía seguir")
            return
        }
        #expect(current.start == at(20).date)
        #expect(current.end == at(12, day: 10).date)

        // El siguiente ya usa las horas nuevas.
        let next = at(19, 30, day: 10)
        guard case .fasting(let following) = try await commands.timeline(around: next).phase(at: next.date) else {
            Issue.record("El martes a las 19:30 debía estar ayunando")
            return
        }
        #expect(following.start == at(19, day: 10).date)
        #expect(following.end == at(9, day: 11).date)
    }

    @Test("Cambiar solo el nombre no mueve desde cuándo cuenta; repetir no cambia nada")
    func rename() async throws {
        let id = UUID()
        try await commands.createSchedule(id: id, name: "Mi horario", selection: sixteen, now: at(10))
        #expect(try await commands.updateSchedule(id: id, name: "Diario", selection: sixteen, weekdays: .everyDay, now: at(15)) == .applied)
        #expect(try await commands.updateSchedule(id: id, name: "Diario", selection: sixteen, weekdays: .everyDay, now: at(16)) == .unchanged)
        let saved = try #require(try await commands.schedules().first)
        #expect(saved.name == "Diario")
        #expect(saved.spec.createdAt == at(10).date)
    }

    @Test("Editar no deja chocar con otro horario, pero sí conservar los días propios")
    func editConflict() async throws {
        let weekend = UUID()
        try await commands.createSchedule(name: "Entre semana", selection: sixteen, weekdays: .weekdays, now: at(10))
        try await commands.createSchedule(id: weekend, name: "Fin de semana", selection: sixteen, weekdays: .weekend, now: at(10))
        await #expect(throws: FastCommandError.scheduleConflict) {
            try await commands.updateSchedule(id: weekend, name: "Fin de semana", selection: sixteen, weekdays: [.friday, .saturday], now: at(11))
        }
        #expect(try await commands.updateSchedule(id: weekend, name: "Sábado", selection: sixteen, weekdays: [.saturday], now: at(11)) == .applied)
    }

    @Test("Editar un horario que no existe se rechaza")
    func editMissing() async throws {
        await #expect(throws: FastCommandError.scheduleNotFound) {
            try await commands.updateSchedule(id: UUID(), name: "Nada", selection: sixteen, weekdays: .everyDay, now: at(10))
        }
    }

    @Test("El último horario no se borra; con dos, sí, y el ayuno en curso se queda")
    func delete() async throws {
        let first = UUID()
        try await commands.createSchedule(id: first, name: "Entre semana", selection: sixteen, weekdays: .weekdays, now: at(10))
        await #expect(throws: FastCommandError.lastSchedule) {
            try await commands.deleteSchedule(id: first, now: at(11))
        }
        try await commands.createSchedule(name: "Fin de semana", selection: sixteen, weekdays: .weekend, now: at(10))

        // Lunes 21:00: ayunas con "Entre semana" y lo borras.
        #expect(try await commands.deleteSchedule(id: first, now: at(21)) == .applied)
        #expect(try await commands.deleteSchedule(id: first, now: at(21)) == .unchanged)
        #expect(try await commands.schedules().map(\.name) == ["Fin de semana"])
        guard case .fasting(let current) = try await commands.timeline(around: at(22)).phase(at: at(22).date) else {
            Issue.record("El ayuno en curso debía seguir")
            return
        }
        #expect(current.end == at(12, day: 10).date)
        // El martes en la noche ya no hay ayuno de ese horario.
        guard case .window = try await commands.timeline(around: at(21, day: 10)).phase(at: at(21, day: 10).date) else {
            Issue.record("El martes ya no debía haber ayuno")
            return
        }
    }

    // MARK: - Nota del ayuno (#18)

    @Test("La nota se guarda en el ayuno en curso, se recorta y vacía se borra")
    func note() async throws {
        try await commands.createSchedule(name: "Mi horario", selection: sixteen, now: at(10))
        try await commands.settle(now: at(21))
        let key = try #require(try ModelContext(container).fetch(FetchDescriptor<FastRecord>()).first?.slotKey)

        #expect(try await commands.note(slotKey: key) == nil)
        #expect(try await commands.setNote(slotKey: key, note: "  Con hambre a las 9  ", now: at(21)) == .applied)
        #expect(try await commands.note(slotKey: key) == "Con hambre a las 9")
        #expect(try await commands.setNote(slotKey: key, note: "Con hambre a las 9", now: at(21, 5)) == .unchanged)

        try await commands.setNote(slotKey: key, note: String(repeating: "a", count: 400), now: at(21, 10))
        #expect(try await commands.note(slotKey: key)?.count == FastingCommands.noteLimit)

        #expect(try await commands.setNote(slotKey: key, note: "   ", now: at(21, 15)) == .applied)
        #expect(try await commands.note(slotKey: key) == nil)
    }

    @Test("Un ayuno que no ha empezado no admite nota")
    func noteWithoutRecord() async throws {
        try await commands.createSchedule(name: "Mi horario", selection: sixteen, now: at(10))
        await #expect(throws: FastCommandError.occurrenceNotFound) {
            try await commands.setNote(slotKey: "sched-nada", note: "Hola", now: at(11))
        }
    }
}
