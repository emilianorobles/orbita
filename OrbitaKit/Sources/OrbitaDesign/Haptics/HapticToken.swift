/// Plataforma donde suena una háptica.
public enum HapticPlatform: Sendable, CaseIterable {
    case phone, watch

    public static var current: HapticPlatform {
        #if os(watchOS)
        .watch
        #else
        .phone
        #endif
    }
}

/// Patrón de vibración, sin depender de SwiftUI. Cada uno corresponde a un
/// `SensoryFeedback` (iOS 17, watchOS 10) [Docs Apple].
public enum HapticPattern: String, Sendable, Hashable {
    case selection, impactSoft, success, error, increase, decrease, start, stop
}

/// Tokens de háptica con significado fijo (PLAN §9.2, D-038, D-056).
/// Una sola API en iPhone y watch: `sensoryFeedback`. Nunca generadores de
/// UIKit (en la app vieja apagaron la háptica del dial). Core Haptics solo en
/// la respiración (#19).
public enum HapticToken: String, Sendable, CaseIterable {
    /// Arrastrar el dial: cada 5 min en iPhone, cada hora en el watch (lo decide quien llama).
    case dialStep
    /// Registrar agua, comida o peso.
    case logged
    /// Cruzar la meta del ayuno y la celebración.
    case goalReached
    /// Empieza el ayuno. En iPhone lo avisa el sistema (notificación).
    case phaseStart
    /// Abre la ventana. En iPhone lo avisa el sistema (notificación).
    case phaseEnd
    /// Respiración: empieza a inhalar.
    case breathInhale
    /// Respiración: empieza a exhalar.
    case breathExhale
    /// Subir de nivel o desbloquear un logro.
    case levelUp
    /// Error: sin red, sin clave.
    case error

    /// Patrón en cada plataforma; `nil` si ahí no vibra.
    public func pattern(on platform: HapticPlatform) -> HapticPattern? {
        switch (self, platform) {
        case (.dialStep, _): .selection
        case (.logged, .phone): .impactSoft
        case (.logged, .watch): .selection
        case (.goalReached, .phone): .success
        case (.goalReached, .watch): .increase
        case (.phaseStart, .phone), (.phaseEnd, .phone): nil
        case (.phaseStart, .watch): .start
        case (.phaseEnd, .watch): .stop
        case (.breathInhale, .phone), (.breathExhale, .phone): .impactSoft
        case (.breathInhale, .watch): .increase
        case (.breathExhale, .watch): .decrease
        case (.levelUp, _): .success
        case (.error, _): .error
        }
    }
}

/// Interruptor global de la háptica (brief I.5: "Todo se puede apagar").
/// Vive en `UserDefaults` estándar; pasa al App Group cuando el watch o
/// Ajustes lo necesiten (#52, #55).
public enum HapticsPreference {
    public static let key = "orbita.haptics.enabled"
    public static let defaultValue = true
}
