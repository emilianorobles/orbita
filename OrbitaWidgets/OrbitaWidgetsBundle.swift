import SwiftUI
import WidgetKit

/// Punto de entrada de la extensión: el widget del ayuno (#23), la Live
/// Activity del ayuno (#24) y los controles del Centro de Control (#26). El
/// widget del spike S4 se quitó con #23: el refresco se revisa en la pestaña
/// Datos (D-075).
@main
struct OrbitaWidgetsBundle: WidgetBundle {
    var body: some Widget {
        FastWidget()
        FastLiveActivity()
        // Controles (#26): el orden es el de la galería de controles.
        FastControl()
        EndFastControl()
        ShowFastControl()
        #if DEBUG
        FastTimerProbeControl()
        #endif
    }
}
