#if os(iOS)
import AppIntents

/// Las pantallas que un control o un atajo pueden abrir (#26, D-078). Un
/// `OpenIntent` necesita un destino que sea `AppEnum` o `AppEntity`
/// [Docs Apple: `OpenIntent`].
public enum OrbitaScreen: String, AppEnum, Sendable {
    /// La pestaña Ayuno, con los ajustes del día.
    case fasting

    public static let typeDisplayRepresentation: TypeDisplayRepresentation = "Pantalla de Órbita"
    public static let caseDisplayRepresentations: [OrbitaScreen: DisplayRepresentation] = [
        .fasting: "Ayuno",
    ]
}

/// Abre la app en la pestaña Ayuno: lo usa el control "Ayuno" del Centro de
/// Control (#26). Es `OpenIntent`, así que el sistema abre la app antes de
/// correrlo [Docs Apple: `OpenIntent.openAppWhenRun`]. Apple pide que esté en
/// la app y en la extensión: `OrbitaIntents` está en las dos.
public struct OpenFastingIntent: OpenIntent {
    public static let title: LocalizedStringResource = "Abrir el ayuno"
    public static let isDiscoverable = false

    @Parameter(title: "Pantalla", default: .fasting)
    public var target: OrbitaScreen

    @Dependency(default: UnregisteredIntentHost() as any IntentHost)
    private var host: any IntentHost

    public init() {}

    public func perform() async throws -> some IntentResult {
        await host.open(target)
        IntentLog.record("OpenFasting", mode: systemContext.currentMode.debugDescription, reply: target.rawValue)
        return .result()
    }
}
#endif
