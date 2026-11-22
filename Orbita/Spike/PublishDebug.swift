#if DEBUG
import Foundation
import OrbitaSurface

/// Solo Debug: anota cada pasada de `StatePublisher` (#22) en una bitácora
/// del App Group, para ver en la pestaña Datos cuándo y por qué se publicó,
/// incluso cuando iOS despertó la app con el refresco en segundo plano.
enum PublishDebug {
    static func log(_ reason: PublishReason, widgetsReloaded: Bool, snapshot: SurfaceSnapshot) {
        guard let container = AppGroup.containerURL() else { return }
        let next = snapshot.transitions.first.map { "; sigue: \(label($0.kind)) \(time($0.date))" } ?? "; sin cambios por delante"
        let detail = "\(reason.rawValue): widgets \(widgetsReloaded ? "recargados" : "sin cambios")\(next)"
        try? SpikeLog.publisher.append(SpikeLogEntry(date: snapshot.publishedAt, kind: .ran, detail: detail), in: container)
    }

    /// Las últimas pasadas, de la más nueva a la más vieja.
    static func recent(limit: Int = 12) -> [String] {
        SpikeLog.publisher.read(in: AppGroup.containerURL()).suffix(limit).reversed().map {
            "\(time($0.date)) · \($0.detail)"
        }
    }

    /// Lo que dice el archivo que leen los widgets.
    static func snapshotSummary() -> [String] {
        guard let store = SnapshotStore.appGroup() else { return ["Snapshot: sin App Group"] }
        do {
            guard let snapshot = try store.read() else { return ["Snapshot: todavía no se publica"] }
            return [
                "Snapshot v\(snapshot.version): \(time(snapshot.publishedAt)) · \(snapshot.reason)",
                "Horarios: \(snapshot.schedules.count) · planes: \(snapshot.oneOffs.count) · asentados: \(snapshot.records.count)",
            ] + snapshot.transitions.prefix(3).map { "\(label($0.kind)) \(time($0.date))" }
        } catch {
            return ["Snapshot: no se pudo leer (\(error))"]
        }
    }

    private static func label(_ kind: SurfaceSnapshot.Transition.Kind) -> String {
        kind == .fastStarts ? "empieza" : "termina"
    }

    private static func time(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).day().hour(.twoDigits(amPM: .omitted)).minute(.twoDigits).second(.twoDigits))
    }
}
#endif
