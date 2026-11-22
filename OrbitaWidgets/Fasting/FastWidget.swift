import OrbitaCore
import OrbitaDesign
import OrbitaSurface
import SwiftUI
import WidgetKit

/// El widget del ayuno (#23, D-075): pequeño y mediano de inicio, circular y
/// rectangular de la pantalla de bloqueo. Lee el `SurfaceSnapshot` del App
/// Group y calcula cada pantalla con `TodayState`, que usa `phase(at:)`: cambia
/// de ayuno a ventana a su hora aunque la app esté cerrada.
struct FastWidget: Widget {
    /// La app recarga todos los widgets al publicar (`reloadAllTimelines`).
    static let kind = "FastWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: FastProvider()) { entry in
            FastWidgetView(entry: entry)
        }
        .configurationDisplayName(Text("Ayuno"))
        .description(Text("Cuánto falta para que cambie tu ayuno o tu ventana."))
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

// WidgetKit llama al proveedor fuera del hilo principal: `nonisolated` (D-021).
nonisolated struct FastEntry: TimelineEntry {
    let date: Date
    let glance: FastGlance
}

nonisolated struct FastProvider: TimelineProvider {
    /// Lo que se ve mientras carga y en la galería de widgets: un ayuno a
    /// media noche, sin datos reales.
    func placeholder(in context: Context) -> FastEntry {
        Self.sample(now: .now)
    }

    func getSnapshot(in context: Context, completion: @escaping (FastEntry) -> Void) {
        let entries = Self.entries(now: .now)
        // En la galería, sin datos todavía, se muestra el ejemplo.
        if context.isPreview, entries.first?.glance.kind == .needsApp {
            completion(Self.sample(now: .now))
        } else {
            completion(entries.first ?? Self.sample(now: .now))
        }
    }

    /// Una pantalla por cada momento de `GlanceTimeline`. Al acabarse,
    /// WidgetKit pide otra lista (`.atEnd`) y se arma del mismo archivo, sin
    /// la app [Docs Apple: `TimelineReloadPolicy`].
    func getTimeline(in context: Context, completion: @escaping (Timeline<FastEntry>) -> Void) {
        completion(Timeline(entries: Self.entries(now: .now), policy: .atEnd))
    }

    static func entries(now: Date) -> [FastEntry] {
        // Sin archivo, dañado o de una versión más nueva: que abra la app.
        guard let store = SnapshotStore.appGroup(), let snapshot = try? store.read() else {
            return [FastEntry(date: now, glance: .needsApp)]
        }
        // En la zona de ahora: los horarios son flotantes (D-024).
        let timeline = snapshot.timeline(in: .current)
        return GlanceTimeline.dates(for: timeline, from: now).map { date in
            FastEntry(date: date, glance: FastGlance(state: TodayState.make(timeline: timeline, now: date), at: date))
        }
    }

    /// 16 h desde las 20:00 con 2 h 19 min por delante, como en el diseño.
    static func sample(now: Date) -> FastEntry {
        let start = now.addingTimeInterval(-(16 * 3600 - (2 * 3600 + 19 * 60)))
        let calendar = Calendar.current
        let parts = calendar.dateComponents([.hour, .minute], from: start)
        let schedule = ScheduleSpec(
            id: UUID(uuidString: "00000000-0000-0000-0000-00000000F1D6")!,
            startMinuteOfDay: (parts.hour ?? 20) * 60 + (parts.minute ?? 0),
            fastingMinutes: 16 * 60
        )
        let timeline = FastingTimeline(schedules: [schedule], calendar: calendar)
        return FastEntry(date: now, glance: FastGlance(state: TodayState.make(timeline: timeline, now: now), at: now))
    }
}

struct FastWidgetView: View {
    let entry: FastEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .systemMedium:
            FastGlanceMedium(entry.glance, now: entry.date)
                .containerBackground(for: .widget) { FastGlanceSky(entry.glance) }
        case .accessoryCircular:
            FastGlanceCircular(entry.glance, now: entry.date)
                .containerBackground(for: .widget) { Color.clear }
        case .accessoryRectangular:
            FastGlanceRectangular(entry.glance, now: entry.date)
                .containerBackground(for: .widget) { Color.clear }
        default:
            FastGlanceSmall(entry.glance, now: entry.date)
                .containerBackground(for: .widget) { FastGlanceSky(entry.glance) }
        }
    }
}
