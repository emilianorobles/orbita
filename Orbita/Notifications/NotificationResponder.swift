import Foundation
import OrbitaCore
import OrbitaData
import UIKit
import UserNotifications

/// Registra el delegado y las categorías de los avisos al arrancar. Tiene que
/// ser antes de que termine el arranque, o se pierden las acciones que
/// despertaron a la app [Docs Apple: `UNUserNotificationCenter.delegate`].
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        let center = UNUserNotificationCenter.current()
        center.delegate = NotificationResponder.shared
        center.setNotificationCategories(ReminderContent.categories)
        return true
    }
}

/// El delegado de los avisos (D-072). Es `nonisolated` como todos los
/// delegados del sistema (PLAN §7.7) y salta al hilo principal para usar la base.
nonisolated final class NotificationResponder: NSObject, UNUserNotificationCenterDelegate, Sendable {
    static let shared = NotificationResponder()

    /// Con la app abierta el aviso también se muestra: Hoy ya cambió, pero
    /// el sonido marca el momento [Docs Apple: `userNotificationCenter(_:willPresent:)`].
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    /// Las acciones llaman a los mismos comandos que la pestaña Ayuno (PLAN §7.4).
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        guard let action = ReminderAction(rawValue: response.actionIdentifier) else { return }
        let info = response.notification.request.content.userInfo
        guard let slotKey = info[ReminderContent.slotKeyKey] as? String else { return }
        let fastStart = (info[ReminderContent.fastStartKey] as? Double).map(Date.init(timeIntervalSince1970:))
        await ReminderActions.perform(action, slotKey: slotKey, fastStart: fastStart)
    }
}

/// Lo que hace cada acción. Ninguna pide confirmación: un aviso no puede
/// mostrar una, y los dos ajustes se pueden corregir después (D-065).
enum ReminderActions {
    static func perform(_ action: ReminderAction, slotKey: String, fastStart: Date?) async {
        guard let commands = LocalStore.commands else { return }
        let now = Moment.current()
        switch action {
        case .startedLate:
            if let fastStart, now.date < fastStart {
                await remindNotStartedYet(slotKey: slotKey, fastStart: fastStart)
                return
            }
            // Si ya lo habías marcado o el ayuno terminó, el comando lo
            // rechaza y no cambia nada.
            _ = try? await commands.startedLate(slotKey: slotKey, at: now.date, now: now, commandID: UUID())
        case .endNow:
            _ = try? await commands.endFast(slotKey: slotKey, at: now.date, now: now, commandID: UUID())
        }
        await StatePublisher.publish(.notificationAction)
    }

    /// Vuelve a mostrar el aviso con la acción, sin esperar
    /// [Docs Apple: `trigger` en `nil` "deliver the notification right away"].
    private static func remindNotStartedYet(slotKey: String, fastStart: Date) async {
        let request = UNNotificationRequest(
            identifier: Reminder.id(.lastCall, slotKey: slotKey),
            content: ReminderContent.notStartedYet(slotKey: slotKey, fastStart: fastStart),
            trigger: nil
        )
        try? await UNUserNotificationCenter.current().add(request)
    }
}
