#if DEBUG
import Foundation
import OrbitaCore
import UserNotifications

/// Solo Debug: deja ver en el iPhone qué avisos de Órbita (#21, D-072) están
/// programados y cuáles ya llegaron, y anota cada pasada de `StatePublisher`
/// en la bitácora del S7. Sirve para saber si un aviso que no se vio nunca se
/// programó o sí llegó pero el sistema lo silenció (Enfoque, resumen programado).
enum ReminderDebug {
    struct Row: Identifiable {
        var id: String
        var detail: String
    }

    /// Los pendientes de Órbita, del más próximo al más lejano, con la fecha
    /// en que suenan [Docs Apple: `nextTriggerDate()`] y su tipo de disparador.
    static func pending() async -> [Row] {
        let requests = await UNUserNotificationCenter.current().pendingNotificationRequests()
            .filter { $0.identifier.hasPrefix(Reminder.idPrefix) }
        let dated = requests.map { request -> (Date?, Row) in
            let (date, kind) = describe(request.trigger)
            let when = date.map(dayTime) ?? "sin fecha"
            return (date, Row(id: request.identifier, detail: "\(when) · \(kind) · \(request.content.title)"))
        }
        return dated.sorted { ($0.0 ?? .distantFuture) < ($1.0 ?? .distantFuture) }.map(\.1)
    }

    /// Los avisos de Órbita que ya llegaron y siguen en el centro de notificaciones.
    static func delivered() async -> [Row] {
        await UNUserNotificationCenter.current().deliveredNotifications()
            .filter { $0.request.identifier.hasPrefix(Reminder.idPrefix) }
            .sorted { $0.date > $1.date }
            .map { Row(id: $0.request.identifier + "\($0.date.timeIntervalSince1970)", detail: "\(dayTime($0.date)) · \($0.request.content.title)") }
    }

    static func logPass(_ outcome: ReminderReconciler.Outcome, next: Reminder?) {
        let nextText = next.map { "; el siguiente: \($0.kind.rawValue) a las \(dayTime($0.fireDate))" } ?? "; ninguno por delante"
        switch outcome {
        case .notAuthorized:
            NotificationSpike.log(.failed, "avisos: sin permiso, no se programó nada")
        case .applied(let removed, let scheduled, let failed):
            NotificationSpike.log(failed > 0 ? .failed : .ran,
                                  "avisos: \(scheduled) programados, \(removed) borrados, \(failed) con error\(nextText)")
        }
    }

    private static func describe(_ trigger: UNNotificationTrigger?) -> (Date?, String) {
        switch trigger {
        case let calendar as UNCalendarNotificationTrigger: (calendar.nextTriggerDate(), "hora local")
        case let interval as UNTimeIntervalNotificationTrigger: (interval.nextTriggerDate(), "absoluto")
        default: (nil, "al instante")
        }
    }

    private static func dayTime(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.abbreviated).day().hour().minute())
    }
}
#endif
