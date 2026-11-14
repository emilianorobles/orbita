import OrbitaData
import OrbitaSurface
import SwiftData

/// La base de la app: una sola mientras corre, en el App Group (D-029).
/// La usan el onboarding y, en Debug, la pestaña Datos. `StatePublisher` (#22)
/// la conectará con widgets, Live Activity y notificaciones.
enum LocalStore {
    /// `nil` si no se pudo abrir (sin espacio, archivo dañado).
    private(set) static var container: ModelContainer? = open()
    private(set) static var commands: FastingCommands? = container.map { FastingCommands(modelContainer: $0) }

    /// Vuelve a abrir la base. En Debug, después de borrarla.
    static func reopen() {
        container = open()
        commands = container.map { FastingCommands(modelContainer: $0) }
    }

    private static func open() -> ModelContainer? {
        try? OrbitaStore.shared(groupIdentifier: AppGroup.identifier)
    }
}
