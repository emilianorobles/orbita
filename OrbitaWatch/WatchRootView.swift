import SwiftUI

/// Pantalla temporal del watch. En Debug muestra el spike S3 (#7) para probar
/// la depuración y la háptica en el Ultra; Hoy con fase local llega en #50.
struct WatchRootView: View {
    var body: some View {
        #if DEBUG
        NavigationStack {
            WatchHapticsSpikeView()
        }
        #else
        Text("Órbita")
            .font(.title2)
        #endif
    }
}

#Preview {
    WatchRootView()
}
