import SwiftUI
#if DEBUG
import OrbitaDesign
#endif

/// Pantalla temporal. En Debug muestra los catálogos de diseño para revisarlos
/// en el iPhone (#3 y #4, PLAN §9.4); Hoy llega en #17.
struct RootView: View {
    var body: some View {
        #if DEBUG
        DesignCatalogs()
        #else
        Text("Órbita")
            .font(.largeTitle)
        #endif
    }
}

#Preview {
    RootView()
}
