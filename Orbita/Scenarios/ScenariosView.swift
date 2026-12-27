#if DEBUG
import ActivityKit
import OrbitaCore
import OrbitaData
import OrbitaDesign
import SwiftUI
import UserNotifications

/// Solo Debug: la pestaña Pruebas (#93, D-079). Un toque deja la app, los
/// widgets, los controles, la Live Activity y los avisos en ese estado.
/// Herramienta de desarrollo: textos con `verbatim`, sin traducir.
struct ScenariosView: View {
    /// Se llama al terminar de poner un estado (cierra la hoja del onboarding).
    /// `nil` en la pestaña.
    var onApplied: (() -> Void)?

    /// Lo que pide un botón: un estado y, si acaso, abrir Respira encima.
    private struct Choice {
        var scenario: TestScenario
        var opensBreath = false
    }

    private static let groups: [(title: String, scenarios: [TestScenario])] = [
        ("Ayuno", [.justStarted, .fasting, .lastHour, .extra]),
        ("Ventana", [.goal, .window, .first, .rest]),
        ("Cambios en 2 min", [.fastSoon, .milestoneSoon, .windowSoon, .lastCallAlert, .windowSoonAlert]),
        ("Horarios e historial", [.twoSchedules]),
        ("Casos raros", [.monthAway, .none]),
    ]

    private let center = ScenarioCenter.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var timeline: FastingTimeline?
    @State private var confirming: Choice?
    @State private var reminders: UNAuthorizationStatus?
    @State private var liveActivities = true

    var body: some View {
        NavigationStack {
            Form {
                statusSection
                if reminders != .authorized || !liveActivities { permissionSection }
                ForEach(Self.groups, id: \.title) { group in
                    Section {
                        ForEach(group.scenarios) { row($0) }
                    } header: {
                        Text(verbatim: group.title)
                    }
                }
                .disabled(center.isApplying)
                // En el onboarding no hay pestaña Ayuno que la presente.
                if onApplied == nil { breathSection }
            }
            .navigationTitle(Text(verbatim: "Pruebas"))
            .refreshable { await reload() }
        }
        .task(id: center.revision) { await reload() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await reload() } }
        }
        .alert(
            Text(verbatim: "¿Reemplazar tus datos?"),
            isPresented: Binding(get: { confirming != nil }, set: { if !$0 { confirming = nil } }),
            presenting: confirming
        ) { choice in
            Button(role: .destructive) { apply(choice) } label: { Text(verbatim: "Reemplazar") }
            Button(role: .cancel) {} label: { Text(verbatim: "Cancelar") }
        } message: { _ in
            Text(verbatim: "Hay un horario que no creó un botón de Pruebas. Se borran todos los horarios y ayunos de la app.")
        }
    }

    // MARK: - Secciones

    private var statusSection: some View {
        Section {
            LabeledContent {
                if center.isApplying { ProgressView() } else { Text(verbatim: placedText) }
            } label: {
                Text(verbatim: "Puesto")
            }
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let state = timeline.map { TodayState.make(timeline: $0, now: context.date) }
                VStack(spacing: OrbitaSpace.s) {
                    LabeledContent {
                        state.map { TodayView.title(for: $0.status) } ?? Text(verbatim: "Sin leer")
                    } label: {
                        Text(verbatim: "Ahora")
                    }
                    LabeledContent {
                        Text(verbatim: Self.changeText(state, now: context.date)).monospacedDigit()
                    } label: {
                        Text(verbatim: "Siguiente cambio")
                    }
                }
            }
            if let failure = center.failure {
                Text(verbatim: failure).orbitaText(.footnote)
            }
        } header: {
            Text(verbatim: "Estado")
        } footer: {
            Text(verbatim: "Cada botón borra los datos y arma el estado con la hora actual. El horario va por minuto: «en 2 min» son entre 2 y 3.")
        }
    }

    private var permissionSection: some View {
        Section {
            if reminders == .notDetermined {
                Button {
                    Task {
                        // El mismo permiso que pide el onboarding (#15).
                        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
                        await StatePublisher.publish(.command)
                        await reload()
                    }
                } label: {
                    Text(verbatim: "Pedir permiso de avisos")
                }
            } else if reminders != .authorized {
                Text(verbatim: "Avisos apagados: actívalos en Ajustes para probarlos.")
            }
            if !liveActivities {
                Text(verbatim: "Live Activities apagadas: actívalas en Ajustes para probarlas.")
            }
        } header: {
            Text(verbatim: "Permisos que faltan")
        }
    }

    private var breathSection: some View {
        Section {
            row(
                Choice(scenario: .fasting, opensBreath: true),
                title: "Respira, a 30 s del minuto 10",
                detail: "Pone «A la mitad del ayuno» y abre Respira en 9:30."
            )
        } header: {
            Text(verbatim: "Pantallas")
        }
        .disabled(center.isApplying)
    }

    private func row(_ scenario: TestScenario) -> some View {
        row(Choice(scenario: scenario), title: scenario.title, detail: scenario.detail)
    }

    private func row(_ choice: Choice, title: String, detail: String) -> some View {
        Button {
            Task {
                if await center.hasOwnData() { confirming = choice } else { apply(choice) }
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
                    Text(verbatim: title)
                    Text(verbatim: detail)
                        .orbitaText(.footnote)
                        .foregroundStyle(.orbita(.inkSecondary))
                }
                Spacer()
                if !choice.opensBreath, center.placed?.scenario == choice.scenario {
                    Image(systemName: "checkmark").accessibilityLabel(Text(verbatim: "Puesto"))
                }
            }
        }
    }

    // MARK: - Detalle

    private func apply(_ choice: Choice) {
        Task {
            if choice.opensBreath {
                await center.applyBreath()
            } else {
                await center.apply(choice.scenario)
            }
            if center.failure == nil { onApplied?() }
        }
    }

    private func reload() async {
        reminders = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        liveActivities = ActivityAuthorizationInfo().areActivitiesEnabled
        timeline = try? await LocalStore.commands?.timeline(around: .current())
    }

    private var placedText: String {
        guard let placed = center.placed else { return "Ninguno" }
        return "\(placed.scenario.title), \(Self.time(placed.date))"
    }

    private static func changeText(_ state: TodayState?, now: Date) -> String {
        guard let state else { return "Sin leer" }
        if case .extraHours = state.status { return "Cuando lo termines" }
        return state.nextChange.map(time) ?? "Ninguno"
    }

    private static func time(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).second(.twoDigits))
    }
}
#endif
