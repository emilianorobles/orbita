import Foundation
import OrbitaCore
import OrbitaSurface

/// El puente entre los intents del paquete y la app (#25, D-077).
///
/// `StatePublisher` vive en la app, no en el paquete, y cada `perform()`
/// tiene que terminar en `publish()` (PLAN §7.1). La app registra su
/// implementación al arrancar con `AppDependencyManager.shared.add`
/// [Docs Apple: `AppDependencyManager`] y cada intent la recibe con
/// `@Dependency`. Así el intent no sabe nada de la base ni del publicador: solo
/// pide y devuelve el texto que le dan.
///
/// Los textos ya vienen traducidos: los arma la app con su String Catalog,
/// porque el intent corre en su proceso (todos son `LiveActivityIntent`).
public protocol IntentHost: Sendable {
    /// Corre el ajuste con el mismo comando que la pestaña Ayuno, publica si
    /// cambió algo y devuelve qué pasó.
    func adjust(_ action: FastIntentPlan.Action) async -> String
    /// Pide a mano la Live Activity del siguiente cambio y devuelve qué pasó.
    func showLiveActivity() async -> String
    #if os(iOS)
    /// Lleva la app a `screen` (#26). La app ya está abierta: es un `OpenIntent`.
    func open(_ screen: OrbitaScreen) async
    #endif
}

/// El que responde si la app no registró a nadie: el intent corrió en un
/// proceso que no es la app (por ejemplo, la extensión de widgets). No debería
/// pasar con `LiveActivityIntent` [Docs Apple: "the system runs the app
/// intent in the app's process"]; si pasa, la bitácora lo deja ver.
struct UnregisteredIntentHost: IntentHost {
    func adjust(_ action: FastIntentPlan.Action) async -> String { Self.reply }
    func showLiveActivity() async -> String { Self.reply }
    #if os(iOS)
    func open(_ screen: OrbitaScreen) async {}
    #endif

    static var reply: String {
        String(localized: "Abre Órbita para hacer este ajuste.", comment: "Respuesta de un intent si corre fuera de la app")
    }
}

/// Anota cada intent en la bitácora del App Group (`intents.json`): cuál,
/// en qué proceso y modo, y qué contestó. Es lo que cierra el pendiente de
/// D-029 con pruebas en device. Se ve en la pestaña Live Activity (Debug). En
/// Release no hace nada: la bitácora solo existe en Debug.
enum IntentLog {
    static func record(_ intent: String, mode: String, reply: String) {
        #if DEBUG
        guard let container = AppGroup.containerURL() else { return }
        let process = Bundle.main.bundleIdentifier ?? "?"
        let detail = "\(intent) · \(process) · \(mode) · \(reply)"
        try? SpikeLog.intents.append(SpikeLogEntry(date: .now, kind: .ran, detail: detail), in: container)
        #endif
    }
}
