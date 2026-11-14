import Foundation

/// Un día del calendario como "año, mes, día", sin hora ni zona (D-025).
///
/// Un `Date` es un instante: "la medianoche del 9" en otra zona horaria cae
/// el 8 o el 10. Un `LocalDay` siempre es "el 9", y por eso las rachas y el
/// día de crédito se guardan así. Siempre es del calendario gregoriano.
public struct LocalDay: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    /// El día local en que cae `date` según la zona de `calendar`.
    public init(_ date: Date, in calendar: Calendar) {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        self.init(year: parts.year ?? 0, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    /// El día local en que cae `date` en `timeZone`.
    public init(_ date: Date, in timeZone: TimeZone) {
        self.init(date, in: Calendar.gregorian(in: timeZone))
    }

    /// Día de la semana como en `Calendar`: 1 es domingo y 7 es sábado.
    /// No depende de ninguna zona: el 9 de noviembre es lunes en todas.
    public var weekday: Int {
        Self.utc.component(.weekday, from: utcNoon)
    }

    /// El día que está `days` días después (o antes, si es negativo).
    /// Se cuenta en UTC para que el horario de verano no lo mueva.
    public func adding(days: Int) -> LocalDay {
        let moved = Self.utc.date(byAdding: .day, value: days, to: utcNoon) ?? utcNoon
        return LocalDay(moved, in: Self.utc)
    }

    /// Días de `self` a `other` (positivo si `other` es después).
    public func days(to other: LocalDay) -> Int {
        Self.utc.dateComponents([.day], from: utcNoon, to: other.utcNoon).day ?? 0
    }

    /// El instante en que este día marca `minuteOfDay` en el reloj de
    /// `calendar`. Si esa hora no existe (el salto de primavera), se recorre
    /// lo que dura el salto: 02:30 pasa a 03:30. Si se repite (otoño), usa la
    /// primera vez. Es lo que hace `Calendar.date(from:)` (probado en los tests).
    public func date(atMinute minuteOfDay: Int, in calendar: Calendar) -> Date {
        let parts = DateComponents(
            year: year, month: month, day: day,
            hour: minuteOfDay / 60, minute: minuteOfDay % 60
        )
        return calendar.date(from: parts) ?? utcNoon
    }

    public static func < (lhs: LocalDay, rhs: LocalDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    /// `20261109`: el mismo día como un entero que se ordena solo. Así se
    /// guarda en la base (D-065), porque los filtros de SwiftData trabajan
    /// bien con números y no con structs propios.
    public var key: Int { year * 10_000 + month * 100 + day }

    /// El día de una llave `20261109`; `nil` si no es una fecha válida.
    public init?(key: Int) {
        let year = key / 10_000, month = key / 100 % 100, day = key % 100
        guard (1...12).contains(month), (1...31).contains(day), year > 0 else { return nil }
        let candidate = LocalDay(year: year, month: month, day: day)
        // Descarta días que no existen, como el 31 de noviembre.
        guard candidate.adding(days: 0) == candidate else { return nil }
        self = candidate
    }

    /// `2026-11-09`. Es parte de las llaves `slotKey`, así que no cambia.
    public var description: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    // Mediodía UTC: lejos de cualquier medianoche, sirve para contar días.
    private var utcNoon: Date {
        Self.utc.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? .distantPast
    }

    private static let utc = Calendar.gregorian(in: TimeZone(identifier: "UTC") ?? .gmt)
}

extension Calendar {
    /// Calendario gregoriano en `timeZone`. El núcleo siempre trabaja con el
    /// gregoriano aunque el teléfono use otro (budista, japonés...): los
    /// `LocalDay` y las llaves deben ser iguales en cualquier aparato.
    static func gregorian(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}
