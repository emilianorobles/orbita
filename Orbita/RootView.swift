import SwiftUI
#if DEBUG
import OrbitaDesign
#endif

/// Pantalla temporal. En Debug muestra el catálogo de tokens para revisarlo
/// en el iPhone (#3, PLAN §9.4); Hoy llega en #17.
struct RootView: View {
    var body: some View {
        #if DEBUG
        TokenCatalog()
        #else
        Text("Órbita")
            .font(.largeTitle)
        #endif
    }
}

#Preview {
    RootView()
}
