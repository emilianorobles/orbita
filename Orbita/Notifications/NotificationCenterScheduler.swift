import Foundation
import OrbitaCore
import UserNotifications

/// El adaptador de los avisos: convierte cada `Reminder` en una notificación
/// local de `UNUserNotificationCenter` (D-064, D-072). Toda la decisión de
/// qué avisos van vive en `OrbitaCore`; aquí solo se arma y se programa.
nonisolated struct NotificationCenterScheduler: ReminderScheduling {
    private var center: UNUserNotificationCenter { .current() }

    /// `add` falla sin permiso ("Source is not authorized", S7). El
    /// provisional y el efímero sí bastan [Docs Apple].
    func canSchedule() async -> Bool {
        switch await center.notificationSettings().authorizationStatus {
        case .authorized, .provisional, .ephemeral: true
        case .denied, .notDetermined: false
        @unknown default: false
        }
    }

    func pendingIdentifiers() async -> [String] {
        await center.pendingNotificationRequests().map(\.identifier)
    }

    func remove(identifiers: [String]) async {
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
    }

    #if DEBUG
    /// Pestaña Pruebas (#93, D-079): quita los avisos de Órbita pendientes y
    /// también los que ya llegaron, que `reconcile` deja a propósito en el
    /// centro de notificaciones. No toca los del spike S7.
    ///
    /// Primero el permiso, como `reconcile`: sin él no hay avisos que quitar.
    /// En un simulador recién encendido, sin permiso, se vio que
    /// `pendingNotificationRequests()` no regresaba y la pasada quedaba
    /// esperando; no se repitió después.
    func removeAll() async {
        guard await canSchedule() else { return }
        await remove(identifiers: pendingIdentifiers().filter { $0.hasPrefix(Reminder.idPrefix) })
        let delivered = await center.deliveredNotifications().map(\.request.identifier)
        center.removeDeliveredNotifications(withIdentifiers: delivered.filter { $0.hasPrefix(Reminder.idPrefix) })
    }
    #endif

    /// El mismo identificador reemplaza al pendiente [Docs Apple:
    /// `UNNotificationRequest.init(identifier:content:trigger:)`].
    func add(_ reminder: Reminder) async throws {
        let request = UNNotificationRequest(
            identifier: reminder.id,
            content: ReminderContent.content(for: reminder),
            trigger: Self.trigger(for: reminder)
        )
        try await center.add(request)
    }

    /// - Flotante: fecha y hora de reloj sin zona en `UNCalendarNotificationTrigger`
    ///   [Docs Apple, iOS 10], para que un viaje no mueva la hora del lugar (D-024).
    ///   Que use la zona del momento en que suena está **[Por verificar]** en device.
    /// - Absoluto: segundos desde ahora en `UNTimeIntervalNotificationTrigger`
    ///   [Docs Apple, iOS 10], que no depende de ninguna zona (D-059).
    static func trigger(for reminder: Reminder) -> UNNotificationTrigger {
        switch reminder.timing {
        case .floating(let components):
            UNCalendarNotificationTrigger(dateMatching: components, repeats: reminder.repeats)
        case .absolute:
            UNTimeIntervalNotificationTrigger(timeInterval: max(1, reminder.fireDate.timeIntervalSinceNow), repeats: false)
        }
    }
}
