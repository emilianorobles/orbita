#if DEBUG
import Foundation
import OrbitaCore
@testable import OrbitaData
import SwiftData
import Testing

/// Los estados de prueba (#93, D-079) guardados con los comandos de verdad:
/// después de asentar, cada uno da lo que promete su botón.
@Suite("Estados de prueba · base")
struct ScenarioCommandsTests {
    /// Horas incómodas: medianoche, el cruce de día y las dos noches de
    /// cambio de horario. Ningún inicio cae en la hora que se repite: es el
    /// límite que documenta `TestScenario.steps`.
    static let moments: [Moment] = [
        moment(2026, 11, 9, 15, 0, "America/Mexico_City"),
        moment(2026, 11, 9, 0, 0, "America/Mexico_City"),
        moment(2026, 11, 9, 0, 5, "America/Mexico_City"),
        moment(2026, 11, 9, 23, 58, "America/Mexico_City"),
        moment(2026, 11, 9, 7, 41, "Europe/Madrid"),
        moment(2026, 11, 1, 10, 30, "America/New_York"),
        moment(2026, 11, 2, 0, 30, "America/New_York"),
        moment(2027, 3, 14, 12, 0, "America/New_York"),
    ]

    private static func moment(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int, _ zone: String) -> Moment {
        let zone = Fixture.zone(zone)
        return Moment(date: Fixture.date(year, month, day, hour, minute, in: zone).addingTimeInterval(30), timeZone: zone)
    }

    let container: ModelContainer
    let commands: FastingCommands

    init() throws {
        container = try OrbitaStore.inMemory()
        commands = FastingCommands(modelContainer: container)
    }

    /// Lo mismo que hace la app: armar, asentar con la hora real y leer.
    private func put(_ scenario: TestScenario, at now: Moment, id: UUID = UUID()) async throws -> FastingTimeline {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = now.timeZone
        let steps = scenario.steps(now: now.date, calendar: calendar, scheduleID: id)
        try await commands.replaceAll(with: steps, timeZone: now.timeZone)
        try await commands.settle(now: now)
        return try await commands.timeline(around: now)
    }

    private func records() throws -> [FastRecord] {
        try ModelContext(container).fetch(FetchDescriptor<FastRecord>(sortBy: [SortDescriptor(\.plannedStart)]))
    }

    @Test("Cada botón deja Hoy en su estado, a cualquier hora", arguments: TestScenario.allCases, moments)
    func status(scenario: TestScenario, now: Moment) async throws {
        let timeline = try await put(scenario, at: now)
        let state = TodayState.make(timeline: timeline, now: now.date)
        /// Minutos de aquí a `date`.
        func minutes(_ date: Date) -> Double { date.timeIntervalSince(now.date) / 60 }

        switch (scenario, state.status) {
        case (.fastSoon, .window(let until)): #expect((2...3).contains(minutes(until)))
        case (.lastCallAlert, .window(let until)): #expect((32...33).contains(minutes(until)))
        case (.justStarted, .fasting(_, false, false)):
            #expect((-3 ... -2).contains(minutes(try #require(state.occurrence).start)))
        case (.fasting, .fasting(_, false, false)):
            #expect((-481 ... -480).contains(minutes(try #require(state.occurrence).start)))
        case (.milestoneSoon, .fasting(_, false, false)):
            guard case .nextMilestone(let milestone, let date) = TodayCard.make(state: state, timeline: timeline, now: now.date) else {
                Issue.record("No queda ningún hito por llegar")
                return
            }
            #expect(milestone.kind == .fat)
            #expect((2...3).contains(minutes(date)))
        case (.lastHour, .fasting(let goal, true, false)): #expect((24...25).contains(minutes(goal)))
        case (.windowSoon, .fasting(let goal, true, false)): #expect((2...3).contains(minutes(goal)))
        case (.windowSoonAlert, .fasting(let goal, true, false)): #expect((32...33).contains(minutes(goal)))
        case (.goal, .goalReached(let ended, _)): #expect((-11 ... -10).contains(minutes(ended)))
        case (.extra, .extraHours(let goal)):
            #expect((-101 ... -100).contains(minutes(goal)))
            #expect(state.nextChange == nil)
        case (.rest, .restDay): break
        case (.window, .window(let until)), (.monthAway, .window(let until)), (.twoSchedules, .window(let until)):
            #expect(minutes(until) > 60)
        case (.first, .firstFast(let start)): #expect((359...360).contains(minutes(start)))
        case (.none, .noSchedule): break
        default: Issue.record("\(scenario) quedó en \(state.status)")
        }
    }

