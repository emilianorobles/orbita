#if os(iOS)
import AppIntents
import Foundation
import OrbitaCore

// Los ajustes del ayuno fuera de la app: Atajos, Siri y, con #26, el Centro
// de Control (PLAN §7.5, D-029, D-077).
//
// Todos son `LiveActivityIntent` aunque solo uno pide una actividad: los
// cuatro cambian la Live Activity (la pasada de `StatePublisher` la termina,
// la actualiza o pide otra) y con ese protocolo "the system runs the app
// intent in the app's process" desde un widget o una Live Activity [Docs
// Apple: "Adding interactivity to widgets and Live Activities"]. Un
// `AppIntent` normal correría en la extensión, donde no hay publicador.
//
// `supportedModes = .background`: corren sin abrir la app (iOS 26) [Docs
// Apple: `supportedModes`].
//
// No piden confirmación, igual que las acciones de los avisos (D-072): un
// botón no puede mostrarla y todo se corrige después en Historial (D-065).

/// "Terminar el ayuno": antes de la meta o al acabar las horas extra.
public struct EndFastNowIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Terminar el ayuno"
    public static let description = IntentDescription("Termina tu ayuno a esta hora. Lo puedes corregir después en Historial.")
    public static var supportedModes: IntentModes { .background }

    @Dependency(default: UnregisteredIntentHost() as any IntentHost)
    private var host: any IntentHost

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let reply = await host.adjust(.endNow)
        IntentLog.record("EndFastNow", mode: systemContext.currentMode.debugDescription, reply: reply)
        return .result(dialog: IntentDialog(LocalizedStringResource(String.LocalizationValue(reply))))
    }
}

/// "Empecé más tarde": el inicio real del ayuno de hoy.
public struct StartedLateIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Empecé más tarde"
    public static let description = IntentDescription("Mueve el inicio de tu ayuno a la hora en que empezaste. Si no das una hora, es ahora.")
    public static var supportedModes: IntentModes { .background }

    /// Sin hora, es ahora: Siri no la pregunta.
    @Parameter(title: "Hora de inicio")
    public var start: Date?

    @Dependency(default: UnregisteredIntentHost() as any IntentHost)
    private var host: any IntentHost

    public init() {}

    public init(start: Date?) {
        self.start = start
    }

    public static var parameterSummary: some ParameterSummary {
        Summary("Empecé mi ayuno a las \(\.$start)")
    }

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let reply = await host.adjust(.startedLate(at: start))
        IntentLog.record("StartedLate", mode: systemContext.currentMode.debugDescription, reply: reply)
        return .result(dialog: IntentDialog(LocalizedStringResource(String.LocalizationValue(reply))))
    }
}

/// "Hoy no ayuno": el ayuno en curso o el que empieza hoy.
public struct SkipTodayIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Hoy no ayuno"
    public static let description = IntentDescription("Marca hoy como día de descanso. Tu racha no se rompe y lo puedes deshacer en la app mientras dure.")
    public static var supportedModes: IntentModes { .background }

    @Dependency(default: UnregisteredIntentHost() as any IntentHost)
    private var host: any IntentHost

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let reply = await host.adjust(.skipToday)
        IntentLog.record("SkipToday", mode: systemContext.currentMode.debugDescription, reply: reply)
        return .result(dialog: IntentDialog(LocalizedStringResource(String.LocalizationValue(reply))))
    }
}

/// "Mostrar la Live Activity": la del siguiente cambio, al instante y sin
/// aviso (D-077). Un `LiveActivityIntent` puede pedirla sin abrir la app
/// [Docs Apple: `LiveActivityIntent`].
public struct ShowFastLiveActivityIntent: LiveActivityIntent {
    public static let title: LocalizedStringResource = "Mostrar la Live Activity del ayuno"
    public static let description = IntentDescription("Muestra en la pantalla de bloqueo cuánto falta para tu siguiente cambio de fase.")
    public static var supportedModes: IntentModes { .background }

    @Dependency(default: UnregisteredIntentHost() as any IntentHost)
    private var host: any IntentHost

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let reply = await host.showLiveActivity()
        IntentLog.record("ShowFastLiveActivity", mode: systemContext.currentMode.debugDescription, reply: reply)
        return .result(dialog: IntentDialog(LocalizedStringResource(String.LocalizationValue(reply))))
    }
}
#endif
