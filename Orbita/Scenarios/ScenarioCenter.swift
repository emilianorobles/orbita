#if DEBUG
import Foundation
import Observation
import OrbitaCore
import OrbitaData

/// Solo Debug: pone la app en un estado de prueba (#93, D-079).
///
/// Se pide con `apply(_:)`, que publica como cualquier cambio. El trabajo
/// pasa en `arrange(_:using:)`, dentro de la pasada de `StatePublisher`: como
/// solo corre una a la vez, ninguna otra publicación ve el estado a medias.
@Observable
final class ScenarioCenter {
    static let shared = ScenarioCenter()

    /// En el simulador, `ORBITA_SCENARIO=<estado>` (el nombre del caso de
    /// `TestScenario`) lo pone al abrir, sin preguntar.
    static let environmentKey = "ORBITA_SCENARIO"
    static var requested: TestScenario? {
        ProcessInfo.processInfo.environment[environmentKey].flatMap(TestScenario.init(rawValue:))
    }

    /// El estado puesto. Sobrevive a cerrar la app.
    struct Placed: Codable {
        var scenario: TestScenario
        /// El horario que creó: si la base tiene otro, no lo puso un botón.
        var scheduleID: UUID
        var date: Date
    }

    private(set) var placed: Placed? = ScenarioCenter.load()
    private(set) var isApplying = false
    private(set) var failure: String?
    /// Sube con cada estado puesto: las pantallas vuelven a leer la base.
    private(set) var revision = 0

    /// Los segundos con los que se abre Respira tras tocar su botón (#98).
    /// `MainView` pasa a Ayuno, `FastingView` la presenta y `BreathView` lo toma.
    private(set) var breathStart: TimeInterval?

    /// 30 s antes de los 10 minutos: alcanza para ver un par de ciclos.
    static let nearEndBreath = BreathView.duration - 30

    private static let defaultsKey = "scenario.placed"

    private init() {}

    func apply(_ scenario: TestScenario) async {
        guard !isApplying else { return }
        isApplying = true
        await StatePublisher.publishScenario(scenario)
        isApplying = false
        revision += 1
    }

    /// Respira no guarda nada en la base, así que no es un `TestScenario`:
    /// pone un ayuno a la mitad y la abre ya avanzada.
    func applyBreath() async {
        await apply(.fasting)
        if failure == nil { breathStart = Self.nearEndBreath }
    }

    func takeBreathStart() -> TimeInterval? {
        defer { breathStart = nil }
        return breathStart
    }

    /// Si la base tiene un horario que no creó un botón: reemplazarlo pide confirmar.
    func hasOwnData() async -> Bool {
        guard let schedules = try? await LocalStore.commands?.schedules() else { return false }
        let mine = placed.map { [$0.scheduleID, TestScenario.secondScheduleID(for: $0.scheduleID)] } ?? []
        return schedules.contains { !mine.contains($0.id) }
    }

    /// Limpia lo del estado anterior y arma el nuevo. Solo lo llama `StatePublisher`.
    func arrange(_ scenario: TestScenario, using commands: FastingCommands) async {
        failure = nil
        await LiveActivityScheduler.endAllAndForget()
        await NotificationCenterScheduler().removeAll()
        // La hora se lee aquí y no antes: terminar las actividades tarda.
        let now = Moment.current()
        let id = UUID()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = now.timeZone
        do {
            let steps = scenario.steps(now: now.date, calendar: calendar, scheduleID: id)
            try await commands.replaceAll(with: steps, timeZone: now.timeZone)
            save(Placed(scenario: scenario, scheduleID: id, date: now.date))
        } catch {
            failure = "No se pudo poner «\(scenario.title)»: \(error)"
            save(nil)
        }
    }

    private func save(_ new: Placed?) {
        placed = new
        UserDefaults.standard.set(new.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.defaultsKey)
    }

    private static func load() -> Placed? {
        UserDefaults.standard.data(forKey: defaultsKey).flatMap { try? JSONDecoder().decode(Placed.self, from: $0) }
    }

    /// La línea de tiempo de un estado en una base en memoria: para la
    /// galería de widgets, que los muestra todos sin tocar tus datos.
    static func preview(_ scenario: TestScenario, now: Moment) async -> FastingTimeline? {
        guard let container = try? OrbitaStore.inMemory() else { return nil }
        let commands = FastingCommands(modelContainer: container)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = now.timeZone
        let steps = scenario.steps(now: now.date, calendar: calendar, scheduleID: UUID())
        do {
            try await commands.replaceAll(with: steps, timeZone: now.timeZone)
            try await commands.settle(now: now)
            return try await commands.timeline(around: now)
        } catch {
            return nil
        }
    }
}

extension TestScenario {
    /// El nombre del botón: es el que citan las listas de pruebas de los PRs.
    var title: String {
        switch self {
        case .fastSoon: "El ayuno empieza en 2 min"
        case .justStarted: "Ayuno recién empezado"
        case .fasting: "A la mitad del ayuno"
        case .milestoneSoon: "Un hito del cuerpo en 2 min"
        case .lastHour: "Última hora"
        case .windowSoon: "La ventana abre en 2 min"
        case .goal: "Meta cumplida"
        case .extra: "Horas extra"
        case .rest: "Hoy no ayuno"
        case .window: "Ventana a la mitad"
        case .first: "Primer ayuno"
        case .lastCallAlert: "«Última llamada» en 2 min"
        case .windowSoonAlert: "«Tu ventana abre pronto» en 2 min"
        case .twoSchedules: "Dos horarios y ayunos distintos"
        case .monthAway: "Un mes sin abrir la app"
        case .none: "Sin horario"
        }
    }

    var detail: String {
        switch self {
        case .fastSoon: "Ventana abierta. La Live Activity sale al instante, sin aviso."
        case .justStarted: "Empezó hace 2 min."
        case .fasting: "8 de 16 h."
        case .milestoneSoon: "Llega a las 12 h de 16: la tarjeta de Hoy cambia sola."
        case .lastHour: "Faltan 25 min. La Live Activity sale al instante, sin aviso."
        case .windowSoon: "Al llegar suena «¡Ayuno completo!»."
        case .goal: "Terminó hace 10 min: ofrece «Sigo ayunando»."
        case .extra: "Vas 1 h 40 min arriba de la meta, hasta que lo termines."
        case .rest: "Habría empezado hace 2 h."
        case .window: "4 de 8 h, sin Live Activity."
        case .first: "Horario recién creado, sin historial. Empieza en 6 h."
        case .lastCallAlert: "La Live Activity programada aparece con aviso y sonido. Bloquea el iPhone."
        case .windowSoonAlert: "Lo mismo, 30 min antes de terminar el ayuno. Bloquea el iPhone."
        case .twoSchedules: "Entre semana y fin de semana; cumplidos, con horas extra, terminados antes y sin ayunar."
        case .monthAway: "Al volver, la app da por cumplidos unos 30 ayunos (#92)."
        case .none: "Base vacía: aparece el onboarding."
        }
    }
}
#endif
