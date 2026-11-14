import SwiftUI
#if DEBUG
import OrbitaDesign
#endif

/// Pantalla temporal. En Debug muestra los catálogos de diseño (#3, #4) y los
/// spikes de Live Activity (#5), refresco en segundo plano (#8), Salud (#9) y
/// entrenamientos (#10, en "Más" por ser la sexta pestaña) para
/// revisarlos en el iPhone; Hoy llega en #17.
struct RootView: View {
    #if DEBUG
    private enum DebugTab { case tokens, motion, spike, refresh, health, workouts }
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
            Tab(value: DebugTab.health) {
                HealthSpikeView()
            } label: {
                Label { Text(verbatim: "Spike S5") } icon: { Image(systemName: "heart") }
            }
            Tab(value: DebugTab.workouts) {
                WorkoutSpikeView()
            } label: {
                Label { Text(verbatim: "Spike S6") } icon: { Image(systemName: "figure.run") }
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
