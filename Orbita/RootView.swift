import SwiftUI
#if DEBUG
import OrbitaDesign
#endif

/// Pantalla temporal. En Debug muestra los catálogos de diseño (#3, #4) y los
/// spikes de Live Activity (#5) y refresco en segundo plano (#8) para
/// revisarlos en el iPhone; Hoy llega en #17.
struct RootView: View {
    #if DEBUG
    private enum DebugTab { case tokens, motion, spike, refresh }
    /// En el simulador, `ORBITA_SPIKE_AUTORUN` abre directo la pestaña del spike.
    @State private var tab: DebugTab =
        ProcessInfo.processInfo.environment["ORBITA_SPIKE_AUTORUN"] == nil ? .tokens : .spike
    #endif

    var body: some View {
        #if DEBUG
        TabView(selection: $tab) {
            Tab(value: DebugTab.tokens) {
                TokenCatalog()
            } label: {
                Label { Text(verbatim: "Tokens") } icon: { Image(systemName: "paintpalette") }
            }
            Tab(value: DebugTab.motion) {
                MotionCatalog()
            } label: {
                Label { Text(verbatim: "Movimiento") } icon: { Image(systemName: "waveform.path") }
            }
            Tab(value: DebugTab.spike) {
                LiveActivitySpikeView()
            } label: {
                Label { Text(verbatim: "Spike S1") } icon: { Image(systemName: "bolt.horizontal") }
            }
            Tab(value: DebugTab.refresh) {
                RefreshSpikeView()
            } label: {
                Label { Text(verbatim: "Spike S4") } icon: { Image(systemName: "arrow.clockwise") }
            }
        }
        #else
        Text("Órbita")
            .font(.largeTitle)
        #endif
    }
}

#Preview {
    RootView()
}
