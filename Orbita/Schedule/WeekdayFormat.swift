import Foundation
import OrbitaCore

/// Los días de la semana como los escribe el sistema, en el orden de tu
/// calendario (lunes primero en México, domingo primero en Estados Unidos).
/// Los nombres vienen de `Calendar`, así que no van en el String Catalog.
enum WeekdayFormat {
    /// Los 7 días (1 = domingo ... 7 = sábado) empezando por el primero de la semana.
    static func ordered(calendar: Calendar = .current) -> [Int] {
        (0..<7).map { (calendar.firstWeekday - 1 + $0) % 7 + 1 }
    }

    /// "L", "M", "X"...: la letra de cada día.
    static func letter(_ weekday: Int, calendar: Calendar = .current) -> String {
        calendar.veryShortStandaloneWeekdaySymbols[weekday - 1]
    }

    /// "lunes", "martes"...
    static func name(_ weekday: Int, calendar: Calendar = .current) -> String {
        calendar.standaloneWeekdaySymbols[weekday - 1]
    }

    /// "lunes, martes y viernes", en el orden de la semana.
    static func list(_ days: Weekdays, calendar: Calendar = .current) -> String {
        ordered(calendar: calendar)
            .filter { days.contains(weekday: $0) }
            .map { name($0, calendar: calendar) }
            .formatted(.list(type: .and))
    }
}
