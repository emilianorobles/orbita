#if DEBUG
import OrbitaCore
import OrbitaData
import OrbitaDesign
import OrbitaSurface
import SwiftData
import SwiftUI

/// Pantalla de prueba del modelo de datos (#13): abre la base en el App
/// Group, crea un horario, asienta y aplica los ajustes del día al ayuno en
/// curso o al siguiente. Sirve para ver en el iPhone que los datos se guardan
/// y sobreviven a cerrar la app. Cada acción publica como un comando (#22).
/// Herramienta de desarrollo: textos con `verbatim`, sin traducir.
struct DataDebugView: View {
    /// En el simulador, `ORBITA_DATA_AUTORUN` crea el horario y asienta al
    /// abrir, sin tocar nada.
    static let autorunKey = "ORBITA_DATA_AUTORUN"

    @Environment(\.scenePhase) private var scenePhase
    @State private var status: [String] = []
    @State private var records: [String] = []
    @State private var published: [String] = []
    @State private var message: String?
    @State private var target: FastOccurrence?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ForEach(status, id: \.self) { Text(verbatim: $0) }
                    if let message {
                        Text(verbatim: message).foregroundStyle(.orbita(.inkSecondary))
                    }
                } header: {
                    Text(verbatim: "Estado")
                } footer: {
                    Text(verbatim: "Los ajustes se aplican al ayuno en curso o, si no hay, al siguiente.")
                }

                Section {
                    button("Crear horario 20:00 · 16 h") { _ in try Self.createSchedule() }
                    button("Crear horario rápido: en 2 min · 1 h") { _ in try Self.createQuickSchedule() }
                    button("Asentar ahora") { commands in
                        let report = try await commands.settle(now: .current())
                        return "asentar: \(report.completed) completos, \(report.pinned) fijados (\(report.pinnedInPreviousZone) con la zona anterior)"
                    }
                    button("Empecé hace 1 min") { commands in
                        let slot = try requireTarget()
                        return "empecé más tarde: \(try await commands.startedLate(slotKey: slot, at: .now.addingTimeInterval(-60), now: .current()))"
                    }
                    button("Terminé ahora") { commands in
                        let slot = try requireTarget()
                        return "terminé: \(try await commands.endFast(slotKey: slot, at: .now, now: .current()))"
                    }
                    button("Hoy no ayuno") { commands in
                        "hoy no ayuno: \(try await commands.skip(slotKey: try requireTarget(), now: .current()))"
                    }
                    button("Deshacer Hoy no ayuno") { commands in
                        "deshacer: \(try await commands.unskip(slotKey: try requireTarget(), now: .current()))"
                    }
                    button("Sigo ayunando") { commands in
                        "sigo ayunando: \(try await commands.continuePastPlan(slotKey: try requireTarget(), now: .current()))"
                    }
                    Button(role: .destructive) {
                        Task {
                            do {
                                if let container = Self.container {
                                    try OrbitaStore.deleteAll(in: container)
                                }
                                message = "base borrada; sal y vuelve a la app para ver el onboarding"
                                await StatePublisher.publish(.command)
                            } catch {
                                message = "no se pudo borrar: \(error)"
                            }
                            await reload()
                        }
                    } label: {
                        Text(verbatim: "Borrar la base")
                    }
                } header: {
                    Text(verbatim: "Acciones")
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
        .task {
            if ProcessInfo.processInfo.environment[Self.autorunKey] != nil, let commands = Self.commands {
                do {
                    _ = try Self.createSchedule()
                    let report = try await commands.settle(now: .current())
                    message = "arranque automático: \(report.completed) completos, \(report.pinned) fijados"
                } catch {
                    message = "arranque automático: \(error)"
                }
            }
            await reload()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await reload() } }
        }
    }

    // MARK: - Base

    /// La misma base que usa el onboarding (`LocalStore`): al borrarla y
    /// volver a la app, aparece el onboarding.
    private static var container: ModelContainer? { LocalStore.container }
    private static var commands: FastingCommands? { LocalStore.commands }

    private static func createSchedule() throws -> String {
        try insertSchedule(name: "Diario", startMinuteOfDay: 20 * 60, fastingMinutes: 16 * 60)
    }

    /// Para probar a cualquier hora: empieza en el siguiente minuto exacto
    /// más 2 y dura 1 h (lo mínimo, D-012). Se repite cada día a esa hora.
    private static func createQuickSchedule() throws -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        let parts = calendar.dateComponents([.hour, .minute], from: .now.addingTimeInterval(180))
        let start = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        return try insertSchedule(name: "Rápido", startMinuteOfDay: start, fastingMinutes: 60)
    }

    private static func insertSchedule(name: String, startMinuteOfDay: Int, fastingMinutes: Int) throws -> String {
        guard let container else { return "sin base" }
        let context = ModelContext(container)
        guard try context.fetchCount(FetchDescriptor<FastingSchedule>()) == 0 else { return "ya hay un horario; borra la base primero" }
        context.insert(FastingSchedule(name: name, startMinuteOfDay: startMinuteOfDay, fastingMinutes: fastingMinutes, createdAt: .now))
        try context.save()
        let hour = startMinuteOfDay / 60, minute = startMinuteOfDay % 60
        return "horario creado: \(String(format: "%02d:%02d", hour, minute)), \(fastingMinutes / 60) h"
    }

    // MARK: - Detalle

    private func button(_ title: String, _ work: @escaping (FastingCommands) async throws -> String) -> some View {
        Button {
            Task {
                do {
                    guard let commands = Self.commands else {
                        message = "no se pudo abrir la base"
                        return
                    }
                    message = try await work(commands)
                } catch {
                    message = "\(title): \(error)"
                }
                // Como cualquier comando: widgets y avisos siguen a la base.
                await StatePublisher.publish(.command)
                await reload()
            }
        } label: {
            Text(verbatim: title)
        }
    }

    private func requireTarget() throws -> String {
        guard let target else { throw FastCommandError.occurrenceNotFound }
        return target.slotKey
    }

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
            target = Self.target(of: phase, in: timeline, now: now.date)

            let file = container.configurations.first?.url.lastPathComponent ?? "?"
            status = [
                "Base: \(file) en el App Group",
                "Horarios: \(schedules) · ayunos asentados: \(saved.count)",
                "Fase: \(Self.describe(phase))",
                "Ajustes van a: \(target.map { Self.short($0.slotKey) } ?? "ninguno")",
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

    /// El ayuno en curso o, si no hay, el siguiente.
    private static func target(of phase: Phase, in timeline: FastingTimeline, now: Date) -> FastOccurrence? {
        switch phase {
        case .fasting(let occurrence), .fastingExtended(let occurrence), .restDay(let occurrence):
            return occurrence
        case .window, .noSchedule:
            return timeline.occurrences(in: DateInterval(start: now, duration: 2 * 86_400)).first { $0.start > now }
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
