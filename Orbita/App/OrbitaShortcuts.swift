import AppIntents
import OrbitaIntents

/// Los atajos que Órbita trae listos para Siri, Spotlight y la app Atajos
/// (#25, PLAN §7.5) [Docs Apple: `AppShortcutsProvider`, iOS 16].
///
/// Vive en el target de la app: cada app tiene un solo proveedor, y que pueda
/// estar en un paquete no está verificado. Cada frase lleva el nombre de la
/// app, que Siri exige para no chocar con otras apps. Las frases en inglés
/// van en `AppShortcuts.xcstrings`.
///
/// `LogWater(ml:)` llega con el agua en #35.
struct OrbitaShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: EndFastNowIntent(),
            phrases: [
                "Termina mi ayuno en \(.applicationName)",
                "Terminar el ayuno en \(.applicationName)",
            ],
            shortTitle: "Terminar el ayuno",
            systemImageName: "stop.circle"
        )
        AppShortcut(
            intent: StartedLateIntent(),
            phrases: [
                "Empecé más tarde en \(.applicationName)",
                "Ya empecé mi ayuno en \(.applicationName)",
            ],
            shortTitle: "Empecé más tarde",
            systemImageName: "clock.arrow.circlepath"
        )
        AppShortcut(
            intent: SkipTodayIntent(),
            phrases: [
                "Hoy no ayuno en \(.applicationName)",
                "Descanso de ayuno hoy en \(.applicationName)",
            ],
            shortTitle: "Hoy no ayuno",
            systemImageName: "moon.zzz"
        )
        AppShortcut(
            intent: ShowFastLiveActivityIntent(),
            phrases: [
                "Muestra mi ayuno en \(.applicationName)",
                "Mostrar la Live Activity de \(.applicationName)",
            ],
            shortTitle: "Mostrar el ayuno",
            systemImageName: "rectangle.badge.checkmark"
        )
    }

    static let shortcutTileColor: ShortcutTileColor = .navy
}
