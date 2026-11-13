import Foundation

/// La línea de tiempo del ayuno: la única fuente de verdad sobre cuándo
/// ayunas (PLAN §3, D-026).
///
/// "El plan se calcula, la historia se asienta" (D-023): los horarios no
/// generan filas por adelantado. Cada vez que alguien pregunta, se calculan
/// las ocurrencias de los días que hacen falta y se combinan con lo asentado.
/// Es un valor puro: no lee el reloj, no guarda estado y da lo mismo en el
/// iPhone, en un widget o en el watch si recibe los mismos datos.
public struct FastingTimeline: Sendable {
    public let schedules: [ScheduleSpec]
    public let oneOffs: [OneOffSpec]
    public let records: [RecordSpec]
    /// Calendario gregoriano en la zona horaria actual del aparato. Los
    /// horarios flotantes (D-024) se interpretan en esta zona.
    public let calendar: Calendar

    /// Cuánto se mira hacia atrás y hacia delante para encontrar el ayuno
    /// anterior y el siguiente: una semana y un día cubre un horario semanal.
    static let lookaround: TimeInterval = 8 * 86_400
    /// Hasta dónde busca `transitions(after:limit:)`.
    public static let transitionHorizon: TimeInterval = 60 * 86_400

    /// `calendar` solo aporta la zona horaria: el núcleo siempre usa el
    /// calendario gregoriano para que días y llaves sean iguales en todos lados.
    public init(schedules: [ScheduleSpec], oneOffs: [OneOffSpec] = [], records: [RecordSpec] = [], calendar: Calendar) {
        self.schedules = schedules
        self.oneOffs = oneOffs
        self.records = records
        self.calendar = .gregorian(in: calendar.timeZone)
    }

    // MARK: - Preguntas

    /// Los ayunos que tocan `interval`, ya resueltos y en orden de inicio.
    /// Incluye los de "Hoy no ayuno" (`isSkipped`).
    public func occurrences(in interval: DateInterval) -> [FastOccurrence] {
        resolved(from: interval.start, to: interval.end).filter { occurrence in
            let span = Self.span(of: occurrence)
            return span.start < interval.end && span.end > interval.start
        }
    }

    /// La fase en el instante `date`. Es la única función que decide si
    /// estás ayunando (D-026).
    public func phase(at date: Date) -> Phase {
        let all = resolved(from: date.addingTimeInterval(-Self.lookaround), to: date.addingTimeInterval(Self.lookaround))

        // 1. Ayunando. Si dos registros se enciman, gana el que empezó primero (D-027).
        let fasting = all.filter { !$0.isSkipped && $0.start <= date && ($0.end.map { date < $0 } ?? true) }
        if let current = fasting.min(by: { $0.start < $1.start }) {
            return current.isExtended ? .fastingExtended(current) : .fasting(current)
        }

        // 2. "Hoy no ayuno", durante las horas que habría durado.
        if let rest = all.first(where: { $0.isSkipped && $0.plannedStart <= date && date < $0.plannedEnd }) {
            return .restDay(rest)
        }

        // 3. Ventana: del fin del anterior al inicio del siguiente.
        guard let next = all.filter({ $0.start > date }).min(by: { $0.start < $1.start }) else {
            return .noSchedule
        }
        let previous = all
            .filter { Self.span(of: $0).end <= date }
            .max { Self.span(of: $0).end < Self.span(of: $1).end }
        return .window(until: next.start, after: previous)
    }

