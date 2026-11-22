import Observation
import OrbitaIntents

/// A qué pantalla pidió ir un intent (#26): el control "Ayuno" del Centro de
/// Control abre la app en la pestaña Ayuno. `MainView` lo lee y lo limpia.
/// Si la app arranca por el control, el pedido espera a que exista la vista.
@Observable
final class AppNavigation {
    static let shared = AppNavigation()

    private(set) var pending: OrbitaScreen?

    func open(_ screen: OrbitaScreen) {
        pending = screen
    }

    /// Lo llama `MainView` cuando ya cambió de pestaña.
    func handled() {
        pending = nil
    }
}
