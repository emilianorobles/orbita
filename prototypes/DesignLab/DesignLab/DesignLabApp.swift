import SwiftUI

@main
struct DesignLabApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

/// Argumentos de lanzamiento para capturas sin tocar la pantalla:
/// `-direction a|b|c -screen today|schedule -snapshot YES`
enum LaunchConfig {
    static var direction: Direction {
        Direction(rawValue: UserDefaults.standard.string(forKey: "direction") ?? "orbit") ?? .orbit
    }
    static var screen: String { UserDefaults.standard.string(forKey: "screen") ?? "today" }
    static var snapshot: Bool { UserDefaults.standard.bool(forKey: "snapshot") }
    static var windowOpen: Bool { UserDefaults.standard.string(forKey: "state") == "window" }
    /// Segundo del ciclo de respiración a congelar en capturas.
    static var breathT: Double? { UserDefaults.standard.object(forKey: "breathT") == nil ? nil : UserDefaults.standard.double(forKey: "breathT") }
}

enum AppTab: Hashable { case today, fasting, food, body, lab }

struct RootView: View {
    @State private var direction = LaunchConfig.direction
    @State private var tab: AppTab = OrbitRouter.tab(for: LaunchConfig.screen)

    var body: some View {
        if direction == .orbit && OrbitRouter.fullScreen.contains(LaunchConfig.screen) {
            // Onboarding, celebración y maquetas del sistema van a pantalla completa, sin tabs.
            OrbitRouter.view(for: LaunchConfig.screen)
        } else {
            tabs
        }
    }

    private var tabs: some View {
        let p = direction.palette
        let screen = LaunchConfig.screen
        let orbit = direction == .orbit
        return TabView(selection: $tab) {
            Tab("Hoy", systemImage: "sun.horizon.fill", value: AppTab.today) {
                TodayScreen(direction: direction)
            }
            Tab("Ayuno", systemImage: "timer", value: AppTab.fasting) {
                if orbit && ["fast", "hard"].contains(screen) {
                    OrbitRouter.view(for: screen)
                } else {
                    ScheduleScreen(direction: direction)
                }
            }
            Tab("Comida", systemImage: "fork.knife", value: AppTab.food) {
                if orbit {
                    OrbitRouter.view(for: ["foodlog", "foodlog-error"].contains(screen) ? screen : "food")
                } else {
                    Placeholder(title: "Comida", direction: direction)
                }
            }
            Tab("Progreso", systemImage: "chart.line.uptrend.xyaxis", value: AppTab.body) {
                if orbit {
                    OrbitRouter.view(for: ["progress2", "measure", "measurelab1", "measurelab2", "achievements"].contains(screen) ? screen : "progress")
                } else {
                    Placeholder(title: "Progreso", direction: direction)
                }
            }
            if !LaunchConfig.snapshot {
                Tab("Lab", systemImage: "paintpalette", value: AppTab.lab) {
                    LabPicker(direction: $direction)
                }
            }
        }
        .tint(p.accent)
        .modifier(QuickLogAccessory(enabled: direction == .orbit, p: p))
    }
}

struct QuickLogAccessory: ViewModifier {
    var enabled: Bool
    var p: Palette
    func body(content: Content) -> some View {
        if enabled {
            content.tabViewBottomAccessory { QuickLogBar(p: p) }
        } else {
            content
        }
    }
}

struct TodayScreen: View {
    var direction: Direction
    var body: some View {
        switch direction {
        case .orbit: OrbitRouter.view(for: LaunchConfig.screen)
        case .a: TodayChrono()
        case .b: TodaySolar()
        case .c: TodayArcade()
        }
    }
}

struct Placeholder: View {
    var title: String
    var direction: Direction
    var body: some View {
        let p = direction.palette
        ZStack {
            p.background.ignoresSafeArea()
            Text(title).font(.title.bold()).foregroundStyle(p.inkSecondary)
        }
    }
}

