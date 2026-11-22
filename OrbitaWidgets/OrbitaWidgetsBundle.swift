import SwiftUI
import WidgetKit

/// Punto de entrada de la extensión: el widget del ayuno (#23) y la Live
/// Activity (#24, todavía la del spike S1). El widget del spike S4 se quitó
/// con #23: el refresco se revisa en la pestaña Datos (D-075).
@main
struct OrbitaWidgetsBundle: WidgetBundle {
    var body: some Widget {
        FastWidget()
        FastLiveActivity()
    }
}
