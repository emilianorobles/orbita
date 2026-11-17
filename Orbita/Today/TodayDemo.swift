#if DEBUG
import Foundation
import OrbitaCore

/// Solo Debug: `ORBITA_TODAY_DEMO=<estado>` arma una línea de tiempo falsa
/// alrededor de la hora actual, sin tocar la base, para revisar cada estado de
/// Hoy en el simulador. Estados: `fasting`, `lastHour`, `goal`, `extra`,
/// `extraLong`, `window`, `first`, `rest`, `none`.
enum TodayDemo {
    static let key = "ORBITA_TODAY_DEMO"

    static var requested: String? { ProcessInfo.processInfo.environment[key] }

    static func timeline(for name: String, now: Date = .now) -> FastingTimeline? {
        let calendar = Calendar.current
        let id = UUID(uuidString: "00000000-0000-0000-0000-00000000D3E0")!
        let sixteen = 16 * 3600.0

        /// Un horario de 16 h que empezó hace `ago` segundos (redondeado al minuto).
        func schedule(startedAgo ago: TimeInterval, createdAt: Date = .distantPast, isActive: Bool = true) -> (ScheduleSpec, Date) {
            let start = calendar.date(bySetting: .second, value: 0, of: now.addingTimeInterval(-ago)) ?? now
            let parts = calendar.dateComponents([.hour, .minute], from: start)
            let spec = ScheduleSpec(
                id: id,
                startMinuteOfDay: (parts.hour ?? 0) * 60 + (parts.minute ?? 0),
                fastingMinutes: 16 * 60,
                isActive: isActive,
                createdAt: createdAt
            )
            return (spec, start)
        }

        func record(start: Date, status: FastRecordStatus, continues: Bool = false) -> RecordSpec {
            RecordSpec(
                slotKey: SlotKey.schedule(id, day: LocalDay(start, in: calendar)),
                origin: .schedule(id),
                plannedStart: start,
                plannedEnd: start.addingTimeInterval(sixteen),
                status: status,
                continuesPastPlan: continues,
                timeZoneID: calendar.timeZone.identifier
            )
        }

        func make(_ spec: ScheduleSpec, records: [RecordSpec] = []) -> FastingTimeline {
            FastingTimeline(schedules: [spec], records: records, calendar: calendar)
        }

        switch name {
        case "fasting": return make(schedule(startedAgo: 2 * 3600 + 15 * 60).0)
        case "lastHour": return make(schedule(startedAgo: sixteen - 25 * 60).0)
        case "goal": return make(schedule(startedAgo: sixteen + 20 * 60).0)
        case "extra":
            let (spec, start) = schedule(startedAgo: sixteen + 100 * 60)
            return make(spec, records: [record(start: start, status: .active, continues: true)])
        case "extraLong":
            let (spec, start) = schedule(startedAgo: sixteen + 220 * 60)
            return make(spec, records: [record(start: start, status: .active, continues: true)])
        case "window": return make(schedule(startedAgo: sixteen + 3 * 3600).0)
        case "first": return make(schedule(startedAgo: -(6 * 3600 + 12 * 60), createdAt: now).0)
        case "rest":
            let (spec, start) = schedule(startedAgo: 2 * 3600)
            return make(spec, records: [record(start: start, status: .skipped)])
        case "none": return make(schedule(startedAgo: 0, isActive: false).0)
        default: return nil
        }
    }
}
#endif
