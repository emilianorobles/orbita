import Foundation
import OrbitaCore
import SwiftData

// Comandos de los horarios (D-004, D-027, D-069). El onboarding (#15) crea
// el primero; el editor (#16) crea más, los edita y los borra.

/// Un horario para mostrarlo en la lista y en el editor: su nombre y sus
/// datos, como valor `Sendable` (la interfaz nunca ve el `@Model`).
public struct ScheduleSummary: Identifiable, Hashable, Sendable {
    public var name: String
    public var spec: ScheduleSpec

    public var id: UUID { spec.id }
    public var selection: DialSelection {
        DialSelection(startMinute: spec.startMinuteOfDay, durationMinutes: spec.fastingMinutes)
    }

    public init(name: String, spec: ScheduleSpec) {
        self.name = name
        self.spec = spec
    }
}

extension FastingCommands {
    /// Crea un horario con el inicio y la duración del dial.
    ///
    /// Cuenta desde `now`: la línea de tiempo ignora los ayunos que empiezan
    /// antes de crear el horario. Si lo creas a las 21:00 con inicio a las
    /// 20:00, tu primer ayuno es el de mañana; a las 15:00, el de hoy.
    ///
    /// Con `commandID`, un doble toque en "Empezar" crea un solo horario.
    @discardableResult
    public func createSchedule(
        id: UUID = UUID(),
        name: String,
        selection: DialSelection,
        weekdays: Weekdays = .everyDay,
        now: Moment,
        commandID: UUID? = nil
    ) throws -> FastCommandOutcome {
        try run(commandID, now: now) {
            guard !weekdays.isEmpty else { throw FastCommandError.noWeekdays }
            let candidate = ScheduleSpec(
                id: id,
                startMinuteOfDay: selection.startMinute,
                fastingMinutes: selection.durationMinutes,
                weekdays: weekdays
            )
            try self.rejectConflicts(of: candidate)
            self.modelContext.insert(FastingSchedule(
                id: id,
                name: name,
                startMinuteOfDay: selection.startMinute,
                fastingMinutes: selection.durationMinutes,
                weekdays: weekdays,
                createdAt: now.date
            ))
            return .applied
        }
    }

    /// Cambia el nombre, las horas o los días de un horario.
    ///
    /// Si cambian las horas o los días, el horario cuenta desde `now`
    /// (`createdAt`), igual que uno nuevo: así el cambio no inventa un ayuno
    /// que "ya empezó" hace una hora. Lo que ya pasó y el ayuno en curso no
    /// cambian: están asentados o fijados (D-023, D-059). Cambiar solo el
    /// nombre no mueve nada.
    @discardableResult
    public func updateSchedule(
        id: UUID,
        name: String,
        selection: DialSelection,
        weekdays: Weekdays,
        now: Moment,
        commandID: UUID? = nil
    ) throws -> FastCommandOutcome {
        try run(commandID, now: now) {
            guard !weekdays.isEmpty else { throw FastCommandError.noWeekdays }
            guard let schedule = try self.schedule(id) else { throw FastCommandError.scheduleNotFound }
            var candidate = schedule.spec
            candidate.startMinuteOfDay = selection.startMinute
            candidate.fastingMinutes = selection.durationMinutes
            candidate.weekdays = weekdays
            try self.rejectConflicts(of: candidate)

            let timingChanged = candidate != schedule.spec
            guard timingChanged || name != schedule.name else { return .unchanged }
            schedule.name = name
            if timingChanged {
                schedule.startMinuteOfDay = candidate.startMinuteOfDay
                schedule.fastingMinutes = candidate.fastingMinutes
                schedule.weekdays = candidate.weekdays.rawValue
                schedule.createdAt = now.date
            }
            return .applied
        }
    }

    /// Borra un horario. Sus ayunos pasados y el que esté en curso se quedan:
    /// son historia (D-023). El último no se puede borrar (D-004).
    @discardableResult
    public func deleteSchedule(id: UUID, now: Moment, commandID: UUID? = nil) throws -> FastCommandOutcome {
        try run(commandID, now: now) {
            guard let schedule = try self.schedule(id) else { return .unchanged }
            guard try self.modelContext.fetchCount(FetchDescriptor<FastingSchedule>()) > 1 else {
                throw FastCommandError.lastSchedule
            }
            self.modelContext.delete(schedule)
            return .applied
        }
    }

    /// Todos los horarios, en el orden de la semana: primero el que tiene el
    /// día más temprano (de lunes a domingo) y, si empatan, el que empieza antes.
    public func schedules() throws -> [ScheduleSummary] {
        try modelContext.fetch(FetchDescriptor<FastingSchedule>())
            .map { ScheduleSummary(name: $0.name, spec: $0.spec) }
            .sorted { Self.order($0) < Self.order($1) }
    }

    /// Lunes = 0 ... domingo = 6, luego la hora de inicio y el id para que el
    /// orden no cambie entre lecturas.
    private static func order(_ summary: ScheduleSummary) -> (Int, Int, String) {
        let firstDay = summary.spec.weekdays.days.map { ($0 + 5) % 7 }.min() ?? 7
        return (firstDay, summary.spec.startMinuteOfDay, summary.id.uuidString)
    }

    private func schedule(_ id: UUID) throws -> FastingSchedule? {
        try modelContext.fetch(FetchDescriptor<FastingSchedule>(predicate: #Predicate { $0.id == id })).first
    }

    /// Un día de la semana tiene como máximo un horario activo (D-027).
    private func rejectConflicts(of candidate: ScheduleSpec) throws {
        let others = try modelContext.fetch(FetchDescriptor<FastingSchedule>()).map(\.spec)
        guard ScheduleRules.conflicts(of: candidate, with: others).isEmpty else {
            throw FastCommandError.scheduleConflict
        }
    }

    /// Si ya existe algún horario, activo o no. Sin ninguno, la app abre el
    /// onboarding: siempre hay un horario (D-004) y no hace falta guardar
    /// aparte si "ya viste" el onboarding.
    public func hasSchedule() throws -> Bool {
        try modelContext.fetchCount(FetchDescriptor<FastingSchedule>()) > 0
    }
}
