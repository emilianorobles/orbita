#if DEBUG
import ActivityKit
import BackgroundTasks
import OrbitaDesign
import OrbitaSurface
import SwiftUI
import UIKit

/// Pantalla del spike S4 (#8): programa el refresco, crea una Live Activity
/// que se desactualiza pronto y muestra la bitácora que deja cada refresco.
/// Herramienta de desarrollo: textos con `verbatim`, sin traducir.
struct RefreshSpikeView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var entries: [SpikeLogEntry] = []
    @State private var pending = "?"
    @State private var activities = 0
    @State private var status = "?"

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent { Text(verbatim: status) } label: {
                        Text(verbatim: "Actualización en segundo plano")
                    }
                    LabeledContent { Text(verbatim: pending) } label: { Text(verbatim: "Refresco pendiente") }
                    LabeledContent { Text(verbatim: "\(activities)") } label: { Text(verbatim: "Live Activities") }
                } header: {
                    Text(verbatim: "Estado")
                }

                Section {
                    Button {
                        Task {
                            await RefreshSpike.schedule(reason: "botón")
                            await reload()
                        }
                    } label: {
                        Text(verbatim: "Programar refresco")
                    }
                    Button {
                        createStaleSoonActivity()
                        Task { await reload() }
                    } label: {
                        Text(verbatim: "Crear actividad que se desactualiza en 1 min")
                    }
                } header: {
                    Text(verbatim: "Acciones")
                }

                Section {
                    if entries.isEmpty {
                        Text(verbatim: "Vacía").foregroundStyle(.orbita(.inkSecondary))
                    }
                    ForEach(Array(entries.reversed().enumerated()), id: \.offset) { _, entry in
                        VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                            Text(verbatim: "\(Self.label(entry.kind)) · \(Self.dayTime(entry.date))")
                                .orbitaText(.bodyEmphasized)
                            Text(verbatim: entry.detail)
                                .orbitaText(.footnote)
                                .foregroundStyle(.orbita(.inkSecondary))
                        }
                    }
                    ShareLink(item: entries.map { "\(Self.dayTime($0.date)) \($0.kind.rawValue) \($0.detail)" }.joined(separator: "\n")) {
                        Text(verbatim: "Compartir bitácora")
                    }
                    Button(role: .destructive) {
                        if let container = AppGroup.containerURL() { try? SpikeLog.refresh.clear(in: container) }
                        Task { await reload() }
                    } label: {
                        Text(verbatim: "Borrar bitácora")
                    }
                } header: {
                    Text(verbatim: "Bitácora (la más nueva arriba)")
                }
            }
            .navigationTitle(Text(verbatim: "Spike S4"))
            .refreshable { await reload() }
        }
        .task { await reload() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await reload() } }
        }
    }

    private func reload() async {
        entries = SpikeLog.refresh.read(in: AppGroup.containerURL())
        activities = Activity<FastActivityAttributes>.activities.count
        status = switch UIApplication.shared.backgroundRefreshStatus {
        case .available: "activada"
        case .denied: "desactivada"
        case .restricted: "restringida"
        @unknown default: "desconocida"
        }
        let requests = await BGTaskScheduler.shared.pendingTaskRequests()
        if let request = requests.first(where: { $0.identifier == RefreshSpike.taskIdentifier }) {
            pending = request.earliestBeginDate.map { "no antes de \(RefreshSpike.time($0))" } ?? "sí"
        } else {
            pending = "ninguno"
        }
    }

    /// Una Live Activity que pasa a `stale` en 1 minuto, para ver si el
    /// siguiente refresco la termina sola.
    private func createStaleSoonActivity() {
        let now = Date.now
        let content = ActivityContent(
            state: FastActivityAttributes.ContentState(transitionDate: now.addingTimeInterval(30), transition: .windowOpen),
            staleDate: now.addingTimeInterval(60)
        )
        do {
            let activity = try Activity.request(
                attributes: FastActivityAttributes(experiment: "S4"),
                content: content,
                pushType: nil,
                style: .standard
            )
            RefreshSpike.log(.note, "actividad \(activity.id.prefix(4)) creada; desactualizada a las \(RefreshSpike.time(now.addingTimeInterval(60)))")
        } catch {
            RefreshSpike.log(.failed, "no se pudo crear la actividad: \(error)")
        }
    }

    static func label(_ kind: SpikeLogEntry.Kind) -> String {
        switch kind {
        case .scheduled: "Programado"
        case .ran: "Corrió"
        case .failed: "Falló"
        case .note: "Nota"
        }
    }

    static func dayTime(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).second(.twoDigits))
    }
}
#endif
