#if DEBUG
import ActivityKit
import OrbitaDesign
import OrbitaSurface
import SwiftUI

/// Spike S1 (#5): ¿una Live Activity programada con `start:` aparece sola a la
/// hora, sin duplicados, y se cierra sin abrir la app? (PLAN §7.3, D-031).
///
/// Usa minutos en lugar de horas: "empieza en X min" equivale a los 30 min
/// antes del cambio, y "desactualizada Z min después" a los 15 min de después.
/// Solo existe en Debug; se borra cuando #24 construya la versión real.
struct LiveActivitySpikeView: View {
    @State private var lab = LiveActivitySpikeLab()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent { Text(verbatim: lab.enabledText) } label: { Text(verbatim: "Live Activities permitidas") }
                    Stepper(value: $lab.startInMinutes, in: 1...30) {
                        Text(verbatim: "Empieza en \(lab.startInMinutes) min")
                    }
                    Stepper(value: $lab.transitionAfterStart, in: 1...30) {
                        Text(verbatim: "El cambio llega \(lab.transitionAfterStart) min después")
                    }
                    Stepper(value: $lab.staleAfterTransition, in: 1...30) {
                        Text(verbatim: "Desactualizada \(lab.staleAfterTransition) min tras el cambio")
                    }
                } header: {
                    Text(verbatim: "Tiempos")
                }

                Section {
                    ForEach(LiveActivitySpikeLab.Experiment.allCases) { experiment in
                        Button {
                            Task { await lab.run(experiment) }
                        } label: {
                            VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                                Text(verbatim: experiment.title).orbitaText(.bodyEmphasized)
                                Text(verbatim: experiment.detail)
                                    .orbitaText(.footnote)
                                    .foregroundStyle(.orbita(.inkSecondary))
                            }
                        }
                    }
                    Button(role: .destructive) {
                        Task { await lab.endAll() }
                    } label: {
                        Text(verbatim: "Terminar todas ahora")
                    }
                } header: {
                    Text(verbatim: "Experimentos")
                }

                Section {
                    if lab.rows.isEmpty {
                        Text(verbatim: "Ninguna").foregroundStyle(.orbita(.inkSecondary))
                    }
                    ForEach(lab.rows, id: \.self) { row in
                        Text(verbatim: row).orbitaText(.footnote).monospacedDigit()
                    }
                    Button { lab.refresh(reason: "manual") } label: { Text(verbatim: "Actualizar lista") }
                } header: {
                    Text(verbatim: "Actividades de la app")
                }

                Section {
                    ForEach(lab.log.reversed(), id: \.self) { line in
                        Text(verbatim: line).orbitaText(.footnote).monospacedDigit()
                    }
                    ShareLink(item: lab.log.joined(separator: "\n")) {
                        Text(verbatim: "Compartir bitácora")
                    }
                    Button(role: .destructive) { lab.clearLog() } label: { Text(verbatim: "Borrar bitácora") }
                } header: {
                    Text(verbatim: "Bitácora (se guarda entre aperturas)")
                }
            }
            .navigationTitle(Text(verbatim: "Spike S1"))
        }
        .task { await lab.start() }
    }
}

/// Lógica del spike. `@MainActor` porque ActivityKit se pide desde la app en
/// primer plano y el estado alimenta la vista.
@MainActor
@Observable
final class LiveActivitySpikeLab {
    enum Experiment: String, CaseIterable, Identifiable {
        case scheduled = "A"
        case duplicate = "B"
        case scheduledWithEnd = "C"
        case now = "D"
        case limit = "E"

        var id: String { rawValue }

        var title: String {
            switch self {
            case .scheduled: "A · Programar"
            case .duplicate: "B · Programar dos veces el mismo cambio"
            case .scheduledWithEnd: "C · Programar y fijar su cierre"
            case .now: "D · Iniciar ahora (referencia)"
            case .limit: "E · Buscar el límite"
            }
        }

        var detail: String {
            switch self {
            case .scheduled: "request(start:) con staleDate después del cambio"
            case .duplicate: "Dos request(start:) idénticos: ¿se ven dos?"
            case .scheduledWithEnd: "request(start:) y en seguida end(dismissalPolicy: .after)"
            case .now: "request sin start:, para comparar"
            case .limit: "Programa hasta que el sistema diga que no"
            }
        }
    }

    var startInMinutes = 1
    var transitionAfterStart = 2
    var staleAfterTransition = 1
    private(set) var rows: [String] = []
    private(set) var log: [String]
    private var observing = false

    private static let logKey = "spike.s1.log"

    init() {
        log = UserDefaults.standard.stringArray(forKey: Self.logKey) ?? []
    }

    var enabledText: String {
        ActivityAuthorizationInfo().areActivitiesEnabled ? "Sí" : "No"
    }

    // MARK: Ciclo de vida

    func start() async {
        refresh(reason: "al abrir")
        guard !observing else { return }
        observing = true
        // Variable de entorno para revisar en el simulador sin tocar la pantalla.
        if let auto = ProcessInfo.processInfo.environment["ORBITA_SPIKE_AUTORUN"],
           let experiment = Experiment(rawValue: auto) {
            await run(experiment)
        }
        for activity in Activity<FastActivityAttributes>.activities {
            observe(activity)
        }
        for await activity in Activity<FastActivityAttributes>.activityUpdates {
            append("nueva actividad \(Self.short(activity.id)) (\(activity.attributes.experiment)), estado \(activity.activityState)")
            observe(activity)
            refresh(reason: nil)
        }
    }

