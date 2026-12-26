import OrbitaDesign
import OrbitaIntents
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
    /// Pruebas (#93) en una hoja: en el onboarding no hay pestañas.
    @State private var showsScenarios = false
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
                #if DEBUG
                .overlay(alignment: .topTrailing) {
                    if forcedStep == nil { scenariosButton }
                }
                #endif
            case true?:
                MainView()
                    .orbitaTransition(.reveal)
            }
        }
        // Pestaña activa, cursor y selectores en índigo, no en el azul del
        // sistema (D-081). Las hojas lo heredan.
        .tint(.orbita(.fast))
        .task { await refresh() }
        #if DEBUG
        // Un estado de Pruebas puede quitar o poner el horario (#93).
        .onChange(of: ScenarioCenter.shared.revision) { Task { await refresh() } }
        .sheet(isPresented: $showsScenarios) {
            ScenariosView { showsScenarios = false }
        }
        #endif
        // Al volver a la app se revisa otra vez.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await refresh() } }
        }
    }

    #if DEBUG
    private var scenariosButton: some View {
        Button { showsScenarios = true } label: {
            Label { Text(verbatim: "Pruebas") } icon: { Image(systemName: "wrench.and.screwdriver") }
                .labelStyle(.iconOnly)
                .foregroundStyle(.white)
                .padding(OrbitaSpace.m)
        }
        .glassControl(onSky: true)
        .padding(.trailing, OrbitaSpace.margin)
    }
    #endif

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

/// Lo que ves con un horario: las pestañas Hoy (#17) y Ayuno (#18). Comida y
/// Progreso llegan en sus issues. En Debug, después van los catálogos de
/// diseño (#3, #4), la prueba del modelo de datos (#13), el dial del horario
/// (#14) y los spikes (#5, #8 a #11), para revisarlos en el iPhone.
private struct MainView: View {
    private enum MainTab: Hashable {
        case today, fasting
        #if DEBUG
        case scenarios, tokens, motion, data, dial, widgets, spike, refresh, health, workouts, notifications
        #endif
    }

    /// Hoy y Ayuno leen la misma línea de tiempo: un ajuste en Ayuno se ve en
    /// Hoy sin esperar.
    @State private var model = TodayModel()
    @State private var tab: MainTab = Self.initialTab

    /// En el simulador, `ORBITA_TAB=fasting` abre la pestaña Ayuno,
    /// `ORBITA_TAB=live` la de la Live Activity, `ORBITA_SPIKE_S7_AUTORUN` la del S7,
    /// `ORBITA_TAB=tests` la de Pruebas, `ORBITA_TAB=data` la de Datos,
    /// `ORBITA_DIAL` la del dial y `ORBITA_TAB=widgets` la galería de widgets.
    private static var initialTab: MainTab {
        #if DEBUG
        let environment = ProcessInfo.processInfo.environment
        if environment["ORBITA_TAB"] == "fasting" || SchedulesDemo.requested != nil || HistoryDemo.requested != nil { return .fasting }
        if environment["ORBITA_TAB"] == "live" { return .spike }
        if environment[NotificationSpikeView.autorunKey] != nil { return .notifications }
        if environment["ORBITA_TAB"] == "tests" { return .scenarios }
        if environment["ORBITA_TAB"] == "data" { return .data }
        if environment["ORBITA_DIAL"] != nil { return .dial }
        if environment["ORBITA_TAB"] == "widgets" { return .widgets }
        #endif
        return .today
    }

    var body: some View {
        TabView(selection: $tab) {
            Tab(value: MainTab.today) {
                TodayView(model: model) { tab = .fasting }
                    #if DEBUG
                    .id(ScenarioCenter.shared.revision)
                    #endif
            } label: {
                Label { Text("Hoy") } icon: { Image(systemName: "sun.and.horizon") }
            }
            Tab(value: MainTab.fasting) {
                FastingView(model: model)
                    #if DEBUG
                    // Un estado nuevo empieza sin historial ni hojas abiertas del anterior.
                    .id(ScenarioCenter.shared.revision)
                    #endif
            } label: {
                Label { Text("Ayuno") } icon: { Image(systemName: "timer") }
            }
            #if DEBUG
            Tab(value: MainTab.scenarios) {
                ScenariosView()
            } label: {
                Label { Text(verbatim: "Pruebas") } icon: { Image(systemName: "wrench.and.screwdriver") }
            }
            toolTabs
            spikeTabs
            #endif
        }
        #if DEBUG
        .onChange(of: ScenarioCenter.shared.revision) { Task { await model.load() } }
        .onChange(of: ScenarioCenter.shared.breathStart) { _, start in
            if start != nil { tab = .fasting }
        }
        #endif
        // El control "Ayuno" del Centro de Control (#26) abre esta pestaña.
        .onChange(of: AppNavigation.shared.pending, initial: true) { _, screen in
            guard let screen else { return }
            switch screen {
            case .fasting: tab = .fasting
            }
            AppNavigation.shared.handled()
        }
    }

    #if DEBUG
    // Un `TabView` admite hasta 10 pestañas escritas seguidas: las de Debug
    // van en dos grupos aparte.
    @TabContentBuilder<MainTab>
    private var toolTabs: some TabContent<MainTab> {
        Tab(value: MainTab.tokens) {
            TokenCatalog()
        } label: {
            Label { Text(verbatim: "Tokens") } icon: { Image(systemName: "paintpalette") }
        }
        Tab(value: MainTab.motion) {
            MotionCatalog()
        } label: {
            Label { Text(verbatim: "Movimiento") } icon: { Image(systemName: "waveform.path") }
        }
        Tab(value: MainTab.data) {
            DataDebugView()
        } label: {
            Label { Text(verbatim: "Datos") } icon: { Image(systemName: "cylinder") }
        }
        Tab(value: MainTab.dial) {
            DialDebugView()
        } label: {
            Label { Text(verbatim: "Dial") } icon: { Image(systemName: "clock") }
        }
        Tab(value: MainTab.widgets) {
            GlanceGalleryView()
        } label: {
            Label { Text(verbatim: "Widgets") } icon: { Image(systemName: "square.grid.2x2") }
        }
    }

    @TabContentBuilder<MainTab>
    private var spikeTabs: some TabContent<MainTab> {
        Tab(value: MainTab.spike) {
            LiveActivityDebugView()
        } label: {
            Label { Text(verbatim: "Live Activity") } icon: { Image(systemName: "bolt.horizontal") }
        }
        Tab(value: MainTab.refresh) {
            RefreshSpikeView()
        } label: {
            Label { Text(verbatim: "Spike S4") } icon: { Image(systemName: "arrow.clockwise") }
        }
        Tab(value: MainTab.health) {
            HealthSpikeView()
        } label: {
            Label { Text(verbatim: "Spike S5") } icon: { Image(systemName: "heart") }
        }
        Tab(value: MainTab.workouts) {
            WorkoutSpikeView()
        } label: {
            Label { Text(verbatim: "Spike S6") } icon: { Image(systemName: "figure.run") }
        }
        Tab(value: MainTab.notifications) {
            NotificationSpikeView()
        } label: {
            Label { Text(verbatim: "Spike S7") } icon: { Image(systemName: "bell") }
        }
    }
    #endif
}

#Preview {
    RootView()
}
