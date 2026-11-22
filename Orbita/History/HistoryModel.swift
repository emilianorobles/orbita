import Foundation
import Observation
import OrbitaCore
import OrbitaData

/// Los datos del historial (#20) y sus acciones. Después de cada cambio lee
/// la base, avisa a Hoy y pide publicar (#22, D-074). Ninguna vista publica
/// nada (PLAN §7.1).
@Observable
final class HistoryModel {
    /// El periodo de la gráfica.
    enum Period: Int, CaseIterable, Identifiable, Hashable {
        case week = 7
        case month = 30

        var id: Int { rawValue }
    }

    /// Los ayunos terminados, del más nuevo al más viejo.
    private(set) var fasts: [PastFast] = []
    /// Las semanas del historial, ya agrupadas.
    private(set) var weeks: [HistoryWeek] = []
    private(set) var notes: [String: String] = [:]
    /// El nombre de cada horario, para el detalle ("Entre semana").
    private(set) var scheduleNames: [UUID: String] = [:]
    private(set) var isLoaded = false
    /// Mientras corre una acción, sus botones se desactivan.
    private(set) var isWorking = false
    /// Una acción falló: se muestra un aviso.
    var actionFailed = false
    var period: Period = .week
    /// El día de hoy al leer: la gráfica termina aquí.
    private(set) var today = LocalDay(.now, in: TimeZone.current)

    /// Hoy y Ayuno leen la misma línea de tiempo: corregir el último ayuno
    /// puede cambiar lo que muestran.
    private let todayModel: TodayModel

    init(today: TodayModel) {
        todayModel = today
    }

    var summary: HistorySummary {
        FastHistory.summary(fasts, days: period.rawValue, endingOn: today)
    }

    func fast(_ id: String) -> PastFast? {
        fasts.first { $0.id == id }
    }

    func load() async {
        defer { isLoaded = true }
        let now = Moment.current()
        today = LocalDay(now.date, in: now.timeZone)
        #if DEBUG
        if HistoryDemo.isOn {
            if !isLoaded { apply(HistoryDemo.records(now: now.date), schedules: HistoryDemo.schedules) }
            return
        }
        #endif
        guard let commands = LocalStore.commands else { return }
        // Asentar primero: lo que acaba de terminar ya es historia (D-023).
        _ = try? await commands.settle(now: now)
        guard let records = try? await commands.history(now: now) else { return }
        apply(records, schedules: (try? await commands.schedules()) ?? [])
    }

    private func apply(_ records: [HistoryRecord], schedules: [ScheduleSummary]) {
        fasts = FastHistory.pastFasts(records.map(\.spec))
        weeks = FastHistory.weeks(fasts, firstWeekday: Calendar.current.firstWeekday)
        notes = Dictionary(records.compactMap { record in record.note.map { (record.spec.slotKey, $0) } }) { first, _ in first }
        scheduleNames = Dictionary(schedules.map { ($0.id, $0.name) }) { first, _ in first }
    }

    // MARK: - Acciones

    /// Entre qué horas se puede corregir ese ayuno; `nil` si no se puede.
    func editLimits(for slotKey: String) async -> PastFastEdit.Limits? {
        #if DEBUG
        if HistoryDemo.isOn, let fast = fast(slotKey) {
            return PastFastEdit.limits(for: HistoryDemo.spec(of: fast), nextStart: nil, now: .now)
        }
        #endif
        return try? await LocalStore.commands?.editLimits(slotKey: slotKey, now: .current())
    }

    /// Corrige el inicio y el fin de un ayuno que ya terminó.
    func edit(_ slotKey: String, start: Date, end: Date) async {
        await run { try await $0.editFast(slotKey: slotKey, start: start, end: end, now: .current(), commandID: UUID()) }
    }

    /// "No ayuné": queda como día sin ayuno (D-040).
    func markNotFasted(_ slotKey: String) async {
        await run { try await $0.markNotFasted(slotKey: slotKey, now: .current(), commandID: UUID()) }
    }

    /// "Sí ayuné": deshace "No ayuné".
    func markFasted(_ slotKey: String) async {
        await run { try await $0.markFasted(slotKey: slotKey, now: .current(), commandID: UUID()) }
    }

