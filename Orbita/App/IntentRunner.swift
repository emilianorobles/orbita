import ActivityKit
import AppIntents
import Foundation
import OrbitaCore
import OrbitaData
import OrbitaDesign
import OrbitaIntents

/// Lo que la app le presta a los intents de `OrbitaIntents` (#25, D-077).
/// Se registra al arrancar en `OrbitaApp.init` con `AppDependencyManager`
/// [Docs Apple], antes de que el sistema pueda correr cualquier intent.
///
/// Es `nonisolated` porque los intents corren fuera del hilo principal y la
/// dependencia tiene que ser `Sendable`; el trabajo salta a `IntentRunner`.
nonisolated struct AppIntentHost: IntentHost {
    func adjust(_ action: FastIntentPlan.Action) async -> String {
        await IntentRunner.adjust(action)
    }

    func showLiveActivity() async -> String {
        await IntentRunner.showLiveActivity()
    }

    func open(_ screen: OrbitaScreen) async {
        await AppNavigation.shared.open(screen)
    }

    /// Llamar una sola vez, al arrancar la app.
    static func register() {
        AppDependencyManager.shared.add(dependency: AppIntentHost() as any IntentHost)
    }
}

/// Un solo camino (PLAN §7.1): asentar, decidir con `FastIntentPlan` (la
/// misma regla que la pestaña Ayuno), correr el mismo comando, publicar y
/// contestar.
enum IntentRunner {
    static func adjust(_ action: FastIntentPlan.Action) async -> String {
        guard let commands = LocalStore.commands else { return IntentReply.failed }
        let now = Moment.current()
        _ = try? await commands.settle(now: now)
        guard let timeline = try? await commands.timeline(around: now) else { return IntentReply.failed }
        let outcome = FastIntentPlan.resolve(action, timeline: timeline, now: now.date)

        var result: FastCommandOutcome?
        do {
            switch outcome {
            case .endFast(let slotKey, let at, _), .endExtra(let slotKey, let at, _):
                result = try await commands.endFast(slotKey: slotKey, at: at, now: now, commandID: UUID())
            case .startedLate(let slotKey, let at):
                result = try await commands.startedLate(slotKey: slotKey, at: at, now: now, commandID: UUID())
            case .skip(let slotKey, _, _):
                result = try await commands.skip(slotKey: slotKey, now: now, commandID: UUID())
            default:
                break
            }
        } catch {
            return IntentReply.failed
        }

        if outcome.runsCommand {
            _ = await StatePublisher.publishFromIntent()
        }
        return IntentReply.text(for: outcome, result: result, now: now.date)
    }

    static func showLiveActivity() async -> String {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return IntentReply.activitiesDisabled }
        let live = await StatePublisher.publishFromIntent(showActivity: true)
        return IntentReply.text(for: live, now: .now)
    }
}

/// Las respuestas de los intents, ya traducidas (String Catalog de la app).
/// Neutras y sin sermones (D-012, D-016).
enum IntentReply {
    static var failed: String {
        String(localized: "No se pudo hacer el ajuste. Ábrelo en Órbita para revisarlo.", comment: "Respuesta de un intent cuando falla la base")
    }

    static var activitiesDisabled: String {
        String(localized: "Las Live Activities de Órbita están apagadas. Actívalas en Ajustes > Órbita.", comment: "Respuesta de Mostrar la Live Activity si están apagadas")
    }

