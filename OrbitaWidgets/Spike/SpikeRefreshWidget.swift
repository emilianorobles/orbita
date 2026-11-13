#if DEBUG
import SwiftUI
import WidgetKit
import OrbitaDesign
import OrbitaSurface

/// Spike S4 (#8): widget que muestra cuándo corrió el último refresco en
/// segundo plano, leyendo la bitácora del App Group. La tarea lo recarga al
/// correr, así que si su hora cambia sin abrir la app, el refresco también
/// actualizó el widget.
/// Herramienta de desarrollo: textos con `verbatim`, sin traducir.
struct SpikeRefreshWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: SpikeLog.refreshWidgetKind, provider: SpikeRefreshProvider()) { entry in
            SpikeRefreshView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName(Text(verbatim: "Spike S4"))
        .description(Text(verbatim: "Último refresco en segundo plano."))
        .supportedFamilies([.systemSmall])
    }
}

// WidgetKit llama al proveedor fuera del hilo principal: `nonisolated` (D-021).
nonisolated struct SpikeRefreshEntry: TimelineEntry {
    /// Cuándo leyó el widget.
    let date: Date
    /// El último refresco que corrió, si hubo.
    let lastRun: Date?
    /// Cuántas veces ha corrido según la bitácora.
    let runs: Int
}

nonisolated struct SpikeRefreshProvider: TimelineProvider {
    func placeholder(in context: Context) -> SpikeRefreshEntry {
        SpikeRefreshEntry(date: .now, lastRun: .now, runs: 0)
    }

    func getSnapshot(in context: Context, completion: @escaping (SpikeRefreshEntry) -> Void) {
        completion(readNow())
    }

    /// `.never`: solo cambia cuando la app (o su refresco) pide recargarlo.
    func getTimeline(in context: Context, completion: @escaping (Timeline<SpikeRefreshEntry>) -> Void) {
        completion(Timeline(entries: [readNow()], policy: .never))
    }

    private func readNow() -> SpikeRefreshEntry {
        let runs = SpikeLog.refresh.read(in: AppGroup.containerURL()).filter { $0.kind == .ran }
        return SpikeRefreshEntry(date: .now, lastRun: runs.last?.date, runs: runs.count)
    }
}

struct SpikeRefreshView: View {
    let entry: SpikeRefreshEntry

    var body: some View {
        VStack(alignment: .leading, spacing: OrbitaSpace.xs) {
            Text(verbatim: "S4 · refresco")
                .orbitaText(.footnote)
            Text(verbatim: entry.lastRun.map(time) ?? "nunca")
                .orbitaText(.bodyEmphasized)
            Text(verbatim: "\(entry.runs) veces")
                .orbitaText(.footnote)
            Text(verbatim: "leído \(time(entry.date))")
                .orbitaText(.footnote)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func time(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).hour(.twoDigits(amPM: .omitted)).minute(.twoDigits))
    }
}
#endif
