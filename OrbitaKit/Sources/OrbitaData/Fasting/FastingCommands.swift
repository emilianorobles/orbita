import Foundation
import OrbitaCore
import SwiftData

/// El instante y la zona horaria en que corre un comando. Siempre se
/// inyectan: ningún comando lee el reloj ni la zona del sistema (PLAN §13).
public struct Moment: Sendable, Equatable {
    public var date: Date
    public var timeZone: TimeZone

    public init(date: Date, timeZone: TimeZone) {
        self.date = date
        self.timeZone = timeZone
    }

    /// El reloj y la zona reales. Solo la app lo llama, nunca un test.
    public static func current() -> Moment { Moment(date: .now, timeZone: .current) }
}

/// Qué hizo un comando.
public enum FastCommandOutcome: Sendable, Equatable {
    /// Cambió algo y se guardó.
    case applied
    /// Ya estaba así: repetirlo no cambia nada (idempotente).
    case unchanged
    /// Ese `commandID` ya se había aplicado (llegó dos veces del watch o de un intent).
    case alreadyApplied
}

/// Lo único que un comando rechaza: lo imposible, nunca una decisión tuya (D-012).
public enum FastCommandError: Error, Sendable, Equatable {
    /// No hay un ayuno con esa llave cerca de ahora.
    case occurrenceNotFound
    /// Una hora en el futuro, antes del inicio o fuera del plan.
    case invalidTime
    /// El ayuno ya terminó y el cambio ya no aplica.
    case alreadyEnded
    /// Es un día de "Hoy no ayuno".
    case skipped
    /// Un horario sin ningún día de la semana.
    case noWeekdays
    /// No existe un horario con ese id.
    case scheduleNotFound
    /// Comparte días con otro horario activo (D-027).
    case scheduleConflict
    /// Es el único horario: la app siempre tiene uno (D-004).
    case lastSchedule
}

/// Qué cambió al asentar.
public struct SettleReport: Sendable, Equatable {
    /// Ayunos que terminaron y quedaron como completos.
    public var completed = 0
    /// Ayunos en curso que se fijaron (D-059).
    public var pinned = 0
    /// De los fijados, cuántos con la zona horaria anterior (un viaje).
    public var pinnedInPreviousZone = 0

    public init() {}

    public var isEmpty: Bool { completed == 0 && pinned == 0 }
}

