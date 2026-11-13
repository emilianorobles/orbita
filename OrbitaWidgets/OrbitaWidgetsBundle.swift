import SwiftUI
import WidgetKit

/// Punto de entrada de la extensión. Los widgets reales llegan en #23 y la
/// Live Activity en #24; este marcador existe porque una extensión de
/// WidgetKit necesita al menos un widget para compilar. En Debug también va
/// el widget del spike S4 (#8).
@main
struct OrbitaWidgetsBundle: WidgetBundle {
    var body: some Widget {
        PlaceholderWidget()
        FastLiveActivity()
        #if DEBUG
        SpikeRefreshWidget()
        #endif
    }
}

struct PlaceholderWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PlaceholderWidget", provider: PlaceholderProvider()) { _ in
            Text("Órbita")
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Órbita")
        .description("Widget temporal.")
        .supportedFamilies([.systemSmall])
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
