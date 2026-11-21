import Foundation
import OrbitaCore
import UserNotifications

/// Las acciones de los avisos. Corren sin abrir la app: el sistema la
/// despierta en segundo plano y llama al delegado [Docs Apple: "Handling
/// notifications and notification-related actions"].
nonisolated enum ReminderAction: String, Sendable {
    /// En "Última llamada": el ayuno empezó a la hora en que la tocas (D-008).
    case startedLate = "orbita.action.startedlate"
    /// En "Tu ventana abre pronto": termina el ayuno a la hora en que la tocas.
    case endNow = "orbita.action.endnow"
}

/// Textos, categorías y datos de cada aviso (PLAN §7.4, brief I.6). Los
/// textos son neutros: ni peso ni nada sensible en la pantalla de bloqueo (D-047).
nonisolated enum ReminderContent {
    /// Datos del ayuno que viajan dentro del aviso, para sus acciones.
    static let slotKeyKey = "slotKey"
    static let fastStartKey = "fastStart"

    static let lastCallCategory = "orbita.category.lastcall"
    static let windowSoonCategory = "orbita.category.windowsoon"

    /// Se registran al arrancar, antes de que llegue cualquier aviso
    /// [Docs Apple: `setNotificationCategories(_:)`].
    static var categories: Set<UNNotificationCategory> {
        let startedLate = UNNotificationAction(
            identifier: ReminderAction.startedLate.rawValue,
            title: String(localized: "Empecé más tarde"),
            options: []
        )
        let endNow = UNNotificationAction(
            identifier: ReminderAction.endNow.rawValue,
            title: String(localized: "Terminar ahora"),
            options: []
        )
        return [
            UNNotificationCategory(identifier: lastCallCategory, actions: [startedLate], intentIdentifiers: []),
            UNNotificationCategory(identifier: windowSoonCategory, actions: [endNow], intentIdentifiers: []),
        ]
    }

    static func content(for reminder: Reminder) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        switch reminder.kind {
        case .lastCall:
            content.title = String(localized: "Última llamada", comment: "Aviso 30 min antes de empezar el ayuno")
            content.body = String(localized: "Tu ayuno de \(duration(reminder.fastDuration)) empieza a las \(time(reminder.fastStart)).")
            content.categoryIdentifier = lastCallCategory
        case .windowSoon:
            content.title = String(localized: "Tu ventana abre pronto", comment: "Aviso 30 min antes de terminar el ayuno")
            content.body = String(localized: "Tu ayuno termina a las \(time(reminder.fastEnd)).")
            content.categoryIdentifier = windowSoonCategory
        case .fastComplete:
            content.title = String(localized: "¡Ayuno completo!")
            content.body = String(localized: "Cumpliste tus \(duration(reminder.fastDuration)). Tu ventana está abierta.")
        }
        content.sound = .default
        content.threadIdentifier = "orbita.fast"
        content.userInfo = [slotKeyKey: reminder.slotKey, fastStartKey: reminder.fastStart.timeIntervalSince1970]
        return content
    }

    /// Si tocas "Empecé más tarde" antes de que empiece el ayuno, no hay nada
    /// que marcar: el aviso vuelve con la misma acción para usarla después.
    static func notStartedYet(slotKey: String, fastStart: Date) -> UNMutableNotificationContent {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Tu ayuno todavía no empieza")
        content.body = String(localized: "Empieza a las \(time(fastStart)). Cuando empieces, toca «Empecé más tarde».")
        content.categoryIdentifier = lastCallCategory
        content.threadIdentifier = "orbita.fast"
        content.userInfo = [slotKeyKey: slotKey, fastStartKey: fastStart.timeIntervalSince1970]
        return content
    }

    /// "16 h" o "16 h 30 min" en el idioma del teléfono
    /// [Docs Apple: `Duration.UnitsFormatStyle`, iOS 16].
    private static func duration(_ seconds: TimeInterval) -> String {
        Duration.seconds(seconds).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }

    /// La hora en el formato del usuario, en la zona de ahora. En un aviso
    /// flotante coincide con la hora de reloj a la que suena.
    private static func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }
}
