import OrbitaData
import OrbitaSurface
import SwiftData

/// La base de la app: una sola mientras corre, en el App Group (D-029).
/// Los modelos de cada pantalla mandan sus comandos aquí y `StatePublisher`
/// (#22) reparte el resultado a widgets, avisos y, después, Live Activity y watch.
enum LocalStore {
    /// `nil` si no se pudo abrir (sin espacio, archivo dañado). Se abre una
    /// sola vez: para empezar de cero se usa `OrbitaStore.deleteAll(in:)`.
    static let container: ModelContainer? = try? OrbitaStore.shared(groupIdentifier: AppGroup.identifier)
    static let commands: FastingCommands? = container.map { FastingCommands(modelContainer: $0) }
}
