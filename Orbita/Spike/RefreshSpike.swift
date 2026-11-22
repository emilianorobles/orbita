#if DEBUG
import Foundation
import OrbitaSurface

/// Bitácora del refresco en segundo plano (spike S4, #8). Desde #22 el
/// refresco de verdad es `BackgroundRefresh`; aquí solo queda cómo anotar
/// cada paso en el App Group para revisarlo en la pantalla del spike o en su
/// widget. Herramienta de desarrollo: solo existe en Debug.
enum RefreshSpike {
    static func log(_ kind: SpikeLogEntry.Kind, _ detail: String, now: Date = .now) {
        guard let container = AppGroup.containerURL() else { return }
        try? SpikeLog.refresh.append(SpikeLogEntry(date: now, kind: kind, detail: detail), in: container)
    }

    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).second(.twoDigits))
    }
}
#endif