struct LabPicker: View {
    @Binding var direction: Direction
    var body: some View {
        NavigationStack {
            List {
                Section("Dirección visual") {
                    Picker("Dirección", selection: $direction) {
                        ForEach(Direction.allCases) { Text($0.name).tag($0) }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
                Section("Pantallas de Órbita") {
                    ForEach(OrbitRouter.catalog, id: \.id) { item in
                        NavigationLink(item.title) { OrbitRouter.view(for: item.id).toolbarVisibility(.hidden, for: .navigationBar) }
                    }
                }
                Section {
                    Text("Cambia de dirección y vuelve a Hoy o Ayuno para compararlas. Usa Ajustes > Pantalla para probar modo claro y oscuro.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Laboratorio")
        }
    }
}


/// Catálogo de pantallas de Órbita (para capturas con `-screen` y para la tab Lab).
enum OrbitRouter {
    struct Item { let id: String; let title: String }

    static let fullScreen: Set<String> = ["onb1", "onb2", "celebrate", "hard", "hard-circle", "hard-orbit", "hard-phase", "hard-sunrise", "hard-expand", "live", "widgets"]

    static func tab(for id: String) -> AppTab {
        switch id {
        case "schedule", "fast", "hard": .fasting
        case "food", "foodlog", "foodlog-error": .food
        case "progress", "progress2", "measure", "measurelab1", "measurelab2", "achievements": .body
        default: .today
        }
    }
    static let catalog: [Item] = [
        .init(id: "today", title: "Hoy · ayunando"),
        .init(id: "empty", title: "Hoy · primer día"),
        .init(id: "fast", title: "Ayuno en curso"),
        .init(id: "hard", title: "Momento difícil"),
        .init(id: "hard-orbit", title: "Respiración · luna en órbita"),
        .init(id: "hard-phase", title: "Respiración · fases de la luna"),
        .init(id: "hard-sunrise", title: "Respiración · amanecer"),
        .init(id: "hard-expand", title: "Respiración · órbitas que se expanden"),
        .init(id: "hard-circle", title: "Respiración · círculo original"),
        .init(id: "food", title: "Comida · hoy y déficit"),
        .init(id: "foodlog", title: "Registrar comida"),
        .init(id: "foodlog-error", title: "Registrar comida · sin clave"),
        .init(id: "progress", title: "Progreso"),
        .init(id: "measure", title: "Cómo medirte"),
        .init(id: "measurelab1", title: "Guía de medidas · opciones A y B"),
        .init(id: "measurelab2", title: "Guía de medidas · opciones C y D"),
        .init(id: "progress2", title: "Progreso · ejercicio y año"),
        .init(id: "achievements", title: "Logros y nivel"),
        .init(id: "onb1", title: "Onboarding · bienvenida"),
        .init(id: "onb2", title: "Onboarding · horario"),
        .init(id: "celebrate", title: "Celebración · ayuno completo"),
        .init(id: "live", title: "Live Activity y pantalla de bloqueo"),
        .init(id: "widgets", title: "Widgets y watch"),
        .init(id: "streak", title: "Racha y nivel · conceptos 1-2"),
        .init(id: "streak2", title: "Racha y nivel · conceptos 3-5"),
    ]

    @ViewBuilder
    static func view(for id: String) -> some View {
        switch id {
        case "empty": TodayEmptyScreen()
        case "fast": FastDetailScreen()
        case "hard": HardMomentScreen()
        case "hard-orbit": HardMomentScreen(style: .moonOrbit)
        case "hard-phase": HardMomentScreen(style: .moonPhase)
        case "hard-sunrise": HardMomentScreen(style: .sunrise)
        case "hard-expand": HardMomentScreen(style: .orbitExpand)
        case "hard-circle": HardMomentScreen(style: .circle)
        case "food": FoodDayScreen()
        case "foodlog": FoodLogScreen(showError: false)
        case "foodlog-error": FoodLogScreen(showError: true)
        case "progress": ProgressScreen()
        case "measure": MeasureGuideScreen()
        case "measurelab1": MeasureLabScreen(page: 1)
        case "measurelab2": MeasureLabScreen(page: 2)
        case "progress2": ProgressScreen(page: 2)
        case "achievements": AchievementsScreen()
        case "onb1": OnboardingWelcome()
        case "onb2": OnboardingSchedule()
        case "celebrate": CelebrationScreen()
        case "live": LiveSurfacesScreen()
        case "widgets": WidgetsScreen()
        case "streak": StreakLevelLab()
        case "streak2": StreakLevelLab(page: 2)
        default: TodayOrbit(windowOpen: LaunchConfig.windowOpen)
        }
    }
}