/// Los comandos del ayuno (PLAN §2.1, §7.1, D-023, D-059, D-065).
///
/// Es un `@ModelActor` [Docs Apple, iOS 17]: un actor con su propio contexto
/// de SwiftData que corre fuera del hilo principal, porque los App Intents y
/// el refresco en segundo plano no corren en el hilo de la interfaz y un
/// `ModelContext` no se puede compartir entre hilos.
///
/// Reglas comunes:
/// - Cada comando asienta primero (`settle`), así nunca ajusta un ayuno que
///   el viaje ya movió.
/// - Son idempotentes: repetir uno da `.unchanged`. Con `commandID`, el mismo
///   comando que llega dos veces da `.alreadyApplied` (`ProcessedCommand`).
/// - Si algo falla, no se guarda nada.
/// - No publican: eso le toca a `StatePublisher` (#22) después de llamarlos.
@ModelActor
public actor FastingCommands {
    /// Cuánto se mira hacia atrás al buscar un ayuno por su llave.
    static let lookback: TimeInterval = 8 * 86_400
    /// Tope al asentar por primera vez o tras mucho tiempo sin abrir la app.
    static let maxSettleSpan: TimeInterval = 60 * 86_400

    // MARK: - Asentar y fijar

    /// Asienta lo que terminó y fija lo que está en curso. La app lo llama al
    /// abrir, en el refresco en segundo plano y al cambiar la zona (D-059, D-061).
    ///
    /// Si la zona cambió desde la última vez (un viaje), primero hace todo
    /// con la zona anterior: el ayuno que ya había empezado allá conserva su
    /// fin real. Lo que pasó entre la última vez y ahora cuenta en el último
    /// lugar donde la app te vio, porque no sabe cuándo viajaste.
    @discardableResult
    public func settle(now: Moment) throws -> SettleReport {
        do {
            let report = try settlePasses(now: now)
            try modelContext.save()
            return report
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    // MARK: - Ajustes del día (D-007, D-008, D-041)

    /// "Empecé más tarde": el inicio real es `start` y el fin se corre para
    /// conservar la duración del plan (D-008).
    @discardableResult
    public func startedLate(slotKey: String, at start: Date, now: Moment, commandID: UUID? = nil) throws -> FastCommandOutcome {
        try run(commandID, now: now) {
            var spec = try self.recordSpec(for: slotKey, now: now)
            guard spec.status != .skipped else { throw FastCommandError.skipped }
            guard start >= spec.plannedStart, start < spec.plannedEnd, start <= now.date else {
                throw FastCommandError.invalidTime
            }
            if let actualEnd = spec.actualEnd, start >= actualEnd { throw FastCommandError.invalidTime }

            let actualStart = start == spec.plannedStart ? nil : start
            guard actualStart != spec.actualStart else { return .unchanged }
            spec.actualStart = actualStart
            if spec.actualEnd == nil, !spec.continuesPastPlan {
                spec.status = Self.naturalEnd(of: spec) <= now.date ? .completed : .active
            }
            try self.save(spec, now: now)
            return .applied
        }
    }

    /// "Terminé antes" o el fin de unas horas extra. Antes del fin del plan
    /// queda `endedEarly` con crédito proporcional (D-007); si estabas en
    /// "Sigo ayunando" y pasaste el fin, queda `completed` con las horas extra (D-041).
    @discardableResult
    public func endFast(slotKey: String, at end: Date, now: Moment, commandID: UUID? = nil) throws -> FastCommandOutcome {
        try run(commandID, now: now) {
            var spec = try self.recordSpec(for: slotKey, now: now)
            guard spec.status != .skipped else { throw FastCommandError.skipped }
            let start = spec.actualStart ?? spec.plannedStart
            guard end > start, end <= now.date else { throw FastCommandError.invalidTime }

            let naturalEnd = Self.naturalEnd(of: spec)
            let status: FastRecordStatus
            if spec.continuesPastPlan {
                status = end < naturalEnd ? .endedEarly : .completed
            } else {
                guard end < naturalEnd else { throw FastCommandError.alreadyEnded }
                status = .endedEarly
            }
            guard spec.actualEnd != end || spec.status != status else { return .unchanged }
            spec.actualEnd = end
            spec.status = status
            try self.save(spec, now: now)
            return .applied
        }
    }

    /// "Hoy no ayuno": ni suma ni rompe la racha (D-007, D-040). Vale antes
    /// de empezar y durante el ayuno, no cuando ya terminó.
    @discardableResult
    public func skip(slotKey: String, now: Moment, commandID: UUID? = nil) throws -> FastCommandOutcome {
        try run(commandID, now: now) {
            var spec = try self.recordSpec(for: slotKey, now: now)
            if spec.status == .skipped { return .unchanged }
            if spec.status == .completed || spec.status == .endedEarly { throw FastCommandError.alreadyEnded }
            if !spec.continuesPastPlan, Self.naturalEnd(of: spec) <= now.date { throw FastCommandError.alreadyEnded }
            spec.status = .skipped
            spec.actualStart = nil
            spec.actualEnd = nil
            spec.continuesPastPlan = false
            try self.save(spec, now: now)
            return .applied
        }
    }

    /// Deshace "Hoy no ayuno" mientras no haya pasado el fin del plan. Borra
    /// el registro: la ocurrencia vuelve a ser la calculada, y si ya empezó
    /// se fija en ese momento.
    @discardableResult
    public func unskip(slotKey: String, now: Moment, commandID: UUID? = nil) throws -> FastCommandOutcome {
        try run(commandID, now: now) {
            guard let record = try self.record(slotKey), record.status == .skipped else { return .unchanged }
            guard now.date < record.plannedEnd else { throw FastCommandError.alreadyEnded }
            self.modelContext.delete(record)
            try self.pinCurrent(in: now.timeZone, now: now.date)
            return .applied
        }
    }

    /// "Sigo ayunando": el ayuno queda abierto después del fin del plan hasta
    /// que lo termines con `endFast` (D-041, D-060). Vale aunque el fin ya
    /// haya pasado y se haya asentado como completo.
    @discardableResult
    public func continuePastPlan(slotKey: String, now: Moment, commandID: UUID? = nil) throws -> FastCommandOutcome {
        try run(commandID, now: now) {
            var spec = try self.recordSpec(for: slotKey, now: now)
            guard spec.status != .skipped else { throw FastCommandError.skipped }
            guard spec.actualEnd == nil else { throw FastCommandError.alreadyEnded }
            guard (spec.actualStart ?? spec.plannedStart) <= now.date else { throw FastCommandError.invalidTime }
            if spec.continuesPastPlan { return .unchanged }
            spec.continuesPastPlan = true
            spec.status = .active
            try self.save(spec, now: now)
            return .applied
        }
    }

    // MARK: - Lectura

    /// La línea de tiempo alrededor de `now`, para calcular la fase y las
    /// próximas transiciones (#22).
    public func timeline(around now: Moment) throws -> FastingTimeline {
        try loadTimeline(
            in: now.timeZone,
            from: now.date.addingTimeInterval(-Self.lookback),
            to: now.date.addingTimeInterval(FastingTimeline.transitionHorizon)
        )
    }

    // MARK: - Detalle de asentar

    func settlePasses(now: Moment) throws -> SettleReport {
        let lastZoneID = try marker(.lastTimeZoneID)?.text
        let lastSettled = try marker(.lastSettledAt)?.date
        var report = SettleReport()

        if let lastZoneID, lastZoneID != now.timeZone.identifier, let previous = TimeZone(identifier: lastZoneID) {
            let pass = try settlePass(in: previous, since: lastSettled, now: now.date)
            report.completed += pass.completed
            report.pinned += pass.pinned
            report.pinnedInPreviousZone += pass.pinned
        }
        let pass = try settlePass(in: now.timeZone, since: lastSettled, now: now.date)
        report.completed += pass.completed
        report.pinned += pass.pinned

        try setMarker(.lastTimeZoneID, text: now.timeZone.identifier)
        try setMarker(.lastSettledAt, date: now.date)
        return report
    }

    /// Una pasada con una zona: cierra los fijados cuyo plan ya terminó,
    /// asienta como completos los calculados que terminaron y fija el que
    /// está en curso.
    private func settlePass(in zone: TimeZone, since: Date?, now: Date) throws -> SettleReport {
        var report = SettleReport()
        let from = max(try since ?? firstDate() ?? now, now.addingTimeInterval(-Self.maxSettleSpan))

        // 1. Fijados cuyo plan ya terminó y no siguen por "Sigo ayunando" (D-041).
        let active = FastRecordStatus.active.rawValue
        let pinned = try modelContext.fetch(FetchDescriptor<FastRecord>(predicate: #Predicate { $0.statusRaw == active }))
        for record in pinned where !record.continuesPastPlan && record.actualEnd == nil {
            var spec = record.spec
            guard Self.naturalEnd(of: spec) <= now else { continue }
            spec.status = .completed
            record.apply(spec, updatedAt: now)
            report.completed += 1
        }

        // 2. Calculados que ya terminaron: quedan completos (D-041).
        let timeline = try loadTimeline(in: zone, from: from, to: now)
        if from < now {
            for occurrence in timeline.occurrences(in: DateInterval(start: from, end: now))
            where occurrence.recordStatus == nil && !occurrence.isSkipped {
                guard let end = occurrence.end, end <= now else { continue }
                var spec = occurrence.pinnedAsActive()
                spec.status = .completed
                try save(spec, updatedAt: now)
                report.completed += 1
            }
        }

        // 3. El que está en curso se fija (D-059).
        report.pinned += try pinCurrent(in: zone, now: now)
        return report
    }

    /// Fija el ayuno en curso si todavía es solo calculado. Devuelve 1 si lo fijó.
    @discardableResult
    private func pinCurrent(in zone: TimeZone, now: Date) throws -> Int {
        let timeline = try loadTimeline(in: zone, from: now, to: now)
        switch timeline.phase(at: now) {
        case .fasting(let occurrence), .fastingExtended(let occurrence):
            guard occurrence.recordStatus == nil else { return 0 }
            try save(occurrence.pinnedAsActive(), updatedAt: now)
            return 1
        default:
            return 0
        }
    }

    /// Lo más antiguo que podría tener ayunos: el primer horario o plan.
    private func firstDate() throws -> Date? {
        let schedules = try modelContext.fetch(FetchDescriptor<FastingSchedule>()).map(\.createdAt)
        let plans = try modelContext.fetch(FetchDescriptor<OneOffFastPlan>()).map(\.start)
        return (schedules + plans).min()
    }

    // MARK: - Utilidades

    /// Corre un comando: asienta primero, evita aplicar dos veces el mismo
    /// `commandID` y guarda todo junto, o nada si algo falla.
    func run(_ commandID: UUID?, now: Moment, _ body: () throws -> FastCommandOutcome) throws -> FastCommandOutcome {
        do {
            if let commandID {
                let seen = try modelContext.fetchCount(FetchDescriptor<ProcessedCommand>(predicate: #Predicate { $0.id == commandID }))
                if seen > 0 { return .alreadyApplied }
            }
            _ = try settlePasses(now: now)
            let outcome = try body()
            if let commandID {
                modelContext.insert(ProcessedCommand(id: commandID, receivedAt: now.date))
            }
            try modelContext.save()
            return outcome
        } catch {
            modelContext.rollback()
            throw error
        }
    }

    /// El registro de esa llave o, si todavía no existe, la ocurrencia
    /// calculada lista para fijarse.
    private func recordSpec(for slotKey: String, now: Moment) throws -> RecordSpec {
        if let record = try record(slotKey) { return record.spec }
        let from = now.date.addingTimeInterval(-Self.lookback)
        let to = now.date.addingTimeInterval(2 * 86_400)
        let timeline = try loadTimeline(in: now.timeZone, from: from, to: to)
        guard let occurrence = timeline.occurrences(in: DateInterval(start: from, end: to)).first(where: { $0.slotKey == slotKey }) else {
            throw FastCommandError.occurrenceNotFound
        }
        return occurrence.pinnedAsActive()
    }

    private func record(_ slotKey: String) throws -> FastRecord? {
        try modelContext.fetch(FetchDescriptor<FastRecord>(predicate: #Predicate { $0.slotKey == slotKey })).first
    }

    private func save(_ spec: RecordSpec, now: Moment) throws {
        try save(spec, updatedAt: now.date)
    }

    /// Crea o actualiza el registro de `spec.slotKey`. Se busca primero en
    /// lugar de confiar solo en `#Unique`, para que el código diga lo que hace.
    private func save(_ spec: RecordSpec, updatedAt: Date) throws {
        if let existing = try record(spec.slotKey) {
            existing.apply(spec, updatedAt: updatedAt)
            return
        }
        let record = FastRecord(
            slotKey: spec.slotKey,
            originKind: spec.origin.kind,
            originID: spec.origin.id,
            plannedStart: spec.plannedStart,
            plannedEnd: spec.plannedEnd,
            status: spec.status,
            timeZoneID: spec.timeZoneID,
            updatedAt: updatedAt
        )
        record.apply(spec, updatedAt: updatedAt)
        modelContext.insert(record)
    }

    /// Horarios, planes y los registros que pueden tocar `from...to`, más los
    /// que siguen abiertos.
    private func loadTimeline(in zone: TimeZone, from: Date, to: Date) throws -> FastingTimeline {
        let lower = from.addingTimeInterval(-Self.lookback - 2 * 86_400)
        let upper = to.addingTimeInterval(Self.lookback + 2 * 86_400)
        let active = FastRecordStatus.active.rawValue
        let records = try modelContext.fetch(FetchDescriptor<FastRecord>(predicate: #Predicate {
            ($0.plannedEnd >= lower && $0.plannedStart <= upper) || $0.statusRaw == active
        }))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return FastingTimeline(
            schedules: try modelContext.fetch(FetchDescriptor<FastingSchedule>()).map(\.spec),
            oneOffs: try modelContext.fetch(FetchDescriptor<OneOffFastPlan>()).map(\.spec),
            records: records.map(\.spec),
            calendar: calendar
        )
    }

    /// El fin que tendría sin "Terminé antes": inicio efectivo más la
    /// duración del plan (D-008).
    static func naturalEnd(of spec: RecordSpec) -> Date {
        (spec.actualStart ?? spec.plannedStart).addingTimeInterval(spec.plannedEnd.timeIntervalSince(spec.plannedStart))
    }

    // MARK: - Marcas

    enum MarkerKey: String {
        case lastTimeZoneID
        case lastSettledAt
    }

    func marker(_ key: MarkerKey) throws -> StoreMarker? {
        let raw = key.rawValue
        return try modelContext.fetch(FetchDescriptor<StoreMarker>(predicate: #Predicate { $0.key == raw })).first
    }

    private func setMarker(_ key: MarkerKey, text: String? = nil, date: Date? = nil) throws {
        if let existing = try marker(key) {
            existing.text = text
            existing.date = date
        } else {
            modelContext.insert(StoreMarker(key: key.rawValue, text: text, date: date))
        }
    }
}
