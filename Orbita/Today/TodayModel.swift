import Foundation
import Observation
import OrbitaCore
import OrbitaData

/// Los datos de Hoy: la línea de tiempo que viene de la base y las acciones
/// de la pantalla. El estado de cada segundo lo calcula `TodayState`.
///
/// Después de cada comando vuelve a leer la base y pide publicar a
/// `StatePublisher` (#22, D-074). Ninguna vista publica nada (PLAN §7.1).
@Observable
final class TodayModel {
    /// `nil` hasta la primera lectura o si la base no abre.
    private(set) var timeline: FastingTimeline?
    private(set) var isLoaded = false
    /// Una acción falló: se muestra un aviso.
    var actionFailed = false
    /// Mientras corre una acción, sus botones se desactivan.
    private(set) var isWorking = false
    /// La nota del ayuno que muestra la pestaña Ayuno (#18).
    private(set) var note: String?

    /// Asienta y lee la línea de tiempo. Al abrir, al volver a la app y en
    /// cada cambio de fase: así el ayuno que empieza se fija (D-059).
    func load() async {
        defer { isLoaded = true }
        #if DEBUG
        if let name = TodayDemo.requested {
            timeline = TodayDemo.timeline(for: name)
            return
        }
        #endif
        guard let commands = LocalStore.commands else { return }
        let now = Moment.current()
        _ = try? await commands.settle(now: now)
        timeline = try? await commands.timeline(around: now)
    }

    /// Hoy vio cambiar la fase con la app abierta (empieza el ayuno, se
    /// cumple la meta): asentar fija el ayuno (D-059) y eso se publica. La
    /// primera lectura (`isFirstRead`) no es un cambio: al abrir ya publica la app.
    func phaseChanged(isFirstRead: Bool) async {
        await load()
        guard !isFirstRead else { return }
        #if DEBUG
        if TodayDemo.requested != nil { return }
        #endif
        Task { await StatePublisher.publish(.phaseChange) }
    }

    /// "Sigo ayunando" (D-041).
    func continuePastPlan(_ slotKey: String) async {
        await run { try await $0.continuePastPlan(slotKey: slotKey, now: .current(), commandID: UUID()) }
    }

    /// "Terminar ayuno" después de las horas extra.
    func endFast(_ slotKey: String) async {
        await run { try await $0.endFast(slotKey: slotKey, at: .now, now: .current(), commandID: UUID()) }
    }

    /// "Empecé más tarde" (D-008): el fin se corre para conservar la duración.
    func startedLate(_ slotKey: String, at start: Date) async {
        await run { try await $0.startedLate(slotKey: slotKey, at: start, now: .current(), commandID: UUID()) }
    }

    /// "Hoy no ayuno" (D-007).
    func skip(_ slotKey: String) async {
        await run { try await $0.skip(slotKey: slotKey, now: .current(), commandID: UUID()) }
    }

    /// Guarda la nota del ayuno y la vuelve a leer.
    func setNote(_ slotKey: String, _ text: String) async {
        await run { try await $0.setNote(slotKey: slotKey, note: text, now: .current(), commandID: UUID()) }
        await loadNote(for: slotKey)
    }

    /// Lee la nota del ayuno que muestra la pestaña Ayuno.
    func loadNote(for slotKey: String?) async {
        guard let slotKey, let commands = LocalStore.commands else {
            note = nil
            return
        }
        note = try? await commands.note(slotKey: slotKey)
    }

    /// "Ayunar hoy de todos modos": deshace "Hoy no ayuno".
    func unskip(_ slotKey: String) async {
        await run { try await $0.unskip(slotKey: slotKey, now: .current(), commandID: UUID()) }
    }

    private func run(_ command: (FastingCommands) async throws -> FastCommandOutcome) async {
        guard !isWorking, let commands = LocalStore.commands else { return }
        isWorking = true
        actionFailed = false
        do {
            _ = try await command(commands)
        } catch {
            actionFailed = true
        }
        await load()
        isWorking = false
        // Aparte, para no retrasar la pantalla: widgets y avisos siguen a la base.
        Task { await StatePublisher.publish(.command) }
    }
}
