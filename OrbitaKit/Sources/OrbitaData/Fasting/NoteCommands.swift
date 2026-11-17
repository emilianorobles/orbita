import Foundation
import OrbitaCore
import SwiftData

// La nota de un ayuno (#18, PLAN §3). Es un texto libre y opcional: no cambia
// horas, crédito ni racha.
extension FastingCommands {
    /// Letras máximas de una nota.
    public static let noteLimit = 280

    /// Guarda la nota de un ayuno que ya está asentado o en curso. Vacía o
    /// solo con espacios, la borra. Un ayuno que todavía no empieza no tiene
    /// registro y no admite nota (`occurrenceNotFound`).
    @discardableResult
    public func setNote(slotKey: String, note: String, now: Moment, commandID: UUID? = nil) throws -> FastCommandOutcome {
        try run(commandID, now: now) {
            guard let record = try self.record(slotKey) else { throw FastCommandError.occurrenceNotFound }
            let trimmed = String(note.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.noteLimit))
            let value = trimmed.isEmpty ? nil : trimmed
            guard record.note != value else { return .unchanged }
            record.note = value
            record.updatedAt = now.date
            return .applied
        }
    }

    /// La nota de un ayuno; `nil` si no tiene o si todavía no hay registro.
    public func note(slotKey: String) throws -> String? {
        try record(slotKey)?.note
    }
}