    static func text(for outcome: FastIntentPlan.Outcome, result: FastCommandOutcome?, now: Date) -> String {
        switch outcome {
        case .endFast(_, _, let credit):
            let percent = credit.formatted(.percent.precision(.fractionLength(0)))
            return String(localized: "Terminaste tu ayuno con el \(percent) de tu plan. Puedes corregirlo en Historial.", comment: "Respuesta de Terminar el ayuno")
        case .endExtra(_, _, let extra):
            return String(localized: "Terminaste tus horas extra: \(ReminderContent.duration(extra)) después de tu meta.", comment: "Respuesta de Terminar el ayuno en horas extra")
        case .startedLate(_, let at):
            if result == .unchanged {
                return String(localized: "Tu ayuno ya contaba desde las \(ReminderContent.time(at)).", comment: "Respuesta de Empecé más tarde si no cambió nada")
            }
            return String(localized: "Listo: tu ayuno cuenta desde las \(ReminderContent.time(at)).", comment: "Respuesta de Empecé más tarde")
        case .skip(_, let isOngoing, let start):
            if isOngoing {
                return String(localized: "Hoy es día de descanso. Tu racha no se rompe y lo puedes deshacer en la app mientras dure.", comment: "Respuesta de Hoy no ayuno durante el ayuno")
            }
            return String(localized: "Hoy no ayunas: el ayuno de las \(ReminderContent.time(start)) queda como día de descanso. Tu racha no se rompe.", comment: "Respuesta de Hoy no ayuno antes de empezar")
        case .notFasting(let next?):
            return String(localized: "No estás ayunando. Tu próximo ayuno empieza \(GlanceFormat.when(next, now: now)).", comment: "Respuesta de Terminar el ayuno sin ayuno en curso; la hora viene como «a las 20:00» o «mañana a las 20:00»")
        case .notFasting(nil):
            return String(localized: "No estás ayunando.", comment: "Respuesta de Terminar el ayuno sin ayuno en curso ni por delante")
        case .notStartedYet(let start):
            return String(localized: "Tu ayuno empieza \(GlanceFormat.when(start, now: now)). Usa «Empecé más tarde» cuando ya hayas empezado.", comment: "Respuesta de Empecé más tarde antes de que empiece el ayuno")
        case .startOutOfRange(let earliest, let latest):
            return String(localized: "Elige una hora entre las \(ReminderContent.time(earliest)) y las \(ReminderContent.time(latest)).", comment: "Respuesta de Empecé más tarde con una hora imposible")
        case .pastGoal:
            return String(localized: "Tu ayuno ya pasó su meta. Corrige el inicio en Historial.", comment: "Respuesta de Empecé más tarde en horas extra")
        case .alreadyRestDay(let until):
            return String(localized: "Hoy ya es día de descanso, hasta \(GlanceFormat.when(until, now: now)).", comment: "Respuesta si el día ya está marcado como descanso")
        case .nothingToSkip(let next?):
            return String(localized: "Hoy ya no tienes un ayuno por empezar. El siguiente empieza \(GlanceFormat.when(next, now: now)).", comment: "Respuesta de Hoy no ayuno si ya no queda ayuno hoy")
        case .nothingToSkip(nil):
            return String(localized: "Hoy ya no tienes un ayuno por empezar.", comment: "Respuesta de Hoy no ayuno sin ayunos por delante")
        case .noSchedule:
            return String(localized: "Todavía no tienes un horario de ayuno. Créalo en Órbita.", comment: "Respuesta de un intent sin horario")
        }
    }

    static func text(for live: LiveActivityScheduler.Outcome?, now: Date) -> String {
        guard let live, !live.showFailed, let shown = live.shown else {
            return String(localized: "iOS no dejó mostrarla ahora. Vuelve a intentarlo desde Órbita.", comment: "Respuesta de Mostrar la Live Activity si el sistema la rechaza")
        }
        switch shown {
        case .requested(let cue):
            let time = ReminderContent.time(cue.date)
            let base = cue.kind == .fastEnds
                ? String(localized: "Listo: en tu pantalla de bloqueo ves cuánto falta para que tu ventana abra a las \(time).", comment: "Respuesta de Mostrar la Live Activity antes de abrir la ventana")
                : String(localized: "Listo: en tu pantalla de bloqueo ves cuánto falta para que tu ayuno empiece a las \(time).", comment: "Respuesta de Mostrar la Live Activity antes de empezar el ayuno")
            guard cue.date.timeIntervalSince(now) > LiveActivityPlan.systemLifetime else { return base }
            let limit = String(localized: "iOS la quita después de 8 horas; el aviso de 30 min te llega igual.", comment: "Segunda parte de la respuesta si el cambio está a más de 8 h")
            return base + " " + limit
        case .alreadyShowing:
            return String(localized: "Ya está en tu pantalla de bloqueo.", comment: "Respuesta de Mostrar la Live Activity si ya está")
        case .nothingAhead:
            return String(localized: "No tienes un ayuno por delante. Revisa tu horario en Órbita.", comment: "Respuesta de Mostrar la Live Activity sin cambios por delante")
        case .noRoom:
            return String(localized: "No cabe otra Live Activity. Quita alguna de tu pantalla de bloqueo y vuelve a intentarlo.", comment: "Respuesta de Mostrar la Live Activity sin lugar")
        }
    }
}
