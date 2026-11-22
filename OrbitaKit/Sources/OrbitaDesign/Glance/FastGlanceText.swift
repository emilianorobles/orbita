import Foundation

/// Los textos y el símbolo de cada estado, ya traducidos (String Catalog de
/// `OrbitaDesign`). Los usan los widgets (#23, D-075) y el control del Centro
/// de Control (#26, D-078): así los dos dicen siempre lo mismo.
extension FastGlance {
    /// Qué está pasando: "Ayunando", "Ventana abierta"...
    public var title: String {
        switch kind {
        case .fasting: String(localized: "Ayunando", bundle: .module)
        case .extraHours: String(localized: "Horas extra", bundle: .module)
        case .goalReached: String(localized: "Ayuno cumplido", bundle: .module)
        case .window: String(localized: "Ventana abierta", bundle: .module)
        case .firstFast: String(localized: "Tu primer ayuno", bundle: .module)
        case .restDay: String(localized: "Hoy no ayunas", bundle: .module)
        case .noSchedule: String(localized: "Sin horario activo", bundle: .module)
        case .needsApp: String(localized: "Órbita", bundle: .module)
        }
    }

    /// Cuándo cambia, dicho a las `now`: "Ventana a las 12:00", "Ayuno
    /// mañana a las 20:00". Es una hora fija, no una cuenta: en el control,
    /// que no tiene línea de tiempo, sigue siendo cierta aunque se quede sin
    /// recargar (D-078).
    public func detail(now: Date) -> String? {
        let when = target.map { GlanceFormat.when($0, now: now) }
        switch (kind, when) {
        case (.fasting, let when?): return String(localized: "Ventana \(when)", bundle: .module)
        case (.extraHours, _):
            return String(localized: "Meta de \(GlanceFormat.duration(plannedDuration ?? 0)) cumplida", bundle: .module)
        case (.goalReached, let when?), (.window, let when?): return String(localized: "Ayuno \(when)", bundle: .module)
        case (.firstFast, let when?): return String(localized: "Empieza \(when)", bundle: .module)
        case (.restDay, let when?): return String(localized: "Siguiente ayuno \(when)", bundle: .module)
        case (.noSchedule, _): return String(localized: "Activa un horario en Órbita", bundle: .module)
        case (.needsApp, _): return String(localized: "Abre Órbita para empezar", bundle: .module)
        default: return nil
        }
    }

    /// El símbolo del estado (SF Symbols): luna ayunando, sol en la ventana.
    public var symbolName: String {
        switch kind {
        case .fasting: "moon.fill"
        case .extraHours: "moon.stars.fill"
        case .goalReached, .window, .firstFast: "sun.max.fill"
        case .restDay: "moon.zzz.fill"
        case .noSchedule: "calendar.badge.plus"
        case .needsApp: "circle.dotted"
        }
    }

    /// El tinte del estado: lila ayunando y en descanso, ámbar en la ventana.
    /// El control lo usa en su ícono [Docs Apple: `tint(_:)` en controles].
    public var accent: ColorToken {
        switch kind {
        case .fasting, .extraHours, .restDay: .fast
        case .goalReached, .window, .firstFast: .window
        case .noSchedule, .needsApp: .inkSecondary
        }
    }
}