    /// Los próximos cambios de fase después de `date` (sin incluirlo), hasta
    /// `limit` y dentro de `transitionHorizon`. Los días de "Hoy no ayuno" no
    /// generan cambios, y un ayuno abierto no tiene fin todavía.
    public func transitions(after date: Date, limit: Int) -> [FastTransition] {
        guard limit > 0 else { return [] }
        var result: [FastTransition] = []
        for occurrence in resolved(from: date, to: date.addingTimeInterval(Self.transitionHorizon)) where !occurrence.isSkipped {
            if occurrence.start > date {
                result.append(FastTransition(date: occurrence.start, kind: .fastStarts, occurrence: occurrence))
            }
            if let end = occurrence.end, end > date {
                result.append(FastTransition(date: end, kind: .fastEnds, occurrence: occurrence))
            }
        }
        // A la misma hora, primero termina un ayuno y luego empieza el recortado.
        result.sort { ($0.date, $0.kind == .fastStarts ? 1 : 0) < ($1.date, $1.kind == .fastStarts ? 1 : 0) }
        return Array(result.prefix(limit))
    }

    // MARK: - Resolver

    /// Todas las ocurrencias alrededor de `from...to`, en orden de inicio,
    /// después de aplicar las reglas de PLAN §3.1.
    func resolved(from: Date, to: Date) -> [FastOccurrence] {
        // Un día de margen de cada lado: el ayuno que empezó ayer puede seguir
        // hoy y el de mañana puede recortarse con el de hoy.
        let firstDay = LocalDay(from, in: calendar).adding(days: -1)
        let lastDay = LocalDay(to, in: calendar).adding(days: 1)
        let window = DateInterval(start: from.addingTimeInterval(-86_400), end: max(from, to).addingTimeInterval(86_400))

        let byKey = Dictionary(records.map { ($0.slotKey, $0) }, uniquingKeysWith: { _, last in last })

        // 1. Planes de una vez, con sus registros encima ("Terminé antes" acorta lo que suprimen).
        let oneOffOccurrences = oneOffs.map { plan in
            let computed = oneOffOccurrence(plan)
            return byKey[computed.slotKey].map(Self.occurrence(from:)) ?? computed
        }

        // 2. Horarios de cada día, salvo los de antes de crear el horario y
        //    los que pisa un plan de una vez.
        var scheduled: [FastOccurrence] = []
        var day = firstDay
        while day <= lastDay {
            for schedule in schedules where schedule.isActive && schedule.weekdays.contains(weekday: day.weekday) {
                let computed = scheduleOccurrence(schedule, on: day)
                if let record = byKey[computed.slotKey] {
                    scheduled.append(Self.occurrence(from: record))
                } else if computed.start >= schedule.createdAt,
                          !oneOffOccurrences.contains(where: { !$0.isSkipped && Self.overlap(computed, $0) }) {
                    scheduled.append(computed)
                }
            }
            day = day.adding(days: 1)
        }

        // 3. Registros que ya no tienen ocurrencia calculada (el horario
        //    cambió, se borró o queda fuera de los días generados): la historia se queda.
        let present = Set((scheduled + oneOffOccurrences).map(\.slotKey))
        let orphans = records
            .filter { !present.contains($0.slotKey) }
            .map(Self.occurrence(from:))
            .filter { Self.span(of: $0).start < window.end && Self.span(of: $0).end > window.start }

        let sorted = (scheduled + oneOffOccurrences + orphans).sorted {
            ($0.start, $0.slotKey) < ($1.start, $1.slotKey)
        }
        return Self.trimOverlaps(sorted)
    }

    /// D-027: si un ayuno calculado empieza antes de que termine el anterior,
    /// gana el que empezó: el siguiente se recorta al fin del anterior, o
    /// desaparece si queda cubierto. Si el anterior está abierto ("Sigo
    /// ayunando"), lo absorbe. Lo asentado no se recorta: es historia.
    static func trimOverlaps(_ sorted: [FastOccurrence]) -> [FastOccurrence] {
        var result: [FastOccurrence] = []
        var latestEnd: Date?
        var openFastBefore = false
        for var occurrence in sorted {
            if occurrence.isSkipped {
                result.append(occurrence)
                continue
            }
            if occurrence.recordStatus == nil {
                if openFastBefore { continue }
                if let latestEnd, latestEnd > occurrence.start {
                    guard let end = occurrence.end, latestEnd < end else { continue }
                    occurrence.start = latestEnd
                    occurrence.plannedStart = latestEnd
                }
            }
            result.append(occurrence)
            if let end = occurrence.end {
                latestEnd = max(latestEnd ?? end, end)
            } else {
                openFastBefore = true
            }
        }
        return result
    }

