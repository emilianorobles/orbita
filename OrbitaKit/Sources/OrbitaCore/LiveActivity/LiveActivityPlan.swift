import Foundation

/// Qué Live Activities del ayuno tocan y qué hacer con las que ya hay
/// (PLAN §7.3, D-031, D-076).
///
/// Es puro: la hora llega como parámetro y no sabe nada de ActivityKit. El
/// adaptador de la app (`LiveActivityScheduler`) le pasa lo que el sistema
/// tiene y ejecuta lo que esto decide.
///
/// Las reglas salen del spike S1 (D-031):
/// - una actividad por cambio (inicio del ayuno o apertura de la ventana),
///   identificada por su tipo y su hora (`Key`): el sistema no evita duplicados;
/// - aparece `lead` antes del cambio (30 min) y se desactualiza a la hora del
///   cambio, cuando muestra el estado nuevo;
/// - se termina `linger` después del cambio (15 min) si la app corre, o con el
///   botón "Listo": el sistema no la quita solo;
/// - nunca más de `maxActivities` (4) entre pendientes y activas; el límite
///   del sistema es 5;
/// - solo se pide con la app en primer plano, o desde un `LiveActivityIntent`.
///
/// "Mostrar la Live Activity" (#25, D-077) pide a mano la del siguiente
/// cambio, al instante y sin aviso, en lugar de la programada.
public enum LiveActivityPlan {
    /// Lo más que dura una actividad activa: después el sistema la termina,
    /// la quita de la isla y la deja hasta 4 h más en la pantalla de bloqueo
    /// [Docs Apple: ActivityKit, "Displaying live data with Live Activities"].
    public static let systemLifetime: TimeInterval = 8 * 3600

    public struct Options: Hashable, Sendable {
        /// Cuánto antes del cambio aparece. Es también el aviso de 30 min
        /// (D-032): sale a la misma hora que "Última llamada".
        public var lead: TimeInterval
        /// Cuánto después del cambio se termina si la app corre.
        public var linger: TimeInterval
        /// Pendientes más activas a la vez. El sistema admite 5 y la sexta
        /// falla (S1); se deja un lugar libre.
        public var maxActivities: Int

        public init(lead: TimeInterval = 30 * 60, linger: TimeInterval = 15 * 60, maxActivities: Int = 4) {
            self.lead = lead
            self.linger = linger
            self.maxActivities = maxActivities
        }
    }

    /// Qué cambio anuncia una actividad: su tipo y su hora. Con "Empecé más
    /// tarde" la hora del fin se mueve y la llave cambia: la actividad vieja
    /// sobra y se pide otra.
    public struct Key: Hashable, Sendable {
        public var kind: FastTransition.Kind
        public var date: Date

        public init(kind: FastTransition.Kind, date: Date) {
            self.kind = kind
            self.date = date
        }
    }

    /// Lo que el sistema tiene, ya traducido.
    public struct Existing: Hashable, Sendable {
        public enum State: Hashable, Sendable {
            case pending
            case active
            case stale
            /// Terminada o quitada por la persona: ya no cuenta.
            case ended
        }

        public var id: String
        public var cue: LiveActivityCue
        public var state: State
        /// Pedida desde Debug para probar: no corresponde a ningún cambio real.
        public var isRehearsal: Bool

        public init(id: String, cue: LiveActivityCue, state: State, isRehearsal: Bool = false) {
            self.id = id
            self.cue = cue
            self.state = state
            self.isRehearsal = isRehearsal
        }
    }

    /// Una actividad por pedir.
    public struct Request: Hashable, Sendable {
        public var cue: LiveActivityCue
        /// Cuándo aparece; `nil` si ya es hora (se pide sin programar y sin aviso).
        public var start: Date?
        /// A la hora del cambio: la vista muestra el estado nuevo.
        public var staleDate: Date
        /// Pedida a mano ("Mostrar la Live Activity"): aparece ya, sin aviso.
        public var isManual = false
    }

