#if DEBUG
import Foundation

/// Solo Debug: los estados en los que la pestaña Pruebas pone la app con un
/// toque (#93, D-079).
///
/// Cada estado es una receta pura: recibe la hora y da los comandos que lo
/// arman, cada uno con la hora del pasado en que lo habrías tocado. Los
/// corre `FastingCommands`, el mismo camino que usa la app. Aquí no se
/// guarda ni se publica nada.
///
/// Todos usan un ayuno de 16 h. Se mueve el inicio al pasado en lugar de
/// acortar el ayuno, así lo que se prueba es un ayuno normal.
public enum TestScenario: String, CaseIterable, Codable, Identifiable, Sendable {
    /// Ventana abierta: el ayuno empieza en 2 min.
    case fastSoon
    /// El ayuno empezó hace 2 min.
    case justStarted
    /// 8 de 16 h.
    case fasting
    /// Llega al hito de las 12 h en 2 min; después ya no queda otro antes de la meta.
    case milestoneSoon
    /// Faltan 25 min para la meta.
    case lastHour
    /// La ventana abre en 2 min.
    case windowSoon
    /// La meta se cumplió hace 10 min.
    case goal
    /// "Sigo ayunando" desde hace 100 min.
    case extra
    /// "Hoy no ayuno", 2 h después de la hora en que habría empezado.
    case rest
    /// 4 de 8 h de ventana.
    case window
    /// Horario recién creado: el primer ayuno empieza en 6 h.
    case first
    /// "Última llamada" en 2 min.
    case lastCallAlert
    /// "Tu ventana abre pronto" en 2 min.
    case windowSoonAlert
    /// Entre semana y fin de semana, con ayunos que terminaron de todas las
    /// formas: cumplidos, con horas extra, antes de la meta y sin ayunar.
    case twoSchedules
    /// Un mes sin abrir la app.
    case monthAway
    /// Base vacía: aparece el onboarding.
    case none

    public var id: String { rawValue }

    /// Un comando y la hora en que corre.
    public struct Step: Hashable, Sendable {
        public enum Action: Hashable, Sendable {
            case createSchedule(id: UUID, selection: DialSelection, name: String = "Pruebas", weekdays: Weekdays = .everyDay)
            /// Termina a la hora del paso.
            case endFast(slotKey: String)
            case continuePastPlan(slotKey: String)
            case skip(slotKey: String)
        }

        public var action: Action
        public var date: Date

        public init(_ action: Action, at date: Date) {
            self.action = action
            self.date = date
        }
    }

    public static let fastingMinutes = 16 * 60
    /// Días de historial antes del ayuno de la prueba.
    public static let historyDays = 7
    public static let monthAwayDays = 29
    /// Con dos horarios: alcanza para llenar la gráfica de 7 días y ver más de una semana.
    public static let twoSchedulesDays = 12

    /// Los comandos que dejan la app en este estado a las `now`, en orden.
    /// Ninguno queda en el futuro. Sin pasos, la base queda vacía.
    ///
    /// El horario va por minuto, así que "en 2 min" cae entre 2 y 3 min
    /// después de `now`. Si el inicio cae en la hora que se repite al terminar
    /// el horario de verano, el estado puede quedar corrido 1 h: el horario usa
    /// la primera vez de esa hora (`LocalDay.date(atMinute:in:)`).
    public func steps(now: Date, calendar: Calendar, scheduleID: UUID) -> [Step] {
        guard let fast = targetFast(now: now, calendar: calendar) else { return [] }
        if self == .twoSchedules { return twoSchedulesSteps(last: fast, calendar: calendar, scheduleID: scheduleID) }
        let selection = DialSelection(startMinute: fast.startMinute, durationMinutes: Self.fastingMinutes)
        let created: Date
        switch self {
        case .first:
            created = now
        default:
            // Una hora antes de su primer ayuno: así ese ayuno sí cuenta.
            let days = self == .monthAway ? Self.monthAwayDays : Self.historyDays
            created = fast.day.adding(days: -days).date(atMinute: fast.startMinute, in: calendar).addingTimeInterval(-3600)
        }
        var steps = [Step(.createSchedule(id: scheduleID, selection: selection), at: created)]

        let slotKey = SlotKey.schedule(scheduleID, day: fast.day)
        switch self {
        case .extra:
            // 10 min antes de la meta, como cuando lo decides a tiempo.
            steps.append(Step(.continuePastPlan(slotKey: slotKey), at: now.addingTimeInterval(-110 * 60)))
        case .rest:
            steps.append(Step(.skip(slotKey: slotKey), at: now.addingTimeInterval(-130 * 60)))
        default:
            break
        }
        return steps
    }

    /// El id del segundo horario de `twoSchedules`: sale del primero, para
    /// que quien arma el estado sepa cuáles son los dos.
    public static func secondScheduleID(for id: UUID) -> UUID {
        var bytes = id.uuid
        bytes.15 ^= 1
        return UUID(uuid: bytes)
    }

