#if DEBUG
import SwiftUI
import WidgetKit
import OrbitaDesign
import OrbitaSurface

/// Spike S2 (#6): complicación que lee el archivo que la app del watch
/// escribe en el App Group. Muestra el contador, a qué hora lo escribió la
/// app y a qué hora lo leyó la complicación. Si falla, dice en qué paso:
/// `×` sin contenedor, `∅` sin archivo, `!` archivo ilegible.
/// Herramienta de desarrollo: textos con `verbatim`, sin traducir.
struct SpikeAppGroupComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: AppGroupProbeStore.widgetKind, provider: SpikeAppGroupProvider()) { entry in
            SpikeAppGroupView(entry: entry)
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName(Text(verbatim: "Spike S2"))
        .description(Text(verbatim: "Lee el App Group."))
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline, .accessoryCorner])
    }
}

// WidgetKit llama al proveedor fuera del hilo principal: `nonisolated` (D-021).
nonisolated struct SpikeAppGroupEntry: TimelineEntry {
    /// Cuándo leyó la complicación; WidgetKit también la usa como fecha de la entrada.
    let date: Date
    let reading: AppGroupProbeReading
}

nonisolated struct SpikeAppGroupProvider: TimelineProvider {
    func placeholder(in context: Context) -> SpikeAppGroupEntry {
        SpikeAppGroupEntry(date: .now, reading: .found(AppGroupProbe(count: 0, writtenAt: .now)))
    }

    func getSnapshot(in context: Context, completion: @escaping (SpikeAppGroupEntry) -> Void) {
        completion(readNow())
    }

    /// `.never`: la complicación solo se recarga cuando la app lo pide con
    /// `WidgetCenter`. Así, si el número cambia, se sabe que fue por esa vía.
    func getTimeline(in context: Context, completion: @escaping (Timeline<SpikeAppGroupEntry>) -> Void) {
        completion(Timeline(entries: [readNow()], policy: .never))
    }

    private func readNow() -> SpikeAppGroupEntry {
        SpikeAppGroupEntry(date: .now, reading: AppGroupProbeStore.read(in: AppGroup.containerURL()))
    }
}

struct SpikeAppGroupView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SpikeAppGroupEntry

    var body: some View {
        switch family {
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: OrbitaSpace.xxs) {
                Text(verbatim: "S2 · \(short)")
                    .orbitaText(.bodyEmphasized)
                Text(verbatim: "app \(written)")
                    .orbitaText(.footnote)
                Text(verbatim: "leído \(time(entry.date))")
                    .orbitaText(.footnote)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        case .accessoryInline:
            Text(verbatim: "S2 \(short) · \(time(entry.date))")
        case .accessoryCorner:
            Text(verbatim: short)
                .widgetLabel { Text(verbatim: "S2 \(time(entry.date))") }
        default:
            VStack(spacing: 0) {
                Text(verbatim: "S2")
                    .orbitaText(.footnote)
                Text(verbatim: short)
                    .orbitaText(.bodyEmphasized)
                    .minimumScaleFactor(0.5)
            }
        }
    }

    private var short: String {
        switch entry.reading {
        case .noContainer: "×"
        case .noFile: "∅"
        case .unreadable: "!"
        case .found(let probe): "\(probe.count)"
        }
    }

    private var written: String {
        switch entry.reading {
        case .noContainer: "sin contenedor"
        case .noFile: "sin archivo"
        case .unreadable: "ilegible"
        case .found(let probe): time(probe.writtenAt)
        }
    }

    private func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .standard)
    }
}
#endif