    /// Lo que hay que hacer, en este orden: terminar, actualizar y pedir.
    public struct Decision: Hashable, Sendable {
        public var end: [String] = []
        public var update: [Update] = []
        public var request: [Request] = []
        /// Los cambios que ya tienen actividad y se quedan.
        public var kept: Set<Key> = []
        /// Qué pasó con el pedido a mano; `nil` si no se pidió.
        public var shown: Shown?

        public struct Update: Hashable, Sendable {
            public var id: String
            public var cue: LiveActivityCue
        }
    }

    /// El resultado de "Mostrar la Live Activity".
    public enum Shown: Hashable, Sendable {
        /// Se pidió la del siguiente cambio; reemplaza a la programada.
        case requested(LiveActivityCue)
        /// La del siguiente cambio ya está en pantalla.
        case alreadyShowing(LiveActivityCue)
        /// No hay ningún cambio por delante (sin horario o sin plan).
        case nothingAhead
        /// No cabe otra: el sistema admite 5 y todas están ocupadas.
        case noRoom
    }

    // MARK: - Qué cambios

    /// Los cambios que pueden llevar actividad desde `now`: los próximos
    /// `maxActivities` y el último que pasó, si fue hace menos de `linger`
    /// (para no terminar antes de tiempo la que muestra el estado nuevo).
    ///
    /// De los que pasaron solo cuenta el último: si empezaste y terminaste un
    /// ayuno en menos de `linger`, "Ayunando" ya no es cierto y la actividad
    /// del inicio sobra.
    public static func cues(for timeline: FastingTimeline, now: Date, options: Options = Options()) -> [LiveActivityCue] {
        let since = now.addingTimeInterval(-options.linger)
        let transitions = timeline.transitions(after: since, limit: options.maxActivities * 2)
        var result: [LiveActivityCue] = []
        var upcoming = 0
        for transition in transitions {
            if transition.date > now {
                guard upcoming < options.maxActivities else { break }
                upcoming += 1
            }
            if let cue = LiveActivityCue(transition, in: timeline) {
                // Las que pasaron van primero y en orden: cada una reemplaza
                // a la anterior.
                if transition.date <= now { result.removeAll() }
                result.append(cue)
            }
        }
        return result
    }

    // MARK: - Qué hacer

    /// Compara lo que hay con lo que toca.
    ///
    /// - `requested`: los cambios que ya se pidieron antes (bitácora de la
    ///   app). Uno que la persona quitó de la pantalla no se vuelve a pedir.
    /// - `canRequest`: la app está en primer plano o corre un
    ///   `LiveActivityIntent`. Si no, solo se termina y se actualiza (el
    ///   refresco en segundo plano).
    /// - `showNow`: "Mostrar la Live Activity". La del siguiente cambio se
    ///   pide al instante y reemplaza a la programada (se termina la
    ///   pendiente): así nunca hay dos del mismo cambio. Puede usar el lugar
    ///   que se deja libre. No trae aviso, así que el de 30 min lo da la
    ///   notificación (`covered(kept:requested:manual:now:)`).
    public static func reconcile(
        cues: [LiveActivityCue],
        existing: [Existing],
        requested: Set<Key>,
        now: Date,
        canRequest: Bool,
        showNow: Bool = false,
        options: Options = Options()
    ) -> Decision {
        var decision = Decision()
        let wanted = Dictionary(cues.map { ($0.key, $0) }, uniquingKeysWith: { first, _ in first })
        var slots = 0
        var reRequest: [LiveActivityCue] = []

        for activity in existing where activity.state != .ended {
            let key = activity.cue.key
            // Desactualizada: ya pasó `linger` después de su cambio.
            if activity.cue.date.addingTimeInterval(options.linger) <= now {
                decision.end.append(activity.id)
                continue
            }
            if activity.isRehearsal {
                slots += 1
                continue
            }
            // Ya no corresponde (un ajuste del día) o es un duplicado.
            guard let cue = wanted[key], !decision.kept.contains(key) else {
                decision.end.append(activity.id)
                continue
            }
            if cue != activity.cue {
                // Una pendiente se cambia pidiéndola de nuevo: `update` sobre
                // una que no ha empezado no está probado (S1 solo probó `end`).
                if activity.state == .pending, canRequest {
                    decision.end.append(activity.id)
                    reRequest.append(cue)
                    continue
                }
                decision.update.append(.init(id: activity.id, cue: cue))
            }
            decision.kept.insert(key)
            slots += 1
        }

        guard canRequest else { return decision }

        var taken = decision.kept
        if showNow {
            if let target = cues.first(where: { $0.date > now }) {
                let key = target.key
                let live = existing.filter { $0.cue.key == key && $0.state != .ended && !$0.isRehearsal && !decision.end.contains($0.id) }
                if decision.kept.contains(key), live.contains(where: { $0.state == .active || $0.state == .stale }) {
                    decision.shown = .alreadyShowing(target)
                } else {
                    // La programada que espera se cambia por la de ahora.
                    for pending in live where pending.state == .pending {
                        decision.end.append(pending.id)
                        slots -= 1
                    }
                    decision.kept.remove(key)
                    reRequest.removeAll { $0.key == key }
                    if slots < options.maxActivities + 1 {
                        decision.request.append(Request(cue: target, start: nil, staleDate: target.date, isManual: true))
                        slots += 1
                        taken.insert(key)
                        decision.shown = .requested(target)
                    } else {
                        decision.shown = .noRoom
                    }
                }
            } else {
                decision.shown = .nothingAhead
            }
        }

        for cue in cues where cue.date > now && !taken.contains(cue.key) {
            let isReplacement = reRequest.contains(cue)
            guard isReplacement || !requested.contains(cue.key) else { continue }
            guard slots < options.maxActivities else { break }
            let start = cue.date.addingTimeInterval(-options.lead)
            decision.request.append(Request(cue: cue, start: start > now ? start : nil, staleDate: cue.date))
            slots += 1
        }
        return decision
    }