    @Test("Historial: 7 ayunos cumplidos antes del de la prueba; un mes son unos 30", arguments: moments)
    func history(now: Moment) async throws {
        _ = try await put(.fasting, at: now)
        #expect(try records().filter { $0.status == .completed }.count == 7)
        _ = try await put(.monthAway, at: now)
        #expect(try records().filter { $0.status == .completed }.count == 30)
        _ = try await put(.first, at: now)
        #expect(try records().isEmpty)
    }

    @Test("Dos horarios: hay ayunos que terminaron de todas las formas, a cualquier hora y día", arguments: moments, 0..<7)
    func twoSchedules(now: Moment, shift: Int) async throws {
        let now = Moment(date: now.date.addingTimeInterval(Double(shift) * 86400), timeZone: now.timeZone)
        _ = try await put(.twoSchedules, at: now)
        let recent = FastHistory.pastFasts(try await commands.history(now: now).map(\.spec)).prefix(7)
        for outcome in [PastFast.Outcome.completed, .extra, .endedEarly, .notFasted] {
            #expect(recent.contains { $0.outcome == outcome }, "falta \(outcome)")
        }
        #expect(Set(recent.map(\.occurrence.origin)).count == 2)
    }

    @Test("Pasar de uno a otro no deja nada del anterior")
    func noLeftovers() async throws {
        let now = Self.moments[0]
        for previous in TestScenario.allCases {
            for next in TestScenario.allCases {
                _ = try await put(previous, at: now)
                let id = UUID()
                let timeline = try await put(next, at: now, id: id)
                let ids: Set<UUID> = switch next {
                case .none: []
                case .twoSchedules: [id, TestScenario.secondScheduleID(for: id)]
                default: [id]
                }
                #expect(Set(timeline.schedules.map(\.id)) == ids)
                #expect(try records().allSatisfy { record in ids.contains { record.slotKey.lowercased().contains($0.uuidString.lowercased()) } })
                #expect(try await commands.hasSchedule() == (next != .none))
            }
        }
    }

    @Test("La Live Activity y los avisos salen a la hora que dice el botón")
    func surfaces() async throws {
        let now = Self.moments[0]
        func requests(_ scenario: TestScenario) async throws -> [LiveActivityPlan.Request] {
            let timeline = try await put(scenario, at: now)
            return LiveActivityPlan.reconcile(
                cues: LiveActivityPlan.cues(for: timeline, now: now.date), existing: [], requested: [], now: now.date, canRequest: true
            ).request
        }
        // Al instante: ya falta menos de 30 min.
        for scenario in [TestScenario.fastSoon, .lastHour, .windowSoon] {
            #expect(try await requests(scenario).first?.start == nil, "\(scenario)")
        }
        // Programada, con aviso, en 2 min.
        for scenario in [TestScenario.lastCallAlert, .windowSoonAlert] {
            let start = try #require(try await requests(scenario).first?.start)
            #expect((120...180).contains(start.timeIntervalSince(now.date)), "\(scenario)")
        }
        // En horas extra y sin horario no hay ningún cambio por delante.
        #expect(try await requests(.extra).isEmpty)
        #expect(try await requests(.none).isEmpty)

        let reminders = FastReminderPlan.reminders(for: try await put(.windowSoon, at: now), now: now.date)
        #expect(reminders.first?.kind == .fastComplete)
        #expect(FastReminderPlan.reminders(for: try await put(.lastCallAlert, at: now), now: now.date).first?.kind == .lastCall)
        #expect(FastReminderPlan.reminders(for: try await put(.windowSoonAlert, at: now), now: now.date).first?.kind == .windowSoon)
    }
}
#endif
