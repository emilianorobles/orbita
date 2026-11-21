import Foundation
import OrbitaCore
import SwiftData

/// Un ayuno asentado con su nota, para el historial (#20).
public struct HistoryRecord: Hashable, Sendable {
    public var spec: RecordSpec
    public var note: String?

    public init(spec: RecordSpec, note: String?) {
        self.spec = spec
        self.note = note
    }
}

// El historial y las correcciones de ayunos pasados (#20). Las reglas viven
// en `PastFastEdit` (OrbitaCore); aquí solo se lee y se guarda, con las mismas
// garantías que los ajustes del día: asentar primero, idempotencia y nada
// guardado si algo falla.
extension FastingCommands {
    /// Los ayunos que ya terminaron y los días sin ayuno cuyo plan ya pasó,
    /// del más nuevo al más viejo, con su nota. Lo que está en curso se ve
    /// en Ayuno, no aquí.
    public func history(now: Moment) throws -> [HistoryRecord] {
        let active = FastRecordStatus.active.rawValue
        let records = try modelContext.fetch(FetchDescriptor<FastRecord>(
            predicate: #Predicate { $0.statusRaw != active },
            sortBy: [SortDescriptor(\.plannedStart, order: .reverse)]
        ))
        return records
            .filter { $0.status != .skipped || $0.plannedEnd <= now.date }
            .map { HistoryRecord(spec: $0.spec, note: $0.note) }
    }

    /// Entre qué horas se puede corregir ese ayuno. `nil` si no se puede:
    /// no existe, está en curso o es un día sin ayuno.
    public func editLimits(slotKey: String, now: Moment) throws -> PastFastEdit.Limits? {
        guard let record = try record(slotKey) else { return nil }
        let spec = record.spec
        return PastFastEdit.limits(for: spec, nextStart: try nextStart(after: spec, now: now), now: now.date)
    }

    /// Corrige el inicio y el fin de un ayuno que ya terminó.
    @discardableResult
    public func editFast(slotKey: String, start: Date, end: Date, now: Moment, commandID: UUID? = nil) throws -> FastCommandOutcome {
        try run(commandID, now: now) {
            guard let record = try self.record(slotKey) else { throw FastCommandError.occurrenceNotFound }
            let spec = record.spec
            let next = try self.nextStart(after: spec, now: now)
            let edited: RecordSpec
            do {
                edited = try PastFastEdit.apply(start: start, end: end, to: spec, nextStart: next, now: now.date)
            } catch PastFastEdit.Rejection.notEditable {
                throw spec.status == .skipped ? FastCommandError.skipped : FastCommandError.invalidTime
            } catch {
                throw FastCommandError.invalidTime
            }
            guard edited != spec else { return .unchanged }
            try self.save(edited, now: now)
            return .applied
        }
    }

    /// "No ayuné": el ayuno terminado queda como día sin ayuno (D-040).
    @discardableResult
    public func markNotFasted(slotKey: String, now: Moment, commandID: UUID? = nil) throws -> FastCommandOutcome {
        try run(commandID, now: now) {
            guard let record = try self.record(slotKey) else { throw FastCommandError.occurrenceNotFound }
            let spec = record.spec
            if spec.status == .skipped { return .unchanged }
            // En curso se usa "Hoy no ayuno" desde Ayuno.
            guard let edited = PastFastEdit.notFasted(spec) else { throw FastCommandError.invalidTime }
            try self.save(edited, now: now)
            return .applied
        }
    }

    /// "Sí ayuné": deshace "No ayuné" con las horas del plan.
    @discardableResult
    public func markFasted(slotKey: String, now: Moment, commandID: UUID? = nil) throws -> FastCommandOutcome {
        try run(commandID, now: now) {
            guard let record = try self.record(slotKey) else { throw FastCommandError.occurrenceNotFound }
            let spec = record.spec
            guard spec.status == .skipped else { return .unchanged }
            // El de hoy, mientras dura, se deshace con "Ayunar hoy de todos modos".
            guard let edited = PastFastEdit.fasted(spec, now: now.date) else { throw FastCommandError.invalidTime }
            try self.save(edited, now: now)
            return .applied
        }
    }

    /// Cuándo empieza el ayuno que sigue a `spec`, asentado o calculado.
    /// Un día sin ayuno también cuenta: ocupa sus horas del plan.
    func nextStart(after spec: RecordSpec, now: Moment) throws -> Date? {
        let from = spec.plannedStart
        let to = max(spec.plannedEnd, now.date).addingTimeInterval(2 * 86_400)
        let timeline = try loadTimeline(in: now.timeZone, from: from, to: to)
        let start = spec.actualStart ?? spec.plannedStart
        return timeline.occurrences(in: DateInterval(start: from, end: to))
            .filter { $0.slotKey != spec.slotKey && $0.start > start }
            .map(\.start)
            .min()
    }
}