    // MARK: - Bitácora y avisos

    /// La bitácora de lo pedido, sin lo que ya pasó hace más de `linger`.
    public static func prune(_ requested: Set<Key>, now: Date, options: Options = Options()) -> Set<Key> {
        requested.filter { $0.date.addingTimeInterval(options.linger) > now }
    }

    /// Los cambios que ya avisa una Live Activity: los que tienen una
    /// pendiente o activa y los que se pidieron antes (si la persona la
    /// quitó, ya la vio). Los demás los avisan las notificaciones
    /// (`FastReminderPlan.Options.liveActivityCovers`, D-032).
    ///
    /// `manual`: los pedidos a mano. Aparecen sin aviso y el sistema los
    /// termina a las 8 h, así que su aviso de 30 min sigue siendo la
    /// notificación (D-077).
    public static func covered(kept: Set<Key>, requested: Set<Key>, manual: Set<Key> = [], now: Date) -> Set<Key> {
        kept.union(requested).subtracting(manual).filter { $0.date > now }
    }
}

/// Lo que anuncia una actividad: el cambio y las fechas que la vista
/// necesita para la cuenta, la barra y el dial (D-076).
///
/// - Antes del cambio: cuánto falta y la barra de la fase que termina.
/// - Después (desactualizada): la fase nueva y cuánto falta para la siguiente.
public struct LiveActivityCue: Hashable, Sendable {
    public var kind: FastTransition.Kind
    /// La hora del cambio.
    public var date: Date
    /// El ayuno del que se trata: el que empieza o el que termina.
    public var fastStart: Date
    public var fastEnd: Date
    /// Inicio de la ventana anterior al ayuno que empieza (`fastStarts`), o
    /// `nil` si no hay (primer ayuno, o venía de un "Hoy no ayuno").
    public var windowStart: Date?
    /// Fin de la ventana que abre (`fastEnds`): el siguiente ayuno, o `nil`
    /// si no hay otro.
    public var windowEnd: Date?

    public init(kind: FastTransition.Kind, date: Date, fastStart: Date, fastEnd: Date, windowStart: Date? = nil, windowEnd: Date? = nil) {
        self.kind = kind
        self.date = date
        self.fastStart = fastStart
        self.fastEnd = fastEnd
        self.windowStart = windowStart
        self.windowEnd = windowEnd
    }

