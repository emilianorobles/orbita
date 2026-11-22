import Foundation
import OrbitaCore
import OrbitaDesign
import SwiftUI

/// Textos de fechas y duraciones del historial. Cada ayuno se muestra en la
/// zona horaria donde pasó (D-059): un ayuno de las 20:00 en Madrid sigue
/// diciendo 20:00 aunque lo veas de regreso en México.
enum HistoryFormat {
    /// "20:00" o "8:00 p.m." según la región.
    static func time(_ date: Date, in zone: TimeZone) -> String {
        date.formatted(Date.FormatStyle(date: .omitted, time: .shortened, timeZone: zone))
    }

    /// "sáb 20:00".
    static func weekdayTime(_ date: Date, in zone: TimeZone) -> String {
        date.formatted(Date.FormatStyle(timeZone: zone).weekday(.abbreviated).hour().minute())
    }

    /// "Dom 8": el día al que cuenta un ayuno, como título de su fila.
    static func dayTitle(_ day: LocalDay) -> String {
        noon(of: day).formatted(sentence.weekday(.abbreviated).day())
    }

    /// "Jueves 5 nov": el día en el detalle.
    static func dayLong(_ day: LocalDay) -> String {
        noon(of: day).formatted(sentence.weekday(.wide).day().month(.abbreviated))
    }

    /// "L", "M"...: la letra del día bajo cada barra.
    static func weekdayLetter(_ day: LocalDay) -> String {
        noon(of: day).formatted(Date.FormatStyle(timeZone: .gmt).weekday(.narrow))
    }

    /// "8": el número del día bajo las barras de 30 días.
    static func dayNumber(_ day: LocalDay) -> String {
        noon(of: day).formatted(Date.FormatStyle(timeZone: .gmt).day())
    }

    /// "2 a 8 nov" (o "Nov 2 to 8"): las fechas de una semana o un periodo.
    static func range(_ first: LocalDay, _ last: LocalDay) -> String {
        let style = Date.IntervalFormatStyle(timeZone: .gmt).day().month(.abbreviated)
        return (noon(of: first)..<noon(of: last)).formatted(style)
    }

    /// "16 h 24 min".
    static func duration(_ seconds: TimeInterval) -> String {
        DialFormat.duration(minutes: Int((seconds / 60).rounded(.down)), width: .abbreviated)
    }

    /// "16.3" (o "16,3"): horas con un decimal.
    static func hours(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(1)))
    }

    /// "85 %".
    static func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(0)))
    }

    /// Cómo terminó, para la fila y para VoiceOver.
    static func outcome(_ fast: PastFast) -> Text {
        switch fast.outcome {
        case .completed:
            Text("Cumplido")
        case .extra:
            Text("\(duration(fast.extra)) extra")
        case .endedEarly:
            Text("Terminado antes · \(percent(fast.completion ?? 0))")
        case .notFasted:
            Text("No ayunaste")
        }
    }

    // Un `LocalDay` no tiene hora ni zona: se pinta su mediodía en GMT, que
    // siempre cae en ese mismo día.
    private static func noon(of day: LocalDay) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return day.date(atMinute: 12 * 60, in: calendar)
    }

    /// Con mayúscula al principio, como empieza una frase.
    private static var sentence: Date.FormatStyle {
        Date.FormatStyle(timeZone: .gmt, capitalizationContext: .beginningOfSentence)
    }
}
