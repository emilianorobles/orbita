import SwiftUI
#if DEBUG
import OrbitaDesign
#endif

/// Pantalla temporal. En Debug muestra los catálogos de diseño (#3, #4), la
/// prueba del modelo de datos (#13), el dial del horario (#14) y los
/// spikes de Live Activity (#5), refresco en segundo plano (#8), Salud (#9),
/// entrenamientos (#10) y notificaciones (#11), estos dos en "Más", para
/// revisarlos en el iPhone; Hoy llega en #17.
struct RootView: View {
    #if DEBUG
    private enum DebugTab { case tokens, motion, data, dial, spike, refresh, health, workouts, notifications }
    /// En el simulador, `ORBITA_SPIKE_AUTORUN` abre directo la pestaña del S1 y
    /// `ORBITA_SPIKE_S7_AUTORUN`, la del S7, `ORBITA_DATA_AUTORUN`, la de Datos,
    /// y `ORBITA_DIAL`, la del dial.
    @State private var tab: DebugTab = {
        let environment = ProcessInfo.processInfo.environment
        if environment["ORBITA_SPIKE_AUTORUN"] != nil { return .spike }
        if environment[NotificationSpikeView.autorunKey] != nil { return .notifications }
        if environment[DataDebugView.autorunKey] != nil { return .data }
        if environment["ORBITA_DIAL"] != nil { return .dial }
        return .tokens
    }()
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
            Tab(value: DebugTab.data) {
                DataDebugView()
            } label: {
                Label { Text(verbatim: "Datos") } icon: { Image(systemName: "cylinder") }
            }
            Tab(value: DebugTab.dial) {
                DialDebugView()
            } label: {
                Label { Text(verbatim: "Dial") } icon: { Image(systemName: "clock") }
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
            Tab(value: DebugTab.notifications) {
                NotificationSpikeView()
            } label: {
                Label { Text(verbatim: "Spike S7") } icon: { Image(systemName: "bell") }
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
