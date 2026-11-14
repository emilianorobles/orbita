import Foundation
import OrbitaCore
import SwiftData

// Comandos de los horarios (D-004). El onboarding (#15) crea el primero; el
// editor (#16) agrega editar, borrar y el aviso de horarios encimados.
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

    /// Si ya existe algún horario, activo o no. Sin ninguno, la app abre el
    /// onboarding: siempre hay un horario (D-004) y no hace falta guardar
    /// aparte si "ya viste" el onboarding.
    public func hasSchedule() throws -> Bool {
        try modelContext.fetchCount(FetchDescriptor<FastingSchedule>()) > 0
    }
}
