import Foundation

/// Corregir un ayuno que ya terminó (#20). Son las mismas reglas que los
/// ajustes del día, aplicadas después:
///
/// - El inicio va del inicio del plan al fin del plan: se puede haber
///   empezado más tarde (D-008), nunca antes, porque se ayuna por horario (D-004).
/// - El fin va de un minuto después del inicio hasta ahora o hasta que
///   empieza el ayuno siguiente, lo que llegue primero: dos ayunos no se enciman.
/// - Antes del fin natural (inicio más la duración del plan) queda
///   "Terminé antes" (D-007); en el fin natural, cumplido; después, cumplido
///   con horas extra, como si hubieras tocado "Sigo ayunando" (D-041): al
///   ponerlo tú, lo estás marcando.
/// - "No ayuné" lo vuelve día sin ayuno, igual que "Hoy no ayuno": ni suma ni
///   rompe la racha (D-040). "Sí ayuné" lo deshace con las horas del plan.
public enum PastFastEdit {
    /// Por qué no se aplica una corrección.
    public enum Rejection: Error, Hashable, Sendable {
        /// No es un ayuno terminado: está en curso o es un día sin ayuno.
        case notEditable
        /// El inicio cae fuera del plan.
        case invalidStart
        /// El fin no queda después del inicio, es futuro o pisa el ayuno siguiente.
        case invalidEnd
    }

    /// Entre qué horas se puede mover cada extremo.
    public struct Limits: Hashable, Sendable {
        /// Del inicio del plan al último minuto en que se pudo empezar.
        public var start: ClosedRange<Date>
        /// Lo más tarde que puede terminar: ahora o el inicio del siguiente.
        public var latestEnd: Date
        /// La duración del plan, para calcular el fin natural.
        public var plannedDuration: TimeInterval

        /// Del minuto siguiente al inicio elegido hasta lo más tarde posible.
        public func end(forStart start: Date) -> ClosedRange<Date> {
            let earliest = start.addingTimeInterval(PastFastEdit.minimumFast)
            return earliest...max(earliest, latestEnd)
        }

        /// El fin sin "Terminé antes" ni horas extra.
        public func naturalEnd(forStart start: Date) -> Date {
            start.addingTimeInterval(plannedDuration)
        }
    }

    /// Un ayuno dura por lo menos un minuto.
    public static let minimumFast: TimeInterval = 60
    /// Un fin a menos de un minuto del natural cuenta como el natural: los
    /// selectores de hora trabajan por minuto.
    public static let tolerance: TimeInterval = 60

    /// Solo se corrige un ayuno terminado.
    public static func isEditable(_ spec: RecordSpec) -> Bool {
        spec.status == .completed || spec.status == .endedEarly
    }

    /// Los límites para corregir `spec`. `nextStart` es el inicio del ayuno
    /// siguiente, si hay uno. `nil` si no se puede corregir.
    public static func limits(for spec: RecordSpec, nextStart: Date?, now: Date) -> Limits? {
        guard isEditable(spec) else { return nil }
        let latestEnd = min(now, nextStart ?? now)
        let latestStart = min(spec.plannedEnd, latestEnd).addingTimeInterval(-minimumFast)
        guard latestStart >= spec.plannedStart else { return nil }
        return Limits(
            start: spec.plannedStart...latestStart,
            latestEnd: latestEnd,
            plannedDuration: spec.plannedEnd.timeIntervalSince(spec.plannedStart)
        )
    }

    /// El registro con el inicio y el fin corregidos.
    public static func apply(start: Date, end: Date, to spec: RecordSpec, nextStart: Date?, now: Date) throws(Rejection) -> RecordSpec {
        guard let limits = limits(for: spec, nextStart: nextStart, now: now) else { throw .notEditable }
        guard limits.start.contains(start) else { throw .invalidStart }
        guard limits.end(forStart: start).contains(end) else { throw .invalidEnd }

        var edited = spec
        edited.actualStart = start == spec.plannedStart ? nil : start
        let natural = limits.naturalEnd(forStart: start)
        if abs(end.timeIntervalSince(natural)) < tolerance {
            // Cumplido sin horas extra: el fin es el natural.
            edited.status = .completed
            edited.actualEnd = nil
            edited.continuesPastPlan = false
        } else if end < natural {
            edited.status = .endedEarly
            edited.actualEnd = end
            edited.continuesPastPlan = false
        } else {
            edited.status = .completed
            edited.actualEnd = end
            edited.continuesPastPlan = true
        }
        return edited
    }

    /// "No ayuné": día sin ayuno. `nil` si no es un ayuno terminado.
    public static func notFasted(_ spec: RecordSpec) -> RecordSpec? {
        guard isEditable(spec) else { return nil }
        var edited = spec
        edited.status = .skipped
        edited.actualStart = nil
        edited.actualEnd = nil
        edited.continuesPastPlan = false
        return edited
    }

    /// "Sí ayuné": deshace "No ayuné" con las horas del plan. Solo para un
    /// día sin ayuno cuyo plan ya terminó; uno de hoy se deshace en Ayuno.
    public static func fasted(_ spec: RecordSpec, now: Date) -> RecordSpec? {
        guard spec.status == .skipped, spec.plannedEnd <= now else { return nil }
        var edited = spec
        edited.status = .completed
        edited.actualStart = nil
        edited.actualEnd = nil
        edited.continuesPastPlan = false
        return edited
    }
}
