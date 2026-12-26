import ActivityKit
import Foundation
import OrbitaCore
import OrbitaSurface

/// El adaptador de la Live Activity del ayuno (PLAN §7.3, D-031, D-076):
/// traduce lo que el sistema tiene, le pregunta a `LiveActivityPlan` qué
/// hacer y lo ejecuta. Lo llama `StatePublisher` en cada pasada.
///
/// Todo pasa dentro de una sola función `@concurrent`: `Activity` no es
/// `Sendable` y así ninguna cruza de un hilo a otro (igual que en el S1).
nonisolated enum LiveActivityScheduler {
    struct Outcome: Sendable {
        /// Los cambios que ya avisa una actividad: de esos no sale la
        /// notificación de 30 min (D-032).
        var covered: Set<LiveActivityPlan.Key> = []
        var requested = 0
        var ended = 0
        var updated = 0
        var failures: [String] = []
        var enabled = true
        /// "Mostrar la Live Activity" (#25): qué pasó, y si iOS rechazó el pedido.
        var shown: LiveActivityPlan.Shown?
        var showFailed = false
    }

    /// - `canRequest`: la app está en primer plano. Solo así se puede pedir
    ///   una actividad [Docs Apple: `LiveActivityIntent`, "your app needs to
    ///   be in the foreground to start a Live Activity"]. Fuera de ella (el
    ///   refresco en segundo plano) solo se terminan y actualizan.
    @concurrent
    ///
    /// - `showNow`: "Mostrar la Live Activity" (#25, D-077): la del
    ///   siguiente cambio, ya. Los pedidos a mano se anotan aparte
    ///   (`Ledger.manual`) para que su aviso de 30 min siga siendo notificación.
    static func reconcile(_ snapshot: SurfaceSnapshot, now: Date, timeZone: TimeZone, canRequest: Bool, showNow: Bool = false) async -> Outcome {
        var outcome = Outcome()
        // Si la persona apagó las Live Activities de Órbita, no se pide nada
        // y todos los avisos van por notificación.
        outcome.enabled = ActivityAuthorizationInfo().areActivitiesEnabled
        let cues = LiveActivityPlan.cues(for: snapshot.timeline(in: timeZone), now: now)
        let activities = Activity<FastActivityAttributes>.activities
        let existing = activities.map { activity in
            LiveActivityPlan.Existing(
                id: activity.id,
                cue: LiveActivityCue(activity.attributes, activity.content.state),
                state: state(activity.activityState),
                isRehearsal: activity.attributes.isRehearsal
            )
        }
        var ledger = Ledger.load()
        var manual = Ledger.load(Ledger.manualKey)
        let decision = LiveActivityPlan.reconcile(
            cues: cues, existing: existing, requested: ledger, now: now, canRequest: canRequest && outcome.enabled, showNow: showNow
        )
        outcome.shown = decision.shown

        for id in decision.end {
            guard let activity = activities.first(where: { $0.id == id }) else { continue }
            await activity.end(nil, dismissalPolicy: .immediate)
            outcome.ended += 1
        }
        for update in decision.update {
            guard let activity = activities.first(where: { $0.id == update.id }) else { continue }
            await activity.update(content(for: update.cue))
            outcome.updated += 1
        }
        for request in decision.request {
            do {
                try Self.request(request.cue, start: request.start, staleDate: request.staleDate)
                ledger.insert(request.cue.key)
                if request.isManual { manual.insert(request.cue.key) }
                outcome.requested += 1
            } catch {
                if request.isManual { outcome.showFailed = true }
                outcome.failures.append("\(request.cue.date.formatted(date: .omitted, time: .shortened)): \(error)")
            }
        }

        ledger = LiveActivityPlan.prune(ledger, now: now)
        manual = LiveActivityPlan.prune(manual, now: now)
        Ledger.save(ledger)
        Ledger.save(manual, Ledger.manualKey)
        outcome.covered = outcome.enabled ? LiveActivityPlan.covered(kept: decision.kept, requested: ledger, manual: manual, now: now) : []
        return outcome
    }

    #if DEBUG
    /// Pestaña Pruebas (#93, D-079): termina todas, también las programadas,
    /// y olvida lo pedido, para que el estado nuevo empiece de cero.
    ///
    /// Espera a que el sistema las marque terminadas (2 s como mucho): si se
    /// pone el mismo estado dos veces seguidas, la vieja tiene el mismo
    /// cambio que la nueva y parecería que ya está pedida.
    @concurrent
    static func endAllAndForget() async {
        for activity in Activity<FastActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        for _ in 0..<20 where Activity<FastActivityAttributes>.activities.contains(where: { state($0.activityState) != .ended }) {
            try? await Task.sleep(for: .milliseconds(100))
        }
        Ledger.save([])
        Ledger.save([], Ledger.manualKey)
    }
    #endif

    // MARK: - Pedir

    /// Pide la actividad de `cue`. Con `start`, programada: aparece sola a esa
    /// hora aunque la app esté cerrada, con su aviso (iOS 26) [Docs Apple:
    /// `request(attributes:content:pushType:style:alertConfiguration:start:)`].
    /// Sin `start` (ya es hora), inmediata y sin aviso.
    static func request(_ cue: LiveActivityCue, start: Date?, staleDate: Date, isRehearsal: Bool = false) throws {
        let attributes = FastActivityAttributes(cue, isRehearsal: isRehearsal)
        let content = ActivityContent(state: FastActivityContent(cue), staleDate: staleDate)
        if let start {
            _ = try Activity.request(
                attributes: attributes,
                content: content,
                pushType: nil,
                style: .standard,
                alertConfiguration: alert(for: cue),
                start: start
            )
        } else {
            _ = try Activity.request(attributes: attributes, content: content, pushType: nil, style: .standard)
        }
    }

    /// El contenido de `cue`, desactualizado a la hora del cambio.
    static func content(for cue: LiveActivityCue) -> ActivityContent<FastActivityContent> {
        ActivityContent(state: FastActivityContent(cue), staleDate: cue.date)
    }

    /// El aviso con que aparece: es el de 30 min (D-031), con los mismos
    /// textos que la notificación que reemplaza (D-072).
    static func alert(for cue: LiveActivityCue) -> AlertConfiguration {
        let title: String
        let body: String
        switch cue.kind {
        case .fastStarts:
            title = String(localized: "Última llamada", comment: "Aviso 30 min antes de empezar el ayuno")
            let duration = ReminderContent.duration(cue.fastEnd.timeIntervalSince(cue.fastStart))
            body = String(localized: "Tu ayuno de \(duration) empieza a las \(ReminderContent.time(cue.fastStart)).")
        case .fastEnds:
            title = String(localized: "Tu ventana abre pronto", comment: "Aviso 30 min antes de terminar el ayuno")
            body = String(localized: "Tu ayuno termina a las \(ReminderContent.time(cue.fastEnd)).")
        }
        // Ya van traducidos: como llave no existen en el catálogo y se muestran tal cual.
        return AlertConfiguration(
            title: LocalizedStringResource(String.LocalizationValue(title)),
            body: LocalizedStringResource(String.LocalizationValue(body)),
            sound: .default
        )
    }

    private static func state(_ state: ActivityState) -> LiveActivityPlan.Existing.State {
        switch state {
        case .pending: .pending
        case .active: .active
        case .stale: .stale
        case .ended, .dismissed: .ended
        @unknown default: .ended
        }
    }

    // MARK: - Bitácora de lo pedido

    /// Los cambios que ya se pidieron, para no volver a pedir uno que la
    /// persona quitó de la pantalla. Solo la app pide, así que vive en sus
    /// `UserDefaults`.
    enum Ledger {
        static let key = "liveActivity.requested"
        /// Los pedidos a mano ("Mostrar la Live Activity", #25). También
        /// están en `key`; aquí solo para saber que su aviso de 30 min va
        /// por notificación.
        static let manualKey = "liveActivity.manual"

        static func load(_ key: String = Ledger.key) -> Set<LiveActivityPlan.Key> {
            let raw = UserDefaults.standard.stringArray(forKey: key) ?? []
            return Set(raw.compactMap(decode))
        }

        static func save(_ keys: Set<LiveActivityPlan.Key>, _ key: String = Ledger.key) {
            UserDefaults.standard.set(keys.map(encode).sorted(), forKey: key)
        }

        static func encode(_ key: LiveActivityPlan.Key) -> String {
            "\(key.kind == .fastStarts ? "start" : "end")|\(key.date.timeIntervalSinceReferenceDate)"
        }

        static func decode(_ raw: String) -> LiveActivityPlan.Key? {
            let parts = raw.split(separator: "|")
            guard parts.count == 2, let seconds = TimeInterval(parts[1]) else { return nil }
            return .init(kind: parts[0] == "start" ? .fastStarts : .fastEnds, date: Date(timeIntervalSinceReferenceDate: seconds))
        }
    }
}
