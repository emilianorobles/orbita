#if DEBUG
import Foundation
import OrbitaSurface
import UserNotifications

/// Spike S7 (#11): ¿cuántas notificaciones locales pendientes acepta iOS y
/// qué pasa con las que sobran?
///
/// La única cifra documentada (64, guarda las que suenan más pronto y
/// descarta el resto; una que se repite cuenta como una) es de la API vieja
/// `UILocalNotification` [Docs Apple]. La API actual no menciona ningún
/// límite, así que aquí se mide con `UNUserNotificationCenter`. Resultado en
/// D-064: son 64, pero iOS se queda con los últimos que se programaron.
/// Herramienta de desarrollo: solo existe en Debug.
enum NotificationSpike {
    /// Todas las del spike empiezan así, para borrar solo las nuestras.
    static let prefix = "spike-s7-"
    static let repeatingSuffix = "diario"

    private static var center: UNUserNotificationCenter { .current() }

    static func requestAuthorization() async {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound])
            log(.note, granted ? "permiso concedido" : "permiso negado")
        } catch {
            log(.failed, "permiso: \(error)")
        }
    }

    /// Solo para el arranque automático en el simulador: el permiso
    /// provisional se concede sin mostrar la alerta [Docs Apple: `.provisional`,
    /// iOS 12], así las pruebas corren sin tocar la pantalla. Sin ningún
    /// permiso, `add` falla con "Source is not authorized" (lo vio el S7).
    static func requestProvisional() async {
        do {
            let granted = try await center.requestAuthorization(options: [.provisional])
            log(.note, "permiso provisional: \(granted ? "concedido" : "negado")")
        } catch {
            log(.failed, "permiso provisional: \(error)")
        }
    }

    static func authorizationStatus() async -> String {
        switch await center.notificationSettings().authorizationStatus {
        case .authorized: "concedido"
        case .denied: "negado"
        case .notDetermined: "falta pedirlo"
        case .provisional: "provisional"
        case .ephemeral: "efímero"
        @unknown default: "desconocido"
        }
    }

    // MARK: - Pruebas

    /// Prueba A: 100 avisos sueltos, del más lejano al más cercano. El 0 suena
    /// en 2 min; el resto, uno por hora. Si iOS guarda las primeras que se
    /// programaron, quedarían las lejanas (99 a 36); si guarda las que suenan
    /// más pronto, quedarían 0 a 63.
    static func runA() async {
        let run = await prepare()
        var requests: [UNNotificationRequest] = []
        for index in (0..<100).reversed() {
            let seconds: TimeInterval = index == 0 ? 120 : TimeInterval(index) * 3600
            requests.append(request(run: run, id: "\(index)", body: "Aviso \(index) del S7",
                                    trigger: UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)))
        }
        await add(requests, test: "A · 100 sueltos, del más lejano al más cercano", run: run)
    }

    /// Prueba C: los mismos 100, pero del más cercano al más lejano. Si iOS
    /// guarda las que suenan más pronto quedarían 0 a 63; si guarda las
    /// últimas que se programaron, 36 a 99 (y se perderían las más urgentes).
    static func runC() async {
        let run = await prepare()
        var requests: [UNNotificationRequest] = []
        for index in 0..<100 {
            let seconds: TimeInterval = index == 0 ? 120 : TimeInterval(index) * 3600
            requests.append(request(run: run, id: "\(index)", body: "Aviso \(index) del S7",
                                    trigger: UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)))
        }
        await add(requests, test: "C · 100 sueltos, del más cercano al más lejano", run: run)
    }

    /// Prueba D: la ventana móvil de D-032 "borra las nuestras y programa las
    /// siguientes". Como el borrado corre aparte, ¿se lleva avisos que se
    /// programan justo después con el mismo identificador? Programa 10, los
    /// borra y, sin esperar, los vuelve a programar; luego cuenta.
    static func runD() async {
        _ = await prepare()
        let ids = (1...10).map { "\(prefix)fijo-\($0)" }
        func requests() -> [UNNotificationRequest] {
            ids.enumerated().map { offset, id in
                let content = UNMutableNotificationContent()
                content.title = "Spike S7"
                content.body = "Aviso fijo \(offset + 1) del S7"
                return UNNotificationRequest(identifier: id, content: content,
                                             trigger: UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(offset + 1) * 3600, repeats: false))
            }
        }
        for request in requests() { try? await center.add(request) }
        center.removePendingNotificationRequests(withIdentifiers: ids)
        for request in requests() { try? await center.add(request) }
        let right = await center.pendingNotificationRequests().count { ids.contains($0.identifier) }
        try? await Task.sleep(for: .milliseconds(500))
        let later = await center.pendingNotificationRequests().count { ids.contains($0.identifier) }
        // Reemplazo: volver a programar los mismos 10 sin borrar no debe duplicar.
        for request in requests() { try? await center.add(request) }
        try? await Task.sleep(for: .milliseconds(300))
        let replaced = await center.pendingNotificationRequests().count { ids.contains($0.identifier) }
        log(later == 10 && replaced == 10 ? .ran : .failed,
            "D · borrar y reprogramar los mismos 10: al instante \(right), medio segundo después \(later) · reprogramar sin borrar deja \(replaced)")
    }

    /// Prueba B: 70 sueltos y, al final, uno que se repite cada día a las
    /// 21:00. Dice si el que se repite ocupa un lugar y si sobrevive al recorte.
    static func runB() async {
        let run = await prepare()
        var requests: [UNNotificationRequest] = []
        for index in 1...70 {
            requests.append(request(run: run, id: "\(index)", body: "Aviso \(index) del S7",
                                    trigger: UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(index) * 3600, repeats: false)))
        }
        requests.append(request(run: run, id: repeatingSuffix, body: "Aviso diario del S7",
                                trigger: UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 21, minute: 0), repeats: true)))
        await add(requests, test: "B · 70 sueltos y 1 diario", run: run)
    }

    /// Cuántas pendientes hay ahora y cuántas ya llegaron al centro de
    /// notificaciones (para confirmar que el aviso de 2 min sí sonó).
    static func check() async {
        let pending = await center.pendingNotificationRequests().filter { $0.identifier.hasPrefix(prefix) }
        let delivered = await center.deliveredNotifications().filter { $0.request.identifier.hasPrefix(prefix) }
        let deliveredIDs = delivered.map { shortID($0.request.identifier) }.sorted().joined(separator: ", ")
        log(.ran, "revisión: \(pending.count) pendientes · \(delivered.count) entregadas\(deliveredIDs.isEmpty ? "" : " (\(deliveredIDs))")")
    }

    /// Borra todas las del spike, pendientes y entregadas.
    static func clearAll() async {
        let removed = await removeOurs()
        log(.note, "borradas \(removed) pendientes")
    }

    // MARK: - Detalle

    /// Borra lo anterior y espera a que de verdad se haya ido: Apple dice que
    /// el borrado corre aparte, en otro hilo [Docs Apple:
    /// `removePendingNotificationRequests(withIdentifiers:)`]. Devuelve un
    /// identificador nuevo para esta corrida, así nada viejo se confunde.
    private static func prepare() async -> String {
        let start = Date.now
        let removed = await removeOurs()
        var remaining = removed
        var tries = 0
        while remaining > 0, tries < 40 {
            try? await Task.sleep(for: .milliseconds(50))
            remaining = await center.pendingNotificationRequests().count { $0.identifier.hasPrefix(prefix) }
            tries += 1
        }
        let ms = Int(Date.now.timeIntervalSince(start) * 1000)
        log(.note, "borré \(removed) pendientes en \(ms) ms\(remaining > 0 ? "; quedaron \(remaining)" : "")")
        return String(Int(Date.now.timeIntervalSince1970) % 100_000)
    }

    private static func removeOurs() async -> Int {
        let ours = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: ours)
        let delivered = await center.deliveredNotifications().map(\.request.identifier).filter { $0.hasPrefix(prefix) }
        center.removeDeliveredNotifications(withIdentifiers: delivered)
        return ours.count
    }

    private static func request(run: String, id: String, body: String, trigger: UNNotificationTrigger) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = "Spike S7"
        content.body = body
        return UNNotificationRequest(identifier: "\(prefix)\(run)-\(id)", content: content, trigger: trigger)
    }

    private static func add(_ requests: [UNNotificationRequest], test: String, run: String) async {
        let start = Date.now
        var errors: [String] = []
        for request in requests {
            do {
                try await center.add(request)
            } catch {
                errors.append("\(shortID(request.identifier)): \(error)")
            }
        }
        let ms = Int(Date.now.timeIntervalSince(start) * 1000)
        let pending = await center.pendingNotificationRequests().filter { $0.identifier.hasPrefix("\(prefix)\(run)-") }
        let ids = pending.map { shortID($0.identifier) }
        let numbers = ids.compactMap(Int.init).sorted()
        var detail = "\(test): programé \(requests.count) en \(ms) ms · \(errors.count) errores · quedan \(pending.count) pendientes"
        if let first = numbers.first, let last = numbers.last {
            detail += " · sueltos del \(first) al \(last)\(missing(in: numbers))"
        }
        if ids.contains(repeatingSuffix) { detail += " · el diario sí está" } else if test.hasPrefix("B") { detail += " · el diario NO está" }
        if let firstError = errors.first { detail += " · primer error: \(firstError)" }
        log(errors.isEmpty ? .ran : .failed, detail)
    }

    /// Huecos dentro del rango que quedó, por si iOS no corta en orden.
    private static func missing(in numbers: [Int]) -> String {
        guard let first = numbers.first, let last = numbers.last else { return "" }
        let gaps = Set(first...last).subtracting(numbers).sorted()
        return gaps.isEmpty ? "" : " (faltan \(gaps.map(String.init).joined(separator: ", ")))"
    }

    /// "spike-s7-12345-7" → "7".
    private static func shortID(_ identifier: String) -> String {
        identifier.split(separator: "-").last.map(String.init) ?? identifier
    }

    static func log(_ kind: SpikeLogEntry.Kind, _ detail: String) {
        guard let container = AppGroup.containerURL() else { return }
        try? SpikeLog.notifications.append(SpikeLogEntry(date: .now, kind: kind, detail: detail), in: container)
    }
}
#endif
