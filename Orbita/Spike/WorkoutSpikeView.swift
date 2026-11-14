#if DEBUG
import OrbitaDesign
import SwiftUI

/// Pantalla del spike S6 (#10): pide permiso de leer entrenamientos, muestra
/// cuánto historial deja leer Salud y lista los metadatos de cada uno.
/// Herramienta de desarrollo: textos con `verbatim`, sin traducir.
struct WorkoutSpikeView: View {
    @State private var status = "?"
    @State private var limits: [String] = []
    @State private var rows: [WorkoutRow] = []
    @State private var message: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent { Text(verbatim: status) } label: { Text(verbatim: "Permiso") }
                    ForEach(limits, id: \.self) { Text(verbatim: $0) }
                    if let message {
                        Text(verbatim: message).foregroundStyle(.orbita(.inkSecondary))
                    }
                } header: {
                    Text(verbatim: "Estado")
                } footer: {
                    Text(verbatim: "Historial que Salud deja leer, por tipo (nuevo en iOS 27).")
                }

                Section {
                    Button {
                        Task {
                            message = await WorkoutSpike.requestAuthorization()
                            await reload()
                        }
                    } label: {
                        Text(verbatim: "Pedir permiso")
                    }
                    Button {
                        Task { await reload() }
                    } label: {
                        Text(verbatim: "Leer entrenamientos")
                    }
                    ShareLink(item: report) { Text(verbatim: "Compartir resultado") }
                        .disabled(rows.isEmpty)
                } header: {
                    Text(verbatim: "Acciones")
                }

                Section {
                    ForEach(summary, id: \.self) { Text(verbatim: $0) }
                } header: {
                    Text(verbatim: "Resumen desde el \(WorkoutSpike.day(WorkoutSpike.since))")
                }

                Section {
                    ForEach(rows) { row in
                        VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                            Text(verbatim: row.isFitnessPlus ? "\(row.title) · Fitness+" : row.title)
                                .orbitaText(.bodyEmphasized)
                            ForEach(Array(row.lines.enumerated()), id: \.offset) { _, line in
                                Text(verbatim: line)
                                    .orbitaText(.footnote)
                                    .foregroundStyle(.orbita(.inkSecondary))
                            }
                        }
                    }
                } header: {
                    Text(verbatim: "Entrenamientos (el más nuevo arriba)")
                }
            }
            .navigationTitle(Text(verbatim: "Spike S6"))
            .refreshable { await reload() }
        }
        .task { await reload() }
    }

    private var summary: [String] {
        let fitnessPlus = rows.filter(\.isFitnessPlus)
        var lines = [
            "Total: \(rows.count)",
            "Con la clave de Fitness+: \(fitnessPlus.count)",
        ]
        lines += rows.countBySource.map { "App \($0.bundle): \($0.count)" }
        let pairs = rows.overlappingPairs
        lines.append("Se enciman con otra app: \(pairs.count)")
        lines += pairs.map { "  \(WorkoutSpike.day($0.0.start)): \($0.0.bundle) y \($0.1.bundle)" }
        return lines
    }

    private var report: String {
        let header = ["Spike S6 · entrenamientos"] + limits + summary
        let body = rows.map { row in
            ([row.isFitnessPlus ? "\(row.title) · Fitness+" : row.title] + row.lines).joined(separator: "\n")
        }
        return (header + [""] + body).joined(separator: "\n\n")
    }

    private func reload() async {
        status = await WorkoutSpike.requestStatus()
        limits = await WorkoutSpike.historyLimits()
        do {
            rows = try await WorkoutSpike.read()
        } catch {
            message = "No se pudo leer: \(error)"
        }
    }
}
#endif