    public var key: LiveActivityPlan.Key { .init(kind: kind, date: date) }

    /// El cambio `transition`, con lo que viene antes y después según `phase(at:)`.
    init?(_ transition: FastTransition, in timeline: FastingTimeline) {
        let occurrence = transition.occurrence
        guard let end = occurrence.end else { return nil }
        switch transition.kind {
        case .fastStarts:
            var windowStart: Date?
            if case .window(_, let previous?) = timeline.phase(at: transition.date.addingTimeInterval(-1)), !previous.isSkipped {
                windowStart = previous.end ?? previous.plannedEnd
            }
            self.init(kind: .fastStarts, date: transition.date, fastStart: occurrence.start, fastEnd: end, windowStart: windowStart)
        case .fastEnds:
            var windowEnd: Date?
            if case .window(let until, _) = timeline.phase(at: transition.date.addingTimeInterval(1)) {
                windowEnd = until
            }
            self.init(kind: .fastEnds, date: transition.date, fastStart: occurrence.start, fastEnd: end, windowEnd: windowEnd)
        }
    }

    /// Lo que se llena en la barra antes del cambio: la fase que termina.
    public var closingPhase: ClosedRange<Date>? {
        switch kind {
        case .fastStarts: windowStart.flatMap { $0 < date ? $0...date : nil }
        case .fastEnds: fastStart < date ? fastStart...date : nil
        }
    }

    /// Lo que cuenta la vista desactualizada: la fase nueva hasta su fin.
    public var openingPhase: ClosedRange<Date>? {
        switch kind {
        case .fastStarts: date < fastEnd ? date...fastEnd : nil
        case .fastEnds: windowEnd.flatMap { date < $0 ? date...$0 : nil }
        }
    }
}

extension LiveActivityCue {
    /// El dial de la actividad a las `now` en la zona de `calendar`: el
    /// mismo que Hoy, armado solo con las fechas del cambio.
    ///
    /// - Antes de que empiece el ayuno: la ventana anterior llenándose y el
    ///   arco del ayuno por delante, al 28 %.
    /// - Ayunando: la parte recorrida del arco.
    /// - Después del ayuno: el arco completo y la ventana llenándose.
    public func dial(at now: Date, calendar: Calendar) -> TodayDial {
        let start = TodayDial.minute(of: fastStart, in: calendar)
        let planned = min(fastEnd.timeIntervalSince(fastStart) / 60, TodayDial.maxMinutes)
        let rest = TodayDial.maxMinutes - planned
        let nowMinute = TodayDial.minute(of: now, in: calendar)

        if now < fastStart {
            guard let windowStart, windowStart < fastStart else {
                return TodayDial(
                    fastStartMinute: start, fastMinutes: planned, fastProgress: 0, extraMinutes: 0,
                    windowStartMinute: start + planned, windowMinutes: rest, windowProgress: 0, nowMinute: nowMinute
                )
            }
            let window = fastStart.timeIntervalSince(windowStart) / 60
            return TodayDial(
                fastStartMinute: start, fastMinutes: planned, fastProgress: 0, extraMinutes: 0,
                windowStartMinute: TodayDial.minute(of: windowStart, in: calendar),
                windowMinutes: min(window, rest),
                windowProgress: TodayDial.fraction(now.timeIntervalSince(windowStart) / 60, of: window),
                nowMinute: nowMinute
            )
        }

        let window = TodayDial.windowLength(from: fastEnd, to: windowEnd, fastMinutes: planned)
        let inWindow = now >= fastEnd
        let windowTotal = windowEnd.map { $0.timeIntervalSince(fastEnd) / 60 } ?? window
        return TodayDial(
            fastStartMinute: start,
            fastMinutes: planned,
            fastProgress: inWindow ? 1 : TodayDial.fraction(now.timeIntervalSince(fastStart) / 60, of: planned),
            extraMinutes: 0,
            windowStartMinute: start + planned,
            windowMinutes: window,
            windowProgress: inWindow ? TodayDial.fraction(now.timeIntervalSince(fastEnd) / 60, of: windowTotal) : 0,
            nowMinute: nowMinute
        )
    }
}
