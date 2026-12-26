#if DEBUG
import OrbitaCore
import OrbitaData
import OrbitaDesign
import OrbitaSurface
import SwiftData
import SwiftUI

/// Pantalla para revisar los datos (#13): qué hay en la base del App Group,
/// qué leen los widgets y las últimas publicaciones (#22). Solo mira: para
/// cambiar de estado está la pestaña Pruebas (#93), y para los ajustes del
/// día, Ayuno.
/// Herramienta de desarrollo: textos con `verbatim`, sin traducir.
struct DataDebugView: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var status: [String] = []
    @State private var records: [String] = []
    @State private var published: [String] = []

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(status, id: \.self) { Text(verbatim: $0) }
                    Button {
                        Task {
                            await StatePublisher.publish(.command)
                            await reload()
                        }
                    } label: {
                        Text(verbatim: "Publicar ahora")
                    }
                } header: {
                    Text(verbatim: "Estado")
                } footer: {
                    Text(verbatim: "Publicar asienta los ayunos y actualiza widgets, controles, Live Activity y avisos.")
                }

                Section {
                    if records.isEmpty {
                        Text(verbatim: "Ninguno").foregroundStyle(.orbita(.inkSecondary))
                    }
                    ForEach(records, id: \.self) { line in
                        Text(verbatim: line).orbitaText(.footnote)
                    }
                } header: {
                    Text(verbatim: "Ayunos asentados (el más nuevo arriba)")
                }

                Section {
                    ForEach(Array(published.enumerated()), id: \.offset) { _, line in
                        Text(verbatim: line).orbitaText(.footnote)
                    }
                } header: {
                    Text(verbatim: "Publicaciones (#22)")
                } footer: {
                    Text(verbatim: "Lo que leen los widgets y las últimas pasadas de StatePublisher, la más nueva arriba.")
                }
            }
            .navigationTitle(Text(verbatim: "Datos"))
            .refreshable { await reload() }
        }
        .task(id: ScenarioCenter.shared.revision) { await reload() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await reload() } }
        }
    }

    // MARK: - Base

    private static var container: ModelContainer? { LocalStore.container }
    private static var commands: FastingCommands? { LocalStore.commands }

    private func reload() async {
        published = PublishDebug.snapshotSummary() + PublishDebug.recent()
        guard let container = Self.container, let commands = Self.commands else {
            status = ["Base: no se pudo abrir en el App Group"]
            return
        }
        let now = Moment.current()
        let context = ModelContext(container)
        do {
            let schedules = try context.fetchCount(FetchDescriptor<FastingSchedule>())
            let saved = try context.fetch(FetchDescriptor<FastRecord>(sortBy: [SortDescriptor(\.plannedStart, order: .reverse)]))
            let markers = try context.fetch(FetchDescriptor<StoreMarker>())
            let timeline = try await commands.timeline(around: now)
            let phase = timeline.phase(at: now.date)

            let file = container.configurations.first?.url.lastPathComponent ?? "?"
            status = [
                "Base: \(file) en el App Group",
                "Horarios: \(schedules) · ayunos asentados: \(saved.count)",
                "Fase: \(Self.describe(phase))",
            ] + markers.sorted { $0.key < $1.key }.map { marker in
                "\(marker.key): \(marker.text ?? marker.date.map(Self.time) ?? "?")"
            }
            records = saved.map { record in
                let ends = record.actualEnd ?? record.spec.occurrence.end
                return "\(Self.short(record.slotKey)) · \(record.status.rawValue)\(record.continuesPastPlan ? " · sigo" : "") · \(Self.time(record.actualStart ?? record.plannedStart)) → \(ends.map(Self.time) ?? "abierto") · crédito \(record.creditDay?.description ?? "-") · \(record.timeZoneID)"
            }
        } catch {
            status = ["No se pudo leer: \(error)"]
        }
    }

    private static func describe(_ phase: Phase) -> String {
        switch phase {
        case .noSchedule: "sin horario"
        case .fasting(let occurrence): "ayuno hasta \(occurrence.end.map(time) ?? "que lo termines")"
        case .fastingExtended(let occurrence): "ayuno extendido hasta \(occurrence.end.map(time) ?? "que lo termines")"
        case .window(let until, _): "ventana hasta \(time(until))"
        case .restDay: "hoy no ayuno"
        }
    }

    /// "sched-<uuid>-2026-11-14" → "2026-11-14".
    private static func short(_ slotKey: String) -> String {
        String(slotKey.suffix(10))
    }

    private static func time(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
    }
}
#endif