    private func observe(_ activity: Activity<FastActivityAttributes>) {
        Task { [weak self] in
            for await state in activity.activityStateUpdates {
                self?.append("\(Self.short(activity.id)) (\(activity.attributes.experiment)) pasa a \(state)")
                self?.refresh(reason: nil)
            }
        }
    }

    // MARK: Experimentos

    func run(_ experiment: Experiment) async {
        switch experiment {
        case .scheduled:
            schedule(label: "A")
        case .duplicate:
            let start = Date.now
            schedule(label: "B1", now: start)
            schedule(label: "B2", now: start)
        case .scheduledWithEnd:
            guard let activity = schedule(label: "C") else { return }
            // Solo el id (un String, Sendable) cruza al método @concurrent:
            // `Activity` no es Sendable y no se debe compartir entre hilos.
            let id = activity.id
            let dismissAt = activity.content.staleDate ?? .now
            let state = await Self.endKeepingContent(id: id, dismissAt: dismissAt)
            append("C: end(.after \(Self.time(dismissAt))) llamado; estado \(state)")
        case .now:
            request(label: "D", start: nil, now: .now)
        case .limit:
            var count = 0
            while count < 20, schedule(label: "E\(count + 1)") != nil {
                count += 1
            }
            append("E: el sistema aceptó \(count) programadas (más las que ya había)")
        }
        refresh(reason: nil)
    }

    func endAll() async {
        let all = Activity<FastActivityAttributes>.activities
        for activity in all {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        append("terminadas \(all.count) actividades")
        refresh(reason: nil)
    }

    /// Termina la actividad `id` dejando su contenido y pidiendo que el sistema
    /// la quite en `dismissAt`. Devuelve el estado resultante como texto.
    @concurrent
    private nonisolated static func endKeepingContent(id: String, dismissAt: Date) async -> String {
        guard let activity = Activity<FastActivityAttributes>.activities.first(where: { $0.id == id }) else {
            return "no encontrada"
        }
        await activity.end(activity.content, dismissalPolicy: .after(dismissAt))
        return "\(activity.activityState)"
    }

    @discardableResult
    private func schedule(label: String, now: Date = .now) -> Activity<FastActivityAttributes>? {
        let start = now.addingTimeInterval(Double(startInMinutes) * 60)
        return request(label: label, start: start, now: now)
    }

    @discardableResult
    private func request(label: String, start: Date?, now: Date) -> Activity<FastActivityAttributes>? {
        let begin = start ?? now
        let transition = begin.addingTimeInterval(Double(transitionAfterStart) * 60)
        let stale = transition.addingTimeInterval(Double(staleAfterTransition) * 60)
        let content = ActivityContent(
            state: FastActivityAttributes.ContentState(transitionDate: transition, transition: .windowOpen),
            staleDate: stale
        )
        // Sin literal para que Xcode no lo extraiga al String Catalog: es texto de prueba.
        let title = String("Spike S1 · \(label)")
        let alert = AlertConfiguration(
            title: LocalizedStringResource(String.LocalizationValue(title)),
            body: LocalizedStringResource(String.LocalizationValue("Tu ventana abre a las \(Self.time(transition))")),
            sound: .default
        )
        do {
            let attributes = FastActivityAttributes(experiment: label)
            let activity: Activity<FastActivityAttributes>
            if let start {
                // Programada (iOS 26) [Docs Apple].
                activity = try Activity.request(
                    attributes: attributes,
                    content: content,
                    pushType: nil,
                    style: .standard,
                    alertConfiguration: alert,
                    start: start
                )
            } else {
                // Inmediata (iOS 18) [Docs Apple]; no lleva aviso.
                activity = try Activity.request(attributes: attributes, content: content, pushType: nil, style: .standard)
            }
            append("\(label): pedida \(Self.short(activity.id)), estado \(activity.activityState), empieza \(start.map(Self.time) ?? "ya"), cambio \(Self.time(transition)), desactualizada \(Self.time(stale))")
            return activity
        } catch {
            append("\(label): error \(error)")
            return nil
        }
    }

    // MARK: Lista y bitácora

    func refresh(reason: String?) {
        let all = Activity<FastActivityAttributes>.activities
        rows = all.map { activity in
            let stale = activity.content.staleDate.map(Self.time) ?? "sin fecha"
            return "\(Self.short(activity.id)) · \(activity.attributes.experiment) · \(activity.activityState) · desact. \(stale)"
        }
        if let reason {
            append("\(reason): \(all.count) actividades [\(rows.joined(separator: "; "))]")
        }
    }

    func clearLog() {
        log = []
        UserDefaults.standard.set(log, forKey: Self.logKey)
    }

    private func append(_ text: String) {
        log.append("\(Self.time(.now)) \(text)")
        UserDefaults.standard.set(log, forKey: Self.logKey)
    }

    private static func short(_ id: String) -> String { String(id.prefix(4)) }

    private static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).second(.twoDigits))
    }
}
#endif
