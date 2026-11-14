import Foundation
import OrbitaCore

/// Datos fijos para las pruebas de OrbitaData. Ninguna prueba usa la hora
/// real: todas las fechas se arman aquí (PLAN §13).
enum Fixture {
    static let mexico = zone("America/Mexico_City")   // UTC-6 todo el año
    static let madrid = zone("Europe/Madrid")         // UTC+1 en noviembre

    static let scheduleID = UUID(uuidString: "00000000-0000-0000-0000-0000000000A1")!

    /// Lunes 9 de noviembre de 2026: un día común, sin cambios de horario.
    static let monday = LocalDay(year: 2026, month: 11, day: 9)

    static func zone(_ identifier: String) -> TimeZone {
        guard let zone = TimeZone(identifier: identifier) else { fatalError("Zona desconocida \(identifier)") }
        return zone
    }

    /// Un instante a una hora de reloj en `zone`.
    static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0, in zone: TimeZone = mexico) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        guard let date = calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)) else {
            fatalError("Fecha inválida")
        }
        return date
    }
}
