import OrbitaDesign
import SwiftUI

/// La entrada de la app: sin ningún horario abre el onboarding (#15, D-004);
/// con horario, lo demás. Lo decide la base, no una bandera guardada aparte.
struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    /// `nil` mientras se revisa la base al abrir.
    @State private var hasSchedule: Bool?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    #if DEBUG
    /// En el simulador, `ORBITA_ONBOARDING=2` abre el onboarding en ese paso
    /// aunque ya haya horario, para revisar cada pantalla sin tocar nada.
    static let onboardingKey = "ORBITA_ONBOARDING"
    @State private var forcedStep = ProcessInfo.processInfo.environment[onboardingKey]
        .flatMap(Int.init)
        .flatMap(OnboardingView.Step.init(rawValue:))
    #endif

    var body: some View {
        ZStack {
            switch hasSchedule {
            case nil:
                SkyView(phase: OnboardingView.sky)
                    .ignoresSafeArea()
            case false?:
                OnboardingView(startStep: startStep) {
                    #if DEBUG
                    forcedStep = nil
                    #endif
                    withOrbitaAnimation(.reveal, reduceMotion: reduceMotion) { hasSchedule = true }
                }
                .orbitaTransition(.reveal)
            case true?:
                MainView()
                    .orbitaTransition(.reveal)
            }
        }
        .task { await refresh() }
        // Al volver a la app se revisa otra vez: en Debug, si borraste la base
        // en la pestaña Datos, aparece el onboarding.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await refresh() } }
        }
    }

    private var startStep: OnboardingView.Step {
        #if DEBUG
        forcedStep ?? .welcome
        #else
        .welcome
        #endif
    }

    private func refresh() async {
        #if DEBUG
        if forcedStep != nil {
            hasSchedule = false
            return
        }
        #endif
        // Si la base no abre, el onboarding lo dice al intentar guardar.
        let found = (try? await LocalStore.commands?.hasSchedule()) ?? false
        if found != hasSchedule { hasSchedule = found }
    }
}

/// Lo que ves con un horario: Hoy (#17). Las tabs Ayuno, Comida y Progreso
/// llegan en sus issues. En Debug, después de Hoy van los catálogos de diseño
/// (#3, #4), la prueba del modelo de datos (#13), el dial del horario (#14) y
/// los spikes (#5, #8 a #11), para revisarlos en el iPhone.
private struct MainView: View {
    #if DEBUG
    private enum DebugTab { case today, tokens, motion, data, dial, spike, refresh, health, workouts, notifications }
    /// En el simulador, `ORBITA_SPIKE_AUTORUN` abre directo la pestaña del S1 y
    /// `ORBITA_SPIKE_S7_AUTORUN`, la del S7, `ORBITA_DATA_AUTORUN`, la de Datos,
    /// y `ORBITA_DIAL`, la del dial.
    @State private var tab: DebugTab = {
        let environment = ProcessInfo.processInfo.environment
        if environment["ORBITA_SPIKE_AUTORUN"] != nil { return .spike }
        if environment[NotificationSpikeView.autorunKey] != nil { return .notifications }
        if environment[DataDebugView.autorunKey] != nil { return .data }
        if environment["ORBITA_DIAL"] != nil { return .dial }
        return .today
    }()
    #endif

    var body: some View {
        #if DEBUG
        TabView(selection: $tab) {
            Tab(value: DebugTab.today) {
                TodayView()
            } label: {
                Label { Text("Hoy") } icon: { Image(systemName: "sun.and.horizon") }
            }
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
        TodayView()
        #endif
    }
}

#Preview {
    RootView()
}