    /// Entre semana 16 h; en fin de semana 14 h, una hora más tarde. El último
    /// ayuno (`last`) terminó hace 4 o 5 h según el día: siempre es ventana.
    private func twoSchedulesSteps(last: (day: LocalDay, startMinute: Int), calendar: Calendar, scheduleID: UUID) -> [Step] {
        let calendar = Calendar.gregorian(in: calendar.timeZone)
        let week = DialSelection(startMinute: last.startMinute, durationMinutes: Self.fastingMinutes)
        let weekend = DialSelection(startMinute: DialGeometry.normalized(last.startMinute + 60), durationMinutes: 14 * 60)
        let secondID = Self.secondScheduleID(for: scheduleID)
        let created = last.day.adding(days: -Self.twoSchedulesDays).date(atMinute: 0, in: calendar)
        var steps = [
            Step(.createSchedule(id: scheduleID, selection: week, name: "Entre semana", weekdays: .weekdays), at: created),
            Step(.createSchedule(id: secondID, selection: weekend, name: "Fin de semana", weekdays: .weekend), at: created),
        ]
        /// El ayuno que empezó `days` días antes del último: su llave y su meta.
        func fast(_ days: Int) -> (slotKey: String, goal: Date) {
            let day = last.day.adding(days: -days)
            let isWeekend = Weekdays.weekend.contains(weekday: day.weekday)
            let selection = isWeekend ? weekend : week
            let end = selection.startMinute + selection.durationMinutes
            let goal = day.adding(days: end / DialGeometry.minutesPerDay).date(atMinute: end % DialGeometry.minutesPerDay, in: calendar)
            return (SlotKey.schedule(isWeekend ? secondID : scheduleID, day: day), goal)
        }
        func extra(_ days: Int, minutes: Double) {
            let fast = fast(days)
            steps.append(Step(.continuePastPlan(slotKey: fast.slotKey), at: fast.goal.addingTimeInterval(-600)))
            steps.append(Step(.endFast(slotKey: fast.slotKey), at: fast.goal.addingTimeInterval(minutes * 60)))
        }
        func early(_ days: Int, minutes: Double) {
            let fast = fast(days)
            steps.append(Step(.endFast(slotKey: fast.slotKey), at: fast.goal.addingTimeInterval(-minutes * 60)))
        }
        // Del más viejo al más nuevo. Hay dos terminados antes a tres días de
        // distancia: al menos uno cae entre semana, cerca de la línea de meta.
        early(9, minutes: 60)
        extra(7, minutes: 24)
        early(5, minutes: 100)
        let skipped = fast(3)
        steps.append(Step(.skip(slotKey: skipped.slotKey), at: skipped.goal.addingTimeInterval(-3600)))
        early(2, minutes: 138)
        extra(1, minutes: 100)
        return steps
    }

    /// A qué hora de reloj empieza el ayuno de la prueba y qué día.
    private func targetFast(now: Date, calendar: Calendar) -> (day: LocalDay, startMinute: Int)? {
        let calendar = Calendar.gregorian(in: calendar.timeZone)
        /// El minuto de `now`, sin segundos, más `minutes`.
        func clock(_ minutes: Int) -> (day: LocalDay, minute: Int) {
            let date = now.addingTimeInterval(Double(minutes) * 60)
            let parts = calendar.dateComponents([.hour, .minute], from: date)
            return (LocalDay(date, in: calendar), (parts.hour ?? 0) * 60 + (parts.minute ?? 0))
        }
        func starting(in minutes: Int) -> (day: LocalDay, startMinute: Int) {
            let start = clock(minutes)
            return (start.day, start.minute)
        }
        // Se cuenta hacia atrás en hora de reloj, igual que la línea de
        // tiempo: la noche del cambio de horario el fin cae donde debe.
        func ending(in minutes: Int) -> (day: LocalDay, startMinute: Int) {
            let end = clock(minutes)
            let start = end.minute - Self.fastingMinutes
            return start >= 0 ? (end.day, start) : (end.day.adding(days: -1), start + DialGeometry.minutesPerDay)
        }

        switch self {
        case .fastSoon: return starting(in: 3)
        case .justStarted: return starting(in: -2)
        case .fasting: return starting(in: -8 * 60)
        case .milestoneSoon: return starting(in: -12 * 60 + 3)
        case .lastHour: return ending(in: 25)
        case .windowSoon: return ending(in: 3)
        case .goal: return ending(in: -10)
        case .extra: return ending(in: -100)
        case .rest: return starting(in: -2 * 60)
        case .window, .monthAway, .twoSchedules: return ending(in: -4 * 60)
        case .first: return starting(in: 6 * 60)
        case .lastCallAlert: return starting(in: 33)
        case .windowSoonAlert: return ending(in: 33)
        case .none: return nil
        }
    }
}

extension TodayState {
    /// Solo Debug: a qué hora cambia lo que se ve, para la pestaña Pruebas.
    /// `nil` en horas extra (cambia cuando terminas) y sin horario.
    public var nextChange: Date? {
        switch status {
        case .fasting(let goal, _, _): goal
        case .goalReached(_, let until), .window(let until), .restDay(let until): until
        case .firstFast(let start): start
        case .extraHours, .noSchedule: nil
        }
    }
}
#endif
