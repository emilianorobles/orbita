#if os(iOS)
import ActivityKit
import AppIntents
import OrbitaSurface

/// El botón "Listo" de la Live Activity desactualizada (D-031, D-076): la
/// termina sin abrir la app. El sistema no la quita sola al desactualizarse
/// (S1) y el refresco en segundo plano llega cuando iOS quiere (D-061).
///
/// Es un `LiveActivityIntent`: "the system launches your app process without
/// opening the app, performs the intent" [Docs Apple: `LiveActivityIntent`].
/// Vive en `OrbitaIntents`, que enlazan la app y la extensión: la extensión
/// dibuja el botón y la app lo ejecuta. Desde Xcode 26 los intents de un
/// paquete se descubren sin `AppIntentsPackage` [Por verificar en device: que
/// el botón responda con la app cerrada].
public struct EndFastActivityIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Quitar la Live Activity del ayuno"
    public static let isDiscoverable = false

    /// El `id` de la actividad que se termina.
    @Parameter(title: "Actividad")
    public var activityID: String

    public init() {}

    public init(activityID: String) {
        self.activityID = activityID
    }

    public func perform() async throws -> some IntentResult {
        for activity in Activity<FastActivityAttributes>.activities where activity.id == activityID {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        return .result()
    }
}
#endif