    // MARK: - Ocurrencias

    /// El ayuno de `schedule` que empieza el día local `day`. El fin se
    /// calcula en hora de reloj (20:00 + 16 h = 12:00 del día siguiente), así
    /// que la noche del cambio de horario dura 15 o 17 h reales (D-006).
    func scheduleOccurrence(_ schedule: ScheduleSpec, on day: LocalDay) -> FastOccurrence {
        let start = day.date(atMinute: schedule.startMinuteOfDay, in: calendar)
        let total = schedule.startMinuteOfDay + schedule.fastingMinutes
        var end = day.adding(days: total / 1440).date(atMinute: total % 1440, in: calendar)
        if end <= start {
            // Solo pasaría con duraciones fuera de rango; se cae al tiempo real.
            end = start.addingTimeInterval(Double(schedule.fastingMinutes) * 60)
        }
        return FastOccurrence(
            slotKey: SlotKey.schedule(schedule.id, day: day),
            origin: .schedule(schedule.id),
            plannedStart: start,
            plannedEnd: end,
            start: start,
            end: end,
            recordStatus: nil,
            timeZoneID: calendar.timeZone.identifier
        )
    }

    /// Un plan de una vez dura tiempo real: 36 h son 36 h aunque haya cambio de horario.
    func oneOffOccurrence(_ plan: OneOffSpec) -> FastOccurrence {
        let end = plan.start.addingTimeInterval(Double(plan.durationMinutes) * 60)
        return FastOccurrence(
            slotKey: SlotKey.oneOff(plan.id),
            origin: .oneOff(plan.id),
            plannedStart: plan.start,
            plannedEnd: end,
            start: plan.start,
            end: end,
            recordStatus: nil,
            timeZoneID: calendar.timeZone.identifier
        )
    }

    /// Lo asentado convertido en ocurrencia efectiva:
    /// - "Hoy no ayuno" ocupa las horas del plan.
    /// - "Terminé antes" o el fin de unas horas extra: `actualEnd`.
    /// - "Sigo ayunando" sin fin todavía: abierto.
    /// - Si no, el inicio efectivo más la duración del plan, así "Empecé más
    ///   tarde" corre el fin (D-008).
    static func occurrence(from record: RecordSpec) -> FastOccurrence {
        let start = record.status == .skipped ? record.plannedStart : (record.actualStart ?? record.plannedStart)
        let end: Date?
        if record.status == .skipped {
            end = record.plannedEnd
        } else if let actualEnd = record.actualEnd {
            end = actualEnd
        } else if record.continuesPastPlan {
            end = nil
        } else {
            end = start.addingTimeInterval(record.plannedEnd.timeIntervalSince(record.plannedStart))
        }
        return FastOccurrence(
            slotKey: record.slotKey,
            origin: record.origin,
            plannedStart: record.plannedStart,
            plannedEnd: record.plannedEnd,
            start: start,
            end: end,
            recordStatus: record.status,
            timeZoneID: record.timeZoneID
        )
    }

    // MARK: - Utilidades

    /// El intervalo que ocupa una ocurrencia; abierto llega hasta el futuro lejano.
    static func span(of occurrence: FastOccurrence) -> DateInterval {
        let end = occurrence.end ?? .distantFuture
        return DateInterval(start: occurrence.start, end: max(occurrence.start, end))
    }

    static func overlap(_ lhs: FastOccurrence, _ rhs: FastOccurrence) -> Bool {
        let a = span(of: lhs), b = span(of: rhs)
        return a.start < b.end && b.start < a.end
    }
}
