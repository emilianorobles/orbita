import SwiftUI
import WidgetKit

/// Punto de entrada de las complicaciones. Las reales llegan en #53; el
/// marcador existe porque una extensión de WidgetKit necesita al menos un
/// widget. En Debug también va la complicación del spike S2 (#6).
@main
struct OrbitaWatchWidgetsBundle: WidgetBundle {
    var body: some Widget {
        PlaceholderComplication()
        #if DEBUG
        SpikeAppGroupComplication()
        #endif
    }
}

struct PlaceholderComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PlaceholderComplication", provider: PlaceholderProvider()) { _ in
            Image(systemName: "sun.max")
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Órbita")
        .description("Complicación temporal.")
        .supportedFamilies([.accessoryCircular])
    }
}

// WidgetKit llama al proveedor fuera del hilo principal: `nonisolated` (D-021).
nonisolated struct PlaceholderEntry: TimelineEntry {
    let date: Date
}

nonisolated struct PlaceholderProvider: TimelineProvider {
    func placeholder(in context: Context) -> PlaceholderEntry {
        PlaceholderEntry(date: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (PlaceholderEntry) -> Void) {
        completion(PlaceholderEntry(date: .now))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PlaceholderEntry>) -> Void) {
        completion(Timeline(entries: [PlaceholderEntry(date: .now)], policy: .never))
    }
}