    func setNote(_ slotKey: String, _ text: String) async {
        await run { try await $0.setNote(slotKey: slotKey, note: text, now: .current(), commandID: UUID()) }
    }

    private func run(_ command: (FastingCommands) async throws -> FastCommandOutcome) async {
        guard !isWorking else { return }
        #if DEBUG
        if HistoryDemo.isOn { return }
        #endif
        guard let commands = LocalStore.commands else {
            actionFailed = true
            return
        }
        isWorking = true
        actionFailed = false
        do {
            _ = try await command(commands)
        } catch {
            actionFailed = true
        }
        await load()
        await todayModel.load()
        isWorking = false
        Task { await StatePublisher.publish(.command) }
    }
}

#if DEBUG
/// Solo Debug: `ORBITA_HISTORY=<pantalla>` abre el historial al iniciar
/// (`list`, `detail` o `empty`) y `ORBITA_HISTORY_DEMO` llena tres semanas
/// de ayunos falsos sin tocar la base, para revisarlo en el simulador.
enum HistoryDemo {
    static var requested: String? { ProcessInfo.processInfo.environment["ORBITA_HISTORY"] }
    static var isOn: Bool {
        ProcessInfo.processInfo.environment["ORBITA_HISTORY_DEMO"] != nil || requested == "empty"
    }

    static let scheduleID = UUID(uuidString: "00000000-0000-0000-0000-00000000D1A1")!
    static let schedules = [ScheduleSummary(name: "Entre semana", spec: ScheduleSpec(id: scheduleID, startMinuteOfDay: 20 * 60, fastingMinutes: 16 * 60))]

    /// Veinte ayunos de 20:00 a 12:00 que terminan de ayer hacia atrás, con
    /// horas extra, terminados antes, un día sin ayuno y una nota.
    static func records(now: Date) -> [HistoryRecord] {
        guard requested != "empty" else { return [] }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: now)
        // Minutos de más (+) o de menos (-) respecto a las 16 h, por día hacia atrás.
        let shape: [Int?] = [100, 0, -138, 24, 126, 0, 6, nil, 0, 40, -60, 0, 90, 0, 12, -200, 0, 30, 0, 0]
        return shape.enumerated().compactMap { offset, minutes -> HistoryRecord? in
            guard let end = calendar.date(byAdding: .day, value: -(offset + 1), to: today),
                  let plannedEnd = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: end) else { return nil }
            let plannedStart = plannedEnd.addingTimeInterval(-16 * 3600)
            let key = "demo-\(offset)"
            let status: FastRecordStatus
            var actualEnd: Date?
            var continues = false
            switch minutes {
            case nil:
                status = .skipped
            case let extra? where extra > 0:
                status = .completed
                actualEnd = plannedEnd.addingTimeInterval(Double(extra) * 60)
                continues = true
            case let short? where short < 0:
                status = .endedEarly
                actualEnd = plannedEnd.addingTimeInterval(Double(short) * 60)
            default:
                status = .completed
            }
            let spec = RecordSpec(
                slotKey: key,
                origin: .schedule(scheduleID),
                plannedStart: plannedStart,
                plannedEnd: plannedEnd,
                actualEnd: actualEnd,
                status: status,
                continuesPastPlan: continues,
                timeZoneID: TimeZone.current.identifier
            )
            return HistoryRecord(spec: spec, note: offset == 2 ? "Dormí mal, pero aguanté bien con agua y café negro en la mañana." : nil)
        }
    }

    static func spec(of fast: PastFast) -> RecordSpec {
        let occurrence = fast.occurrence
        return RecordSpec(
            slotKey: occurrence.slotKey,
            origin: occurrence.origin,
            plannedStart: occurrence.plannedStart,
            plannedEnd: occurrence.plannedEnd,
            actualStart: occurrence.start == occurrence.plannedStart ? nil : occurrence.start,
            actualEnd: fast.outcome == .completed ? nil : occurrence.end,
            status: occurrence.recordStatus ?? .completed,
            continuesPastPlan: fast.outcome == .extra,
            timeZoneID: occurrence.timeZoneID
        )
    }
}
#endif
