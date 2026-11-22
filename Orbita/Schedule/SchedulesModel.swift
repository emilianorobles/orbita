import Foundation
import Observation
import OrbitaCore
import OrbitaData

/// Los horarios guardados y las acciones del editor (#16, D-069). Lee la
/// base y publica después de cada cambio; ninguna vista publica nada (PLAN §7.1).
@Observable
final class SchedulesModel {
    private(set) var schedules: [ScheduleSummary] = []
    private(set) var isLoaded = false
    /// Mientras corre un comando, los botones se desactivan.
    private(set) var isWorking = false
    /// Un comando falló: se muestra un aviso.
    var actionFailed = false

    func load() async {
        defer { isLoaded = true }
        #if DEBUG
        if SchedulesDemo.isOn {
            if !isLoaded { schedules = SchedulesDemo.schedules }
            return
        }
        #endif
        guard let commands = LocalStore.commands else { return }
        schedules = (try? await commands.schedules()) ?? schedules
    }

    /// Guarda un horario nuevo (`id == nil`) o los cambios de uno que existe.
    /// Devuelve `true` si quedó guardado.
    func save(id: UUID?, name: String, selection: DialSelection, weekdays: Weekdays, commandID: UUID) async -> Bool {
        await run { commands in
            if let id {
                try await commands.updateSchedule(id: id, name: name, selection: selection, weekdays: weekdays, now: .current(), commandID: commandID)
            } else {
                try await commands.createSchedule(name: name, selection: selection, weekdays: weekdays, now: .current(), commandID: commandID)
            }
        }
    }

    func delete(id: UUID) async -> Bool {
        await run { try await $0.deleteSchedule(id: id, now: .current(), commandID: UUID()) }
    }

    private func run(_ command: (FastingCommands) async throws -> FastCommandOutcome) async -> Bool {
        guard !isWorking else { return false }
        isWorking = true
        actionFailed = false
        defer { isWorking = false }
        #if DEBUG
        if SchedulesDemo.isOn { return true }
        #endif
        guard let commands = LocalStore.commands else {
            actionFailed = true
            return false
        }
        do {
            _ = try await command(commands)
            await load()
            // Un horario nuevo, editado o borrado cambia widgets y avisos (D-069, D-074).
            Task { await StatePublisher.publish(.command) }
            return true
        } catch {
            actionFailed = true
            return false
        }
    }
}

#if DEBUG
/// Solo Debug: `ORBITA_SCHEDULES=<pantalla>` abre los horarios al iniciar
/// (`list`, `new`, `edit` o `conflict`) y `ORBITA_SCHEDULES_DEMO` usa dos
/// horarios falsos sin tocar la base, para revisarlos en el simulador.
enum SchedulesDemo {
    static var requested: String? { ProcessInfo.processInfo.environment["ORBITA_SCHEDULES"] }
    static var isOn: Bool { ProcessInfo.processInfo.environment["ORBITA_SCHEDULES_DEMO"] != nil }

    static let schedules = [
        ScheduleSummary(name: "Entre semana", spec: ScheduleSpec(
            id: UUID(uuidString: "00000000-0000-0000-0000-0000000005C1")!,
            startMinuteOfDay: 20 * 60, fastingMinutes: 16 * 60, weekdays: .weekdays
        )),
        ScheduleSummary(name: "Fin de semana", spec: ScheduleSpec(
            id: UUID(uuidString: "00000000-0000-0000-0000-0000000005C2")!,
            startMinuteOfDay: 10 * 60, fastingMinutes: 14 * 60, weekdays: .weekend
        )),
    ]
}
#endif
