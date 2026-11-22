import Foundation
import OrbitaCore
import Testing
@testable import OrbitaSurface

/// El snapshot que reparte `StatePublisher` (#22, D-074): que vaya y vuelva
/// igual, que alcance para calcular la fase lejos de la app, que se lean las
/// versiones anteriores y que el contenido de la Live Activity quepa en 4 KB.
@Suite("Superficies · SurfaceSnapshot")
struct SurfaceSnapshotTests {
    let zone = TimeZone(identifier: "America/Mexico_City")!
    let calendar: Calendar
    let schedule = ScheduleSpec(
        id: UUID(uuidString: "6F1C2B9E-0000-4000-8000-000000000001")!,
        startMinuteOfDay: 20 * 60,
        fastingMinutes: 16 * 60
    )
    /// Lunes 23 de noviembre de 2026, 23:10 en Ciudad de México: a mitad del
    /// ayuno que empezó a las 20:00.
    let now: Date

    init() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        self.calendar = calendar
        now = calendar.date(from: DateComponents(year: 2026, month: 11, day: 23, hour: 23, minute: 10))!
    }

    /// Un horario diario, un plan de una vez dentro de cuatro días y tres
    /// ayunos asentados: uno con horas extra (con fracciones de segundo), un
    /// "Hoy no ayuno" y el de hoy, en curso.
    func timeline() -> FastingTimeline {
        let oneOff = OneOffSpec(
            id: UUID(uuidString: "6F1C2B9E-0000-4000-8000-000000000002")!,
            start: now.addingTimeInterval(4 * 86_400),
            durationMinutes: 36 * 60
        )
        let past = FastingTimeline(schedules: [schedule], calendar: calendar)
            .occurrences(in: DateInterval(start: now.addingTimeInterval(-3 * 86_400), end: now))
        let extra = past[0]
        let skipped = past[1]
        let current = past.last!
        let records = [
            RecordSpec(
                slotKey: extra.slotKey, origin: extra.origin,
                plannedStart: extra.plannedStart, plannedEnd: extra.plannedEnd,
                actualEnd: extra.plannedEnd.addingTimeInterval(5_432.25),
                status: .completed, continuesPastPlan: true, timeZoneID: zone.identifier
            ),
            RecordSpec(
                slotKey: skipped.slotKey, origin: skipped.origin,
                plannedStart: skipped.plannedStart, plannedEnd: skipped.plannedEnd,
                status: .skipped, timeZoneID: zone.identifier
            ),
            RecordSpec(
                slotKey: current.slotKey, origin: current.origin,
                plannedStart: current.plannedStart, plannedEnd: current.plannedEnd,
                actualStart: current.plannedStart.addingTimeInterval(1_800.5),
                status: .active, timeZoneID: zone.identifier
            ),
        ]
        return FastingTimeline(schedules: [schedule], oneOffs: [oneOff], records: records, calendar: calendar)
    }

    // MARK: - Ida y vuelta

    @Test("Va y vuelve igual, con fracciones de segundo y campos vacíos")
    func roundTrip() throws {
        let snapshot = SurfaceSnapshot(timeline: timeline(), now: now, reason: .command)
        let decoded = try SurfaceSnapshot.decode(snapshot.encoded())
        #expect(decoded == snapshot)
        #expect(decoded.records.count == 3)
        #expect(decoded.records.contains { $0.actualStart == nil })
    }

    @Test("Los mismos datos dan los mismos bytes")
    func deterministic() throws {
        let first = SurfaceSnapshot(timeline: timeline(), now: now, reason: .launch)
        let second = SurfaceSnapshot(timeline: timeline(), now: now, reason: .launch)
        #expect(try first.encoded() == second.encoded())
    }

    // MARK: - Alcanza para calcular

    @Test("Desde el snapshot se calcula la misma fase que en la app, hora por hora")
    func samePhase() {
        let original = timeline()
        let rebuilt = SurfaceSnapshot(timeline: original, now: now, reason: .command).timeline(in: zone)
        for hour in -72...(7 * 24) {
            let date = now.addingTimeInterval(Double(hour) * 3_600)
            #expect(rebuilt.phase(at: date) == original.phase(at: date), "a las \(date)")
        }
    }

    @Test("Lleva los próximos cambios de fase, empezando por el fin del ayuno en curso")
    func transitions() {
        let original = timeline()
        let snapshot = SurfaceSnapshot(timeline: original, now: now, reason: .command)
        #expect(snapshot.transitions.count == SurfaceSnapshot.transitionLimit)
        #expect(snapshot.transitions.first?.kind == .fastEnds)
        #expect(snapshot.transitions == original.transitions(after: now, limit: SurfaceSnapshot.transitionLimit).map(SurfaceSnapshot.Transition.init))
        #expect(snapshot.timeline(in: zone).transitions(after: now, limit: 40) == original.transitions(after: now, limit: 40))
    }

    @Test("Los avisos que salen del snapshot son los mismos que salen de la base")
    func sameReminders() {
        let original = timeline()
        let rebuilt = SurfaceSnapshot(timeline: original, now: now, reason: .command).timeline(in: zone)
        let expected = FastReminderPlan.reminders(for: original, now: now)
        #expect(!expected.isEmpty)
        #expect(FastReminderPlan.reminders(for: rebuilt, now: now) == expected)
    }

    // MARK: - Cambió o no

    @Test("La hora y el motivo no cuentan como cambio; un ayuno distinto sí")
    func sameContent() {
        let original = timeline()
        let first = SurfaceSnapshot(timeline: original, now: now, reason: .launch)
        var later = first
        later.publishedAt = now.addingTimeInterval(60)
        later.reason = PublishReason.foreground.rawValue
        #expect(later.hasSameContent(as: first))

        var edited = later
        edited.records[0].actualEnd = edited.records[0].actualEnd?.addingTimeInterval(60)
        #expect(!edited.hasSameContent(as: first))
    }

    // MARK: - Versiones

    /// La V1 tal como la escribe la app del 2026-11. No se cambia nunca: si
    /// una versión nueva deja de leerla, este test lo dice.
    static let version1 = #"""
    {"oneOffs":[{"durationMinutes":2160,"id":"6F1C2B9E-0000-4000-8000-000000000002","start":817362600}],
    "publishedAt":817017000.5,"reason":"command",
    "records":[{"actualEnd":816860232.25,"continuesPastPlan":true,"origin":{"id":"6F1C2B9E-0000-4000-8000-000000000001","kind":"schedule"},
    "plannedEnd":816854800,"plannedStart":816797200,"slotKey":"sched-6f1c2b9e-0000-4000-8000-000000000001-2026-11-20",
    "status":"completed","timeZoneID":"America/Mexico_City"}],
    "schedules":[{"createdAt":-63114076800,"fastingMinutes":960,"id":"6F1C2B9E-0000-4000-8000-000000000001","isActive":true,
    "startMinuteOfDay":1200,"weekdays":127}],
    "timeZoneID":"America/Mexico_City",
    "transitions":[{"date":817059600,"kind":"fastEnds","slotKey":"sched-6f1c2b9e-0000-4000-8000-000000000001-2026-11-23"}],
    "version":1}
    """#

    @Test("Lee la versión 1")
    func readsVersion1() throws {
        let snapshot = try SurfaceSnapshot.decode(Data(Self.version1.utf8))
        #expect(snapshot.version == 1)
        #expect(snapshot.reason == "command")
        #expect(snapshot.schedules.first?.spec.weekdays == .everyDay)
        #expect(snapshot.schedules.first?.fastingMinutes == 960)
        #expect(snapshot.oneOffs.first?.durationMinutes == 2_160)
        let record = try #require(snapshot.records.first)
        #expect(record.actualStart == nil)
        #expect(record.actualEnd == Date(timeIntervalSinceReferenceDate: 816_860_232.25))
        #expect(record.spec.origin == .schedule(schedule.id))
        #expect(record.status == .completed)
        #expect(snapshot.transitions.first?.kind == .fastEnds)
    }

    @Test("Un campo que agregue una versión futura no rompe la lectura")
    func ignoresUnknownFields() throws {
        let withExtra = Self.version1.replacingOccurrences(of: #""version":1}"#, with: #""version":1,"streak":12}"#)
        #expect(try SurfaceSnapshot.decode(Data(withExtra.utf8)).version == 1)
    }

    @Test("Una versión más nueva que la del lector se rechaza, no se adivina")
    func rejectsNewerVersion() {
        let newer = Self.version1.replacingOccurrences(of: #""version":1}"#, with: #""version":2}"#)
        #expect(throws: SurfaceSnapshot.ReadError.newerVersion(2)) {
            try SurfaceSnapshot.decode(Data(newer.utf8))
        }
    }

    @Test("Un archivo dañado o a medias no se lee")
    func rejectsGarbage() {
        #expect(throws: SurfaceSnapshot.ReadError.unreadable) {
            try SurfaceSnapshot.decode(Data(#"{"version":1,"schedules":["#.utf8))
        }
        #expect(throws: SurfaceSnapshot.ReadError.unreadable) {
            try SurfaceSnapshot.decode(Data("no es json".utf8))
        }
    }

    // MARK: - Live Activity

    @Test("Atributos y contenido de la Live Activity quedan muy por debajo de 4 KB")
    func activityContentSize() throws {
        let snapshot = SurfaceSnapshot(timeline: timeline(), now: now, reason: .command)
        let cue = try #require(LiveActivityPlan.cues(for: snapshot.timeline(in: zone), now: now).first)
        // Con todos los campos llenos, también la racha.
        var full = cue
        full.windowStart = cue.fastStart.addingTimeInterval(-8 * 3600)
        full.windowEnd = cue.fastEnd.addingTimeInterval(8 * 3600)
        let attributes = FastActivityAttributes(full, isRehearsal: true)
        let content = FastActivityContent(full, streak: 1_000)
        // Ida y vuelta: lo que se guarda en la actividad vuelve a dar el mismo cambio.
        #expect(LiveActivityCue(attributes, content) == full)
        // Apple cuenta juntos los atributos fijos y el contenido: 1 KB deja
        // de sobra para lo que agreguen M3 y M4.
        let size = try JSONEncoder().encode(attributes).count + JSONEncoder().encode(content).count
        #expect(size < 1_024, "pesa \(size) bytes")
    }
}

/// El archivo del snapshot. Usa una carpeta temporal en lugar del App Group.
@Suite("Superficies · archivo del snapshot")
struct SnapshotStoreTests {
    let store: SnapshotStore
    let snapshot: SurfaceSnapshot

    init() throws {
        let folder = FileManager.default.temporaryDirectory
            .appending(path: "SnapshotStoreTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        store = SnapshotStore(fileURL: folder.appending(path: SnapshotStore.fileName))
        snapshot = try SurfaceSnapshot.decode(Data(SurfaceSnapshotTests.version1.utf8))
    }

    @Test("Sin archivo no hay snapshot")
    func empty() throws {
        #expect(try store.read() == nil)
    }

    @Test("Escribe, lee y dice si cambió algo")
    func writeAndRead() throws {
        #expect(try store.write(snapshot))
        #expect(try store.read() == snapshot)

        var again = snapshot
        again.publishedAt = again.publishedAt.addingTimeInterval(900)
        #expect(try store.write(again) == false)
        #expect(try store.read()?.publishedAt == again.publishedAt)

        var changed = again
        changed.schedules[0].startMinuteOfDay = 21 * 60
        #expect(try store.write(changed))
    }

    @Test("Si el archivo anterior está dañado, escribir cuenta como cambio")
    func overwritesGarbage() throws {
        try Data("dañado".utf8).write(to: store.fileURL)
        #expect(throws: SurfaceSnapshot.ReadError.unreadable) { try store.read() }
        #expect(try store.write(snapshot))
        #expect(try store.read() == snapshot)
    }
}

/// Una pasada a la vez y los pedidos de en medio juntos (#22, D-074).
@Suite("Superficies · coalescencia")
@MainActor
struct PublishCoalescerTests {
    /// Anota cada pasada y deja la primera abierta hasta que el test la suelte.
    @MainActor
    final class Probe {
        var runs: [Int] = []
        var gate: CheckedContinuation<Void, Never>?
        var holdsFirst = true
    }

    func coalescer(_ probe: Probe) -> PublishCoalescer<Int> {
        PublishCoalescer { reason in
            probe.runs.append(reason)
            if probe.holdsFirst, probe.runs.count == 1 {
                await withCheckedContinuation { probe.gate = $0 }
            }
        }
    }

    /// Deja correr a las otras tareas del MainActor hasta que se cumpla `condition`.
    func settle(until condition: () -> Bool = { false }) async {
        for _ in 0..<50 where !condition() { await Task.yield() }
    }

    @Test("Cuatro pedidos durante una pasada dan una sola pasada más, con el último motivo")
    func coalesces() async {
        let probe = Probe()
        let queue = coalescer(probe)
        let first = Task { await queue.publish(1) }
        await settle { probe.gate != nil }
        let others = (2...5).map { n in Task { await queue.publish(n) } }
        await settle()
        #expect(probe.runs == [1])
        probe.gate?.resume()
        await first.value
        for other in others { await other.value }
        #expect(probe.runs.count == 2)
        #expect(probe.runs.last == 5)
    }

    @Test("Con merge, los pedidos que esperan se juntan y no se pierde ninguno")
    func merges() async {
        let probe = Probe()
        let queue = PublishCoalescer<Int>(merge: { $0 + $1 }) { reason in
            probe.runs.append(reason)
            if probe.runs.count == 1 { await withCheckedContinuation { probe.gate = $0 } }
        }
        let first = Task { await queue.publish(1) }
        await settle { probe.gate != nil }
        let others = [10, 100].map { n in Task { await queue.publish(n) } }
        await settle()
        probe.gate?.resume()
        await first.value
        for other in others { await other.value }
        #expect(probe.runs == [1, 110])
    }

    @Test("Sin pedidos de en medio hay una sola pasada; después, otra pasada nueva")
    func separatePasses() async {
        let probe = Probe()
        probe.holdsFirst = false
        let queue = coalescer(probe)
        await queue.publish(1)
        #expect(probe.runs == [1])
        await queue.publish(2)
        #expect(probe.runs == [1, 2])
    }

    @Test("Quien pide durante una pasada vuelve hasta que su pedido ya se publicó")
    func waitsForOwnPass() async {
        let probe = Probe()
        let queue = coalescer(probe)
        let first = Task { await queue.publish(1) }
        await settle { probe.gate != nil }
        var secondReturned = false
        let second = Task {
            await queue.publish(2)
            secondReturned = true
            #expect(probe.runs == [1, 2])
        }
        await settle()
        #expect(!secondReturned)
        probe.gate?.resume()
        await first.value
        await second.value
        #expect(secondReturned)
    }
}
